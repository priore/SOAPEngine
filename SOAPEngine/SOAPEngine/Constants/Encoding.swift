//
//  Encoding.swift
//  SOAPEngine
//
//  Created by Priore on 09/05/2020.
//  Copyright © 2012-2026 Priore.
//  Licensed under the Apache License 2.0. See LICENSE.md.
//

import Foundation

internal extension SOAPEngine.Constants
{
    /// Transfer encodings, namespaces and templates of the XML signature and encryption.
    struct Encoding
    {
        /// Transfer encoding of a MIME part.
        static let binaryType: String = "binary"
        /// Name of the HTTP header of the accepted compressions.
        static let acceptEncoding: String = "Accept-Encoding"
        
        // XML signature, in the format that WCF produces and reads
        /// Namespace of WS-Security 1.0 (`wsse`).
        static let securityExtension: String = "http://docs.oasis-open.org/wss/2004/01/oasis-200401-wss-wssecurity-secext-1.0.xsd"
        /// Namespace of WS-Security 1.1.
        static let securityExtension11: String = "http://docs.oasis-open.org/wss/oasis-wss-wssecurity-secext-1.1.xsd"
        /// Namespace of XML Encryption.
        static let xmlEncryption: String = "http://www.w3.org/2001/04/xmlenc#"
        /// Namespace of XML Signature.
        static let xmlSignature: String = "http://www.w3.org/2000/09/xmldsig#"
        /// Envelope namespace of SOAP 1.1.
        static let soap11: String = "http://schemas.xmlsoap.org/soap/envelope/"
        /// Envelope namespace of SOAP 1.2.
        static let soap12: String = "http://www.w3.org/2003/05/soap-envelope"
        /// Namespace of the WS-Security utility (`wsu`).
        static let utility: String = "http://docs.oasis-open.org/wss/2004/01/oasis-200401-wss-wssecurity-utility-1.0.xsd"

        // %0 creation date
        // %1 expiration date
        // %2 identifier
        /// `Timestamp` of a signed request.
        static let timestamp: String = "<wsu:Timestamp wsu:Id=\"%2\"><wsu:Created>%0</wsu:Created><wsu:Expires>%1</wsu:Expires></wsu:Timestamp>"

        // %0 soap namespace
        // %1 timestamp
        // %2 certificate base64
        // %3 signature
        /// `Security` header with the certificate and the signature.
        static let security: String = "<wsse:Security xmlns:wsse=\"http://docs.oasis-open.org/wss/2004/01/oasis-200401-wss-wssecurity-secext-1.0.xsd\" xmlns:wsu=\"http://docs.oasis-open.org/wss/2004/01/oasis-200401-wss-wssecurity-utility-1.0.xsd\" %0:mustUnderstand=\"1\">%1<wsse:BinarySecurityToken EncodingType=\"http://docs.oasis-open.org/wss/2004/01/oasis-200401-wss-soap-message-security-1.0#Base64Binary\" ValueType=\"http://docs.oasis-open.org/wss/2004/01/oasis-200401-wss-x509-token-profile-1.0#X509v3\" wsu:Id=\"x509cert\">%2</wsse:BinarySecurityToken>%3</wsse:Security>"

        // SignedInfo and Reference are written in exclusive canonical form (explicit end tags, sorted attributes):
        // what is signed is exactly this text plus the namespace inherited from Signature.
        // %0 identifier of the signed element
        // %1 digest value
        /// `Reference` of one signed element.
        static let reference: String = "<Reference URI=\"#%0\"><Transforms><Transform Algorithm=\"http://www.w3.org/2001/10/xml-exc-c14n#\"></Transform></Transforms><DigestMethod Algorithm=\"http://www.w3.org/2001/04/xmlenc#sha256\"></DigestMethod><DigestValue>%1</DigestValue></Reference>"

        // %0 references
        /// Content and end of `SignedInfo`.
        static let signedInfo: String = "<CanonicalizationMethod Algorithm=\"http://www.w3.org/2001/10/xml-exc-c14n#\"></CanonicalizationMethod><SignatureMethod Algorithm=\"http://www.w3.org/2001/04/xmldsig-more#rsa-sha256\"></SignatureMethod>%0</SignedInfo>"

        /// Opening tag of `SignedInfo`, with the namespace that it inherits.
        static let signedInfoStart: String = "<SignedInfo xmlns=\"http://www.w3.org/2000/09/xmldsig#\">"

        // %0 SignedInfo content
        // %1 signature value
        /// The whole `Signature` element.
        static let signature: String = "<Signature xmlns=\"http://www.w3.org/2000/09/xmldsig#\"><SignedInfo>%0<SignatureValue>%1</SignatureValue><KeyInfo><wsse:SecurityTokenReference xmlns:wsse=\"http://docs.oasis-open.org/wss/2004/01/oasis-200401-wss-wssecurity-secext-1.0.xsd\"><wsse:Reference URI=\"#x509cert\" ValueType=\"http://docs.oasis-open.org/wss/2004/01/oasis-200401-wss-x509-token-profile-1.0#X509v3\"></wsse:Reference></wsse:SecurityTokenReference></KeyInfo></Signature>"
        
        // XML encryption of the Body content, same reference
        // %0 recipient subject key identifier
        // %1 AES key encrypted with the recipient public key
        /// The AES key, encrypted for the server.
        static let encryptedKey: String = "<xenc:EncryptedKey xmlns:xenc=\"http://www.w3.org/2001/04/xmlenc#\" Id=\"key00\"><xenc:EncryptionMethod Algorithm=\"http://www.w3.org/2001/04/xmlenc#rsa-oaep-mgf1p\"><DigestMethod xmlns=\"http://www.w3.org/2000/09/xmldsig#\" Algorithm=\"http://www.w3.org/2000/09/xmldsig#sha1\"/></xenc:EncryptionMethod><KeyInfo xmlns=\"http://www.w3.org/2000/09/xmldsig#\"><wsse:SecurityTokenReference><wsse:KeyIdentifier EncodingType=\"http://docs.oasis-open.org/wss/2004/01/oasis-200401-wss-soap-message-security-1.0#Base64Binary\" ValueType=\"http://docs.oasis-open.org/wss/2004/01/oasis-200401-wss-x509-token-profile-1.0#X509SubjectKeyIdentifier\">%0</wsse:KeyIdentifier></wsse:SecurityTokenReference></KeyInfo><xenc:CipherData><xenc:CipherValue>%1</xenc:CipherValue></xenc:CipherData><xenc:ReferenceList><xenc:DataReference URI=\"#encrypted00\"/><xenc:DataReference URI=\"#signature00\"/></xenc:ReferenceList></xenc:EncryptedKey>"

        // %0 identifier
        // %1 Content (the Body content) or Element (the signature)
        // %2 initialization vector and ciphertext
        /// One encrypted element or content.
        static let encryptedData: String = "<xenc:EncryptedData xmlns:xenc=\"http://www.w3.org/2001/04/xmlenc#\" Id=\"%0\" Type=\"http://www.w3.org/2001/04/xmlenc#%1\"><xenc:EncryptionMethod Algorithm=\"http://www.w3.org/2001/04/xmlenc#aes256-cbc\"/><xenc:CipherData><xenc:CipherValue>%2</xenc:CipherValue></xenc:CipherData></xenc:EncryptedData>"
    }
}
