//
//  RSA.swift
//  SOAPEngine
//
//  Created by Priore on 24/04/2020.
//  Copyright © 2012-2026 Priore.
//  Licensed under the Apache License 2.0. See LICENSE.md.
//

import Foundation
import Security
import CommonCrypto
import libxml2

/// **RSA** operations of the XML signature.
internal struct RSA {
    /// Key of the Security framework.
    typealias KeyType = SecKey
    /// Algorithm of the Security framework.
    typealias AlgorithmType = SecKeyAlgorithm

    ///  Signs input data with a given `RSA` algorithm and the corresponding private key.
    ///
    /// - Parameters:
    ///   - signingInput: The data to sign.
    ///   - privateKey: The private key used by the `SignatureAlgorithm`.
    ///   - algorithm: The algorithm to sign the input data.
    /// - Returns: The signature.
    /// - Throws: `RSAError` if any errors occur while signing the input data.
    static func sign(_ signingInput: Data, with privateKey: KeyType, and algorithm: AlgorithmType) throws -> Data {

        // if the algorithm is supported to sign with a given private key.
        guard SecKeyIsAlgorithmSupported(privateKey, .sign, algorithm) else {
            throw NSError(domain: SOAPEngine.Constants.Strings.SOAPDomain, code: NSURLErrorClientCertificateRejected)
        }

        // sign the input with a given `SecKeyAlgorithm` and a private key.
        var signingError: Unmanaged<CFError>?
        guard let signature = SecKeyCreateSignature(privateKey, algorithm, signingInput as CFData, &signingError) else {
            signingError?.release()
            throw NSError(domain: SOAPEngine.Constants.Strings.SOAPDomain, code: NSURLErrorClientCertificateRejected)
        }

        return signature as Data
    }
    
}

/// Signs a SOAP request: `wsse:Security` header with a timestamp, the certificate and an XML signature
/// of the `Body` and of the timestamp (RSA-SHA256, SHA-256, exclusive canonicalization).
internal enum XMLSignature
{
    /// Error of the signature or of the encryption, with a message.
    private static func failure(_ message: String) -> NSError
    {
        return NSError(domain: SOAPEngine.Constants.Strings.SOAPDomain,
                       code: NSURLErrorClientCertificateRejected,
                       userInfo: [NSLocalizedDescriptionKey: message])
    }

    /// Content of a certificate file, looked up in the main bundle or as a full path.
    private static func contents(of certificate: SOAPEngine.Certificate) -> Data?
    {
        let name = certificate.fileName ?? ""
        return FileManager.default.contents(atPath: Bundle.main.path(forResource: name, ofType: "") ?? name)
    }

    /// Private key and certificate (DER) of a **p12** file.
    private static func identity(of certificate: SOAPEngine.Certificate) throws -> (key: SecKey, der: Data)
    {
        var items: CFArray?
        var key: SecKey?
        var x509: SecCertificate?
        
        var options: [String: Any] = [kSecImportExportPassphrase as String: certificate.password ?? ""]
        // on macOS the import would otherwise add the private key to the keychain of the user
        if #available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, *) {
            options[kSecImportToMemoryOnly as String] = true
        }
        
        guard let p12 = contents(of: certificate),
              SecPKCS12Import(p12 as CFData, options as CFDictionary, &items) == errSecSuccess,
              let entry = (items as? [[String: Any]])?.first,
              let value = entry[kSecImportItemIdentity as String]
        else { throw failure("Signing certificate not found or invalid password!") }
        
        let identity = value as! SecIdentity
        guard SecIdentityCopyPrivateKey(identity, &key) == errSecSuccess,
              SecIdentityCopyCertificate(identity, &x509) == errSecSuccess,
              let privateKey = key, let publicCertificate = x509
        else { throw failure("The signing certificate has no usable private key!") }
        
        return (privateKey, SecCertificateCopyData(publicCertificate) as Data)
    }

    /// Certificate and public key of a **CER** file, or of the **p12** of a `.signAndEncryption` certificate.
    private static func certificate(_ certificate: SOAPEngine.Certificate) throws -> (der: Data, key: SecKey)
    {
        guard let der = certificate.type == .signAndEncryption ? try identity(of: certificate).der : contents(of: certificate),
              let x509 = SecCertificateCreateWithData(nil, der as CFData),
              let key = SecCertificateCopyKey(x509)
        else { throw failure("The server certificate must be a readable DER (CER) file!") }
        return (der, key)
    }

    /// RSA public key and subject key identifier of the **CER** (DER) file of who receives the request.
    private static func recipient(of certificate: SOAPEngine.Certificate) throws -> (key: SecKey, identifier: Data)
    {
        let (der, key) = try self.certificate(certificate)
        guard SecKeyIsAlgorithmSupported(key, .encrypt, .rsaEncryptionOAEPSHA1) else {
            throw failure("A DER certificate with an RSA key is required to encrypt!")
        }
        
        // extension 2.5.29.14: object identifier, then an octet string that wraps the octet string of the value
        let bytes = [UInt8](der.map { $0 })
        let oid: [UInt8] = [0x06, 0x03, 0x55, 0x1D, 0x0E, 0x04]
        for start in bytes.indices where bytes[start...].starts(with: oid) {
            let value = start + oid.count + 3
            // short lengths only, and the outer one must wrap exactly the inner one
            if value <= bytes.count, bytes[value - 2] == 0x04 {
                let length = Int(bytes[value - 1])
                if length > 0, length < 0x80, Int(bytes[value - 3]) == length + 2, value + length <= bytes.count {
                    return (key, Data(bytes[value..<value + length]))
                }
            }
        }
        throw failure("The encryption certificate has no subject key identifier!")
    }

    /// `count` cryptographically secure random bytes.
    private static func random(_ count: Int) throws -> [UInt8]
    {
        var bytes = [UInt8](repeating: 0, count: count)
        guard SecRandomCopyBytes(kSecRandomDefault, count, &bytes) == errSecSuccess else {
            throw failure("No random bytes for the encryption!")
        }
        return bytes
    }

    /// AES-256-CBC with a random initialization vector, which starts the result.
    private static func encrypt(_ data: Data, key: [UInt8]) throws -> Data
    {
        let iv = try random(kCCBlockSizeAES128)
        let input = data.map { $0 }
        var output = [UInt8](repeating: 0, count: input.count + kCCBlockSizeAES128)
        var length = 0
        guard CCCrypt(CCOperation(kCCEncrypt), CCAlgorithm(kCCAlgorithmAES), CCOptions(kCCOptionPKCS7Padding),
                      key, key.count, iv, input, input.count, &output, output.count, &length) == CCCryptorStatus(kCCSuccess)
        else { throw failure("The request cannot be encrypted!") }
        return Data(iv + output.prefix(length))
    }

    /// Base64 of the SHA-256, as written in `DigestValue`.
    private static func sha256(_ data: Data) -> String
    {
        var digest = [UInt8](repeating: 0, count: Int(CC_SHA256_DIGEST_LENGTH))
        data.withUnsafeBytes { _ = CC_SHA256($0.baseAddress, CC_LONG(data.count), &digest) }
        return Data(digest).base64EncodedString()
    }

    /// Child elements of a node, without text and comments.
    private static func elements(of node: xmlNodePtr?) -> [xmlNodePtr]
    {
        return Array(sequence(first: node?.pointee.children, next: { $0?.pointee.next }).prefix(while: { $0 != nil }).compactMap { $0 })
            .filter { $0.pointee.type == XML_ELEMENT_NODE }
    }

    /// The only child with this name and namespace: with two of them it is unclear which one the server reads.
    private static func only(_ name: String, _ namespace: String?, in node: xmlNodePtr?) throws -> xmlNodePtr
    {
        let found = elements(of: node).filter {
            String(cString: $0.pointee.name) == name
                && (namespace == nil || $0.pointee.ns?.pointee.href.map { String(cString: $0) } == namespace)
        }
        guard found.count == 1, let element = found.first else {
            throw failure("The request cannot be signed: exactly one \(name) element is required!")
        }
        return element
    }

    /// The elements, `root` included, with an `Id` attribute of this value.
    private static func elements(id: String, in root: xmlNodePtr) -> [xmlNodePtr]
    {
        var found: [xmlNodePtr] = []
        // an explicit stack: with `XML_PARSE_HUGE` the parser no longer limits the depth
        var pending = [root]
        while let node = pending.popLast() {
            var attribute = node.pointee.properties
            while let current = attribute {
                if String(cString: current.pointee.name) == "Id", let value = xmlNodeGetContent(current.pointee.children) {
                    if String(cString: value) == id {
                        found.append(node)
                    }
                    xmlFree(value)
                }
                attribute = current.pointee.next
            }
            pending.append(contentsOf: elements(of: node))
        }
        return found
    }

    /// Writes `value` in the field that libxml2 leaves to the application, for an element and all its nodes.
    /// Nothing else writes that field: `canonical` sets it and clears it again.
    private static func mark(_ element: xmlNodePtr, with value: UnsafeMutableRawPointer?)
    {
        var pending = [element]
        while let node = pending.popLast() {
            node.pointee._private = value
            // the children of a reference are those of its entity
            if node.pointee.type == XML_ENTITY_REF_NODE { continue }
            var child = node.pointee.children
            while let current = child {
                pending.append(current)
                child = current.pointee.next
            }
        }
    }

    /// Takes the siblings of an element and of its ancestors out of the tree: the namespaces in scope stay.
    /// - Returns: What puts them back. The document must not be freed or changed before.
    private static func isolate(_ element: xmlNodePtr) -> () -> Void
    {
        typealias Links = (node: xmlNodePtr, prev: xmlNodePtr?, next: xmlNodePtr?, first: xmlNodePtr?, last: xmlNodePtr?)
        var saved: [Links] = []
        var node = element
        // the parent of the root is the document, which is declared as a node too
        while let parent = node.pointee.parent {
            saved.append((node, node.pointee.prev, node.pointee.next, parent.pointee.children, parent.pointee.last))
            node.pointee.prev = nil
            node.pointee.next = nil
            parent.pointee.children = node
            parent.pointee.last = node
            node = parent
        }
        return {
            for links in saved {
                links.node.pointee.prev = links.prev
                links.node.pointee.next = links.next
                links.node.pointee.parent.pointee.children = links.first
                links.node.pointee.parent.pointee.last = links.last
            }
        }
    }

    /// Exclusive canonical form of an element and of everything it contains.
    private static func canonical(_ element: xmlNodePtr, in document: xmlDocPtr) throws -> Data
    {
        guard let buffer = xmlBufferCreate() else { throw failure("Out of memory") }
        defer { xmlBufferFree(buffer) }
        guard let output = xmlOutputBufferCreateBuffer(buffer, nil) else { throw failure("Out of memory") }
        
        // asked for every node of the document, before the signature is checked: the nodes of the element are
        // marked once, so that an answer does not cost a walk up to the root
        mark(element, with: UnsafeMutableRawPointer(element))
        defer { mark(element, with: nil) }
        // libxml2 visits the whole document, and for every element looks for its namespaces up to the root: until
        // the end of this call the document holds the element, its content and its ancestors only
        let restore = isolate(element)
        defer { restore() }
        let visible: xmlC14NIsVisibleCallback = { target, node, parent in
            guard let node = node else { return 0 }
            // namespace nodes and attributes are visible with the element that holds them
            let type = node.pointee.type
            let marked = type == XML_NAMESPACE_DECL || type == XML_ATTRIBUTE_NODE ? parent : node
            return marked?.pointee._private == target ? 1 : 0
        }
        let result = xmlC14NExecute(document, visible, UnsafeMutableRawPointer(element),
                                    Int32(XML_C14N_EXCLUSIVE_1_0.rawValue), nil, 0, output)
        guard xmlOutputBufferClose(output) >= 0, result >= 0, let content = xmlBufferContent(buffer) else {
            throw failure("The request cannot be canonicalized!")
        }
        return Data(bytes: content, count: Int(xmlBufferLength(buffer)))
    }

    /// Parser options. No messages: libxml2 would print the failing line, which may hold credentials. Huge: large base64 values
    private static let parseOptions = XML_PARSE_NONET.rawValue | XML_PARSE_NOERROR.rawValue
        | XML_PARSE_NOWARNING.rawValue | XML_PARSE_HUGE.rawValue

    /// Parses a message, without recovering from errors. The caller frees the document.
    private static func parse(_ message: String) throws -> (document: xmlDocPtr, envelope: xmlNodePtr)
    {
        var xml = message
        if xml.hasPrefix("<?xml"), let end = xml.range(of: "?>") {
            xml = String(xml[end.upperBound...])
        }
        let bytes = Array(xml.utf8CString)
        if let document = xmlReadMemory(bytes, Int32(bytes.count - 1), nil, "UTF-8", Int32(parseOptions)) {
            if let envelope = xmlDocGetRootElement(document) {
                return (document, envelope)
            }
            xmlFreeDoc(document)
        }
        throw failure("The request is not valid XML and cannot be signed!")
    }

    /// - Parameters:
    ///   - request: SOAP message with `marker` inside the header and `wsu:Id="body00"` on the `Body`.
    ///   - encryption: certificate of the recipient: when set the `Body` content is encrypted after the signature.
    ///   - bodyStart: the `Body` start tag, as written in `request`.
    /// - Returns: The message with the `wsse:Security` element in place of the marker, and the bytes of its
    ///   `SignatureValue`, which a reply may confirm.
    static func sign(_ request: String, replacing marker: String, certificate: SOAPEngine.Certificate,
                     encryption: SOAPEngine.Certificate?, bodyStart: String, soapNamespace: String) throws -> (message: String, signature: Data)
    {
        typealias Template = SOAPEngine.Constants.Encoding
        let signer = try identity(of: certificate)
        
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        formatter.dateFormat = "yyyy-MM-dd'T'HH:mm:ss.SSS'Z'"
        let now = Date()
        let createdText = formatter.string(from: now)
        // signed, and new for each request: so is the signature, which a reply may have to confirm
        let timestampId = "timestamp-\(String.uuid)"
        let timestamp = Template.timestamp.format(createdText, formatter.string(from: now.addingTimeInterval(300)), timestampId)
        func message(_ signature: String) -> String {
            let security = Template.security.format(soapNamespace, timestamp, signer.der.base64EncodedString(), signature)
            return request.replacingOccurrences(of: marker, with: security)
        }
        
        // the digests are computed on the message as the server will parse it
        let (document, envelope) = try parse(message(""))
        defer { xmlFreeDoc(document) }
        let body = try only("Body", nil, in: envelope)
        let securityHeader = try only("Security", Template.securityExtension, in: try only("Header", nil, in: envelope))
        let created = try only("Timestamp", Template.utility, in: securityHeader)
        // each identifier must name exactly the element that is digested, and the timestamp must be the one written here
        let written = xmlNodeGetContent(try only("Created", Template.utility, in: created))
        defer { written.map { xmlFree($0) } }
        guard elements(id: "body00", in: envelope) == [body], elements(id: timestampId, in: envelope) == [created],
              written.map({ String(cString: $0) }) == createdText
        else { throw failure("The request cannot be signed: its signed elements are ambiguous!") }
        
        let references = Template.reference.format("body00", sha256(try canonical(body, in: document)))
            + Template.reference.format(timestampId, sha256(try canonical(created, in: document)))
        let signedInfo = Template.signedInfo.format(references)
        let value: Data
        do {
            value = try RSA.sign(Data((Template.signedInfoStart + signedInfo).utf8), with: signer.key,
                                 and: .rsaSignatureMessagePKCS1v15SHA256)
        } catch {
            throw failure("The request cannot be signed with this key: an RSA key is required!")
        }
        
        let signature = Template.signature.format(signedInfo, value.base64EncodedString())
        guard let certificate = encryption else {
            return (message(signature), value)
        }
        return (try encryptBody(of: message, signature: signature, for: certificate,
                                bodyStart: bodyStart, soapNamespace: soapNamespace), value)
    }

    /// Encrypts the content of the `Body` and the signature with a new AES key, wrapped for the server, then checks
    /// that nothing is left in clear.
    private static func encryptBody(of message: (String) -> String, signature: String, for certificate: SOAPEngine.Certificate,
                                    bodyStart: String, soapNamespace: String) throws -> String
    {
        typealias Template = SOAPEngine.Constants.Encoding
        let receiver = try recipient(of: certificate)
        let signed = message(signature)
        
        // the content goes from the Body start tag, after the header, to the last Body end tag
        guard let security = signed.range(of: "</wsse:Security>", options: .backwards, range: signed.startIndex..<(signed.range(of: bodyStart)?.lowerBound ?? signed.startIndex)),
              let start = signed.range(of: bodyStart, range: security.upperBound..<signed.endIndex),
              let end = signed.range(of: "</\(soapNamespace):Body>", options: .backwards),
              start.upperBound <= end.lowerBound
        else { throw failure("The Body to encrypt cannot be found!") }
        
        // one key for both parts. The signature is encrypted because it holds the digest of the clear Body
        let key = try random(kCCKeySizeAES256)
        let content = try encrypt(Data(signed[start.upperBound..<end.lowerBound].utf8), key: key)
        let hidden = Template.encryptedData.format("signature00", "Element",
                                                   try encrypt(Data(signature.utf8), key: key).base64EncodedString())
        guard let wrapped = SecKeyCreateEncryptedData(receiver.key, .rsaEncryptionOAEPSHA1, Data(key) as CFData, nil) as Data? else {
            throw failure("The encryption key cannot be encrypted with this certificate!")
        }
        let encryptedKey = Template.encryptedKey.format(receiver.identifier.base64EncodedString(), wrapped.base64EncodedString())
        var result = message(encryptedKey + hidden)
        guard let from = result.range(of: bodyStart),
              let to = result.range(of: "</\(soapNamespace):Body>", options: .backwards)
        else { throw failure("The Body to encrypt cannot be found!") }
        result.replaceSubrange(from.upperBound..<to.lowerBound,
                               with: Template.encryptedData.format("encrypted00", "Content", content.base64EncodedString()))
        
        // nothing may be left in clear: a header whose security holds no signature in clear,
        // and a Body whose single node is the encrypted data
        let (document, envelope) = try parse(result)
        defer { xmlFreeDoc(document) }
        let body = try only("Body", nil, in: envelope)
        let header = try only("Security", Template.securityExtension, in: try only("Header", nil, in: envelope))
        let parts = elements(of: header).map { String(cString: $0.pointee.name) }
        guard parts == ["Timestamp", "BinarySecurityToken", "EncryptedKey", "EncryptedData"],
              elements(of: envelope).count == 2,
              let data = body.pointee.children, data.pointee.next == nil,
              data == (try only("EncryptedData", Template.xmlEncryption, in: body))
        else { throw failure("The request cannot be encrypted completely!") }
        
        return result
    }
}

// MARK: - Reply

extension XMLSignature
{
    /// What is needed to read the reply to a signed request.
    struct ReplyKeys
    {
        /// Private key of the signing certificate: the server encrypts for it.
        let decryption: SecKey
        /// Public key of the server certificate: the reply must be signed with it.
        let server: SecKey
        /// The request was encrypted: its reply must be too.
        let encrypted: Bool
        /// `SignatureValue` of the request, which the reply must confirm. Nil when no confirmation is asked.
        var confirmation: Data? = nil
    }

    /// To be called before sending: a reply that cannot be verified must not be asked for.
    static func replyKeys(signer: SOAPEngine.Certificate, server: SOAPEngine.Certificate, encrypted: Bool = false) throws -> ReplyKeys
    {
        let key = try self.certificate(server).key
        guard SecKeyIsAlgorithmSupported(key, .verify, .rsaSignatureMessagePKCS1v15SHA256) else {
            throw failure("A server certificate with an RSA key is required to verify the reply!")
        }
        return ReplyKeys(decryption: try identity(of: signer).key, server: key, encrypted: encrypted)
    }

    /// One error for every cause: the sender of an altered reply learns nothing about what failed.
    private static var unverified: NSError
    {
        return failure("The reply cannot be verified: it is not signed by the server certificate, or it was altered or expired!")
    }

    /// Unwraps `value`, or the single verification error.
    private static func require<T>(_ value: T?) throws -> T
    {
        guard let value = value else { throw unverified }
        return value
    }

    /// Throws the single verification error unless `condition` is true.
    private static func check(_ condition: Bool) throws
    {
        if !condition { throw unverified }
    }

    /// Text content of a node.
    private static func text(of node: xmlNodePtr) -> String
    {
        guard let content = xmlNodeGetContent(node) else { return "" }
        defer { xmlFree(content) }
        return String(cString: content)
    }

    /// Value of an attribute, empty when missing.
    private static func attribute(_ name: String, of node: xmlNodePtr) -> String
    {
        guard let value = xmlGetProp(node, name) else { return "" }
        defer { xmlFree(value) }
        return String(cString: value)
    }

    /// Bytes of the base64 text of a node.
    private static func base64(of node: xmlNodePtr) throws -> Data
    {
        return try require(Data(base64Encoded: text(of: node), options: .ignoreUnknownCharacters))
    }

    /// Requires the `Algorithm` of the child `name` to be `expected`, without parameters.
    private static func algorithm(_ name: String, _ namespace: String, in node: xmlNodePtr, is expected: String) throws
    {
        let element = try only(name, namespace, in: node)
        // no parameters: an `InclusiveNamespaces` list would change the canonical form
        try check(attribute("Algorithm", of: element) == expected && elements(of: element).isEmpty)
    }

    /// `SignedInfo` is canonicalized before the signature can be checked, and the cost grows quickly with what it
    /// holds: only a few elements, each with a few attributes and declarations.
    private static func isSmall(_ signedInfo: xmlNodePtr) -> Bool
    {
        func atMost<T>(_ limit: Int, _ first: T?, _ next: (T) -> T?) -> Bool {
            var current = first, count = 0
            while let item = current, count <= limit {
                count += 1
                current = next(item)
            }
            return count <= limit
        }
        var pending = [signedInfo], count = 0
        while let node = pending.popLast() {
            count += 1
            // 3 elements, plus 5 for each reference
            guard count <= 100,
                  atMost(3, node.pointee.properties, { $0.pointee.next }),
                  atMost(3, node.pointee.nsDef, { $0.pointee.next })
            else { return false }
            pending.append(contentsOf: elements(of: node))
        }
        return true
    }

    /// The only element of the message with this identifier.
    private static func element(uri: String, in envelope: xmlNodePtr) throws -> xmlNodePtr
    {
        try check(uri.hasPrefix("#") && uri.count > 1)
        let found = elements(id: String(uri.dropFirst()), in: envelope)
        try check(found.count == 1)
        return found[0]
    }

    /// Replies are hostile until verified: without `XML_PARSE_HUGE` libxml2 keeps its limits on depth (which the
    /// recursive canonicalization needs) and on entity expansion. Texts over 10 MB are refused.
    private static let replyOptions = XML_PARSE_NONET.rawValue | XML_PARSE_NOERROR.rawValue | XML_PARSE_NOWARNING.rawValue

    /// Replaces every `EncryptedData` listed by the `EncryptedKey`, in the security header and in the Body.
    private static func decrypt(_ encryptedKey: xmlNodePtr, key: SecKey, document: xmlDocPtr,
                                envelope: xmlNodePtr, security: xmlNodePtr, body: xmlNodePtr,
                                maximumAttributes: Int) throws
    {
        typealias Template = SOAPEngine.Constants.Encoding
        let encryption = Template.xmlEncryption
        try check(attribute("Algorithm", of: try only("EncryptionMethod", encryption, in: encryptedKey)) == "\(encryption)rsa-oaep-mgf1p")
        
        func cipherValue(of node: xmlNodePtr) throws -> Data {
            return try base64(of: try only("CipherValue", encryption, in: try only("CipherData", encryption, in: node)))
        }
        let wrapped = try cipherValue(of: encryptedKey)
        let secret = try require(SecKeyCreateDecryptedData(key, .rsaEncryptionOAEPSHA1, wrapped as CFData, nil) as Data?)
        try check(secret.count == kCCKeySizeAES256)
        
        // only the Body content, the signature and a signature confirmation: each reference costs a search of the
        // whole message
        let references = elements(of: try only("ReferenceList", encryption, in: encryptedKey))
        try check(references.count <= 3)
        for reference in references {
            let data = try element(uri: attribute("URI", of: reference), in: envelope)
            try check(String(cString: data.pointee.name) == "EncryptedData")
            let parent = try require(data.pointee.parent)
            let type = attribute("Type", of: data)
            // only an element of the security header, or the whole content of the Body
            try check((parent == security && type == "\(encryption)Element")
                      || (parent == body && type == "\(encryption)Content" && elements(of: body).count == 1))
            try check(attribute("Algorithm", of: try only("EncryptionMethod", encryption, in: data)) == "\(encryption)aes256-cbc")
            
            let clear = try decrypt(try cipherValue(of: data), key: secret)
            // the clear text is parsed too, and anyone can encrypt for the certificate that the request shows
            try XMLLimits.checkFragment(clear, maximumAttributes: maximumAttributes)
            var list: xmlNodePtr?
            let length = try require(Int32(exactly: clear.count))
            let parsed = clear.withUnsafeBytes {
                xmlParseInNodeContext(parent, $0.bindMemory(to: CChar.self).baseAddress, length, Int32(replyOptions), &list)
            }
            guard parsed == XML_ERR_OK else {
                xmlFreeNodeList(list)
                throw unverified
            }
            while let node = list {
                list = node.pointee.next
                xmlAddPrevSibling(data, node)
            }
            xmlUnlinkNode(data)
            xmlFreeNode(data)
        }
    }

    /// AES-256-CBC. XML Encryption only defines the last padding byte: its value is the length of the padding.
    private static func decrypt(_ data: Data, key: Data) throws -> Data
    {
        let block = kCCBlockSizeAES128
        try check(data.count >= 2 * block && data.count % block == 0)
        let bytes = data.map { $0 }, keyBytes = key.map { $0 }
        let iv = Array(bytes.prefix(block)), input = Array(bytes.dropFirst(block))
        var output = [UInt8](repeating: 0, count: input.count)
        var length = 0
        try check(CCCrypt(CCOperation(kCCDecrypt), CCAlgorithm(kCCAlgorithmAES), 0, keyBytes, keyBytes.count, iv,
                          input, input.count, &output, output.count, &length) == CCCryptorStatus(kCCSuccess))
        let padding = Int(try require(output.prefix(length).last))
        try check(padding >= 1 && padding <= block)
        return Data(output.prefix(length - padding))
    }

    /// Reads an ISO 8601 date, with or without fractional seconds.
    private static func date(_ text: String) throws -> Date
    {
        let formatter = ISO8601DateFormatter()
        if let date = formatter.date(from: text) {
            return date
        }
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return try require(formatter.date(from: text))
    }

    /// A timestamp that does not end before it begins and holds now, with five minutes between the two clocks.
    static func isTimely(created: Date, expires: Date, now: Date) -> Bool
    {
        let tolerance: TimeInterval = 300
        return created <= expires && created.timeIntervalSince(now) <= tolerance && now.timeIntervalSince(expires) <= tolerance
    }

    /// Decrypts a reply and verifies that its `Body` and timestamp are signed by the server.
    ///
    /// - Returns: An envelope that holds the verified `Body` and nothing else.
    static func verifiedReply(_ reply: Data, keys: ReplyKeys, now: Date = Date(), maximumAttributes: Int) throws -> Data
    {
        do {
            return try verify(reply, keys: keys, now: now, maximumAttributes: maximumAttributes)
        } catch {
            throw unverified
        }
    }

    /// The work of `verifiedReply`: structure, decryption, signature, digests, confirmation and timestamp, in this order.
    private static func verify(_ reply: Data, keys: ReplyKeys, now: Date, maximumAttributes: Int) throws -> Data
    {
        typealias Template = SOAPEngine.Constants.Encoding
        let dsig = Template.xmlSignature
        try XMLLimits.check(reply, maximumAttributes: maximumAttributes)
        // the parser counts the bytes with an Int32: a longer reply is refused, not a crash
        let length = try require(Int32(exactly: reply.count))
        // parsed where it is, without a copy
        let parsed = reply.withUnsafeBytes { bytes in
            bytes.withMemoryRebound(to: CChar.self) { xmlReadMemory($0.baseAddress, length, nil, nil, Int32(replyOptions)) }
        }
        let document = try require(parsed)
        defer { xmlFreeDoc(document) }
        
        // SOAP forbids a DTD, which could declare entities and identifiers
        try check(document.pointee.intSubset == nil)
        let envelope = try require(xmlDocGetRootElement(document))
        let namespace = try require(envelope.pointee.ns?.pointee.href.map { String(cString: $0) })
        try check(String(cString: envelope.pointee.name) == "Envelope"
                  && [Template.soap11, Template.soap12].contains(namespace))
        let header = try only("Header", namespace, in: envelope)
        let body = try only("Body", namespace, in: envelope)
        let security = try only("Security", Template.securityExtension, in: header)
        
        // read before decryption replaces it
        let bodyWasEncrypted = elements(of: body).contains { String(cString: $0.pointee.name) == "EncryptedData" }
        // a server that was sent an encrypted request answers in the same way: WCF does
        try check(!keys.encrypted || bodyWasEncrypted)
        
        let encryptedKeys = elements(of: security).filter { String(cString: $0.pointee.name) == "EncryptedKey" }
        try check(encryptedKeys.count <= 1)
        if let encryptedKey = encryptedKeys.first {
            // the clear text is parsed with the encoding of the reply, and checked as UTF-8
            let declared = document.pointee.encoding.map { String(cString: $0).lowercased() }
            try check(maximumAttributes <= 0 || ([nil, "utf-8", "utf8"].contains(declared)
                      && !reply.prefix(4).contains { $0 == 0 || $0 == 0xFE || $0 == 0xFF }))
            try decrypt(encryptedKey, key: keys.decryption, document: document,
                        envelope: envelope, security: security, body: body, maximumAttributes: maximumAttributes)
        }
        // nothing encrypted may remain unread
        try check(!(elements(of: body) + elements(of: security)).contains { String(cString: $0.pointee.name) == "EncryptedData" })
        
        let signature = try only("Signature", dsig, in: security)
        let signedInfo = try only("SignedInfo", dsig, in: signature)
        try check(isSmall(signedInfo))
        let canonicalization = "http://www.w3.org/2001/10/xml-exc-c14n#"
        try algorithm("CanonicalizationMethod", dsig, in: signedInfo, is: canonicalization)
        try algorithm("SignatureMethod", dsig, in: signedInfo, is: "http://www.w3.org/2001/04/xmldsig-more#rsa-sha256")
        let value = try base64(of: try only("SignatureValue", dsig, in: signature))
        try check(SecKeyVerifySignature(keys.server, .rsaSignatureMessagePKCS1v15SHA256,
                                        try canonical(signedInfo, in: document) as CFData, value as CFData, nil))
        
        var signed: [xmlNodePtr] = []
        for reference in elements(of: signedInfo).filter({ String(cString: $0.pointee.name) == "Reference" }) {
            let target = try element(uri: attribute("URI", of: reference), in: envelope)
            try algorithm("Transform", dsig, in: try only("Transforms", dsig, in: reference), is: canonicalization)
            try algorithm("DigestMethod", dsig, in: reference, is: "\(Template.xmlEncryption)sha256")
            try check(sha256(try canonical(target, in: document)) == text(of: try only("DigestValue", dsig, in: reference)))
            signed.append(target)
        }
        
        // what is read must be what is signed: these very elements, not others with their identifiers
        let timestamp = try only("Timestamp", Template.utility, in: security)
        try check(signed.contains(body) && signed.contains(timestamp))
        if let sent = keys.confirmation {
            // the reply to this request, not one of an earlier one: the server signs the signature it answers.
            // First that it is signed, then its value: nothing is compared with text that anyone could write
            let confirmation = try only("SignatureConfirmation", Template.securityExtension11, in: security)
            try check(signed.contains(confirmation)
                      && Data(base64Encoded: attribute("Value", of: confirmation), options: .ignoreUnknownCharacters) == sent)
        }
        // the identifiers of the requests of this library are signed too: a request sent back is not a reply,
        // also when one certificate serves both sides
        try check(elements(id: "body00", in: body).isEmpty)
        
        let created = try date(text(of: try only("Created", Template.utility, in: timestamp)))
        let expires = try date(text(of: try only("Expires", Template.utility, in: timestamp)))
        try check(isTimely(created: created, expires: expires, now: now))
        
        // Only the bytes whose digest was verified are delivered, in a new envelope. Writing the parsed message
        // again would also write what is not signed, as unused namespace declarations.
        var result = Data("<s:Envelope xmlns:s=\"\(namespace)\">".utf8)
        result.append(try canonical(body, in: document))
        result.append(Data("</s:Envelope>".utf8))
        return result
    }
}
