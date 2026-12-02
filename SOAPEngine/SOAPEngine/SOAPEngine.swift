//
//  SOAPEngine.swift
//
//  Created by Priore on 04/2020.
//  Copyright © 2012-2026 Priore.
//  Licensed under the Apache License 2.0. See LICENSE.md.
//
//  https://github.com/priore
//
// Version      : 2.0.0-beta.1
// Changelog    : https://github.com/priore/SOAPEngine/blob/master/CHANGELOG.md
// Updates      : https://github.com/priore/SOAPEngine
//

import Foundation

/// Generic SOAP client class.
@objc public class SOAPEngine : NSObject, SOAPConnectionProtocol, SOAPWSDLProtocol
{
    /// Alias for array data types. Example : `["a", "b"]`.
    public typealias Array = [Any]
    /// Alias for Attributes data types. Example : `["currency": "EUR"]`.
    public typealias Attributes = [String: String]
    /// Alias for Dictionary data types. Example : `["name": "Anna", "age": 30]`.
    public typealias Dictionary = [String: Any]

    /// Receives the request ready to be sent and returns the one to send; `nil` keeps it unchanged.
    public typealias didBeforeSendingURLRequest = (URLRequest?) -> URLRequest?
    /// Bytes sent so far and bytes to send.
    public typealias didSendDataSize = (Int64, Int64) -> Void
    /// Response of the server and its HTTP status code; return `false` to stop the transfer.
    public typealias didReceiveResponse = (URLResponse?, Int) -> Bool
    /// Bytes received so far and bytes expected (zero or less when unknown).
    public typealias didReceiveDataSize = (Int64, Int64) -> Void
    /// Data of the reply, not yet verified; returns the data to parse (`nil` or empty data: nothing is parsed, unless the delegate, called after it, returns other data).
    public typealias didBeforeParsingResponseData = (Data?) -> Data?
    /// Result of the call, as the type declared by the closure, and HTTP status code.
    public typealias didComplete<T> = (T?, Int) -> Void
    /// Status code (HTTP, `NSURLError` or other) and error.
    public typealias didFailed = (Int, Error?) -> Void
    /// Progress of the download of one call.
    public typealias didReceivedProgress = (Progress) -> Void
    /// Progress of the upload of one call.
    public typealias didSendedProgress = (Progress) -> Void
    /// MIME parts of an **MTOM** reply.
    public typealias didMimeParts = ([MIME]) -> Void
    
    /// Return a shared instance of **SOAPEngine** class. Example : `SOAPEngine.share.requestURL(url, soapAction: action)`
    /// Parameters and settings are those of the instance: tasks or threads that call services together need an
    /// engine each.
    // not checked by the compiler, so that Swift 6 code can use it: as any engine, it must not be changed
    // on one thread while another one starts a call
    @objc nonisolated(unsafe) public static var share = SOAPEngine()
    /// Return the current request **URL**, that of the latest request prepared.
    /// Example : `https://example.com/service.asmx`.
    @objc public var currentRequestURL: URL? {
        return self.locked { self.latestRequest.url }
    }
    /// Return the current **SOAPAction** value. Example : `"http://example.com/SayHello"`.
    @objc public var soapAction: String? {
        return self.locked { self.latestRequest.soapAction }
    }
    /// Return the current method name. Example : `"SayHello"`.
    @objc public var methodName: String? {
        return self.locked { self.latestRequest.methodName }
    }
    /// The **URLResponse** of the latest call that ended, `nil` before the first one or without a response.
    @objc public var response: URLResponse? {
        return self.locked { self.latestReply.response }
    }
    /// Sets encoding type for request and returns the encoding type of response. Default `.utf8`.
    /// Example : `soap.encoding = .isoLatin1`.
    public var encoding: String.Encoding = .utf8
    /// **SOAPAction** value to send in the header instead of that of each request. `nil` sends that of each request.
    /// Example : `soap.soapActionRequest = "http://example.com/IService/SayHello"`.
    @objc public var soapActionRequest: String?
    /**
        Adds the quotes in the **SOAPAction** header.
     
        Example :
     
            // sets to false, with an action made of letters, digits and `_` only
            SOAPAction = SayHello
            // sets to true
            SOAPAction = "SayHello"

        - Note: Any other action, a URL for example, is always quoted.
     */
    @objc public var actionQuotes: Bool = false
    /**
        Add last path slash for action namespace.
        
        Example :
     
            // sets to false
            xmlns="http://temp.org"
            // sets to true
            xmlns="http://temp.org/"
     */
    @objc public var actionNamespaceSlash: Bool = false
    /**
        Add attributes on **SOAPAction** tag
     
        Like :
     
            <soapAction attr="value">
            ...
            </soapAction>
     */
    @objc public var actionAttributes: SOAPEngine.Attributes?
    /// Sets a custom name for the **User-Agent**. Default `"SOAPEngine"`. Example : `"MyApp/1.0"`.
    @objc public var userAgent: String = Constants.Strings.SOAPDomain
    /**
        Sets a custom date format for dates.
     
        Default is '**yyyy-MM-dd**'
     */
    @objc public var dateFormat: String = "yyyy-MM-dd"
    /// Sets request cache policy. Default `.reloadIgnoringLocalCacheData`.
    @objc public var cachePolicy: URLRequest.CachePolicy = .reloadIgnoringLocalCacheData
    /// Sets to indicate that the nil values are replaced with **xsi:nil="true"**. Default `false`: they are left out.
    @objc public var replaceNillable: Bool = false
    /// Sets the type of permission you want to use, with its credentials. Default type `.none`.
    /// Example : `soap.authorization.type = .basic`.
    @objc public var authorization: SOAPEngine.AuthorizationType = SOAPEngine.AuthorizationType()
    
    /**
        Sets the SOAP version you want to use.
     
     */
    @objc public var version: SOAPEngine.Version = .version_1_1 {
        didSet {
            // sets xpath to root
            if self.version == .rest {
                self.xPath = Constants.Strings.dot
            }
        }
    }
    
    /// The most bytes a reply, or a WSDL, may have once decompressed: the transfer is stopped before it holds more, and
    /// the call fails with `NSURLErrorDataLengthExceedsMaximum`. Default 0; 0 or less is no limit: set it to bound the memory that
    /// a server can make the application use, above the size of the largest attachment you expect.
    @objc public var maximumReplySize: Int = 0

    /// The most attributes, namespace declarations included, that an element of a reply or of a WSDL may have.
    /// The XML parser of the system takes a time that grows with their square: such a reply is refused before it is
    /// parsed. So are, while the check is on, a document type other than a plain one (also inside a comment or CDATA), an
    /// XML declaration that is not in the standard form, other encodings than UTF-8, UTF-16 and the common ones
    /// compatible with ASCII, and an encrypted reply that is not UTF-8.
    /// Default 1000; 0 or less checks nothing, except for the reply to a signed request, where it only removes the limit
    /// on the attributes.
    @objc public var maximumAttributes: Int = 1000

    /**
        For a signed request, reads only a reply that confirms its signature: the signed `SignatureConfirmation` of
        WS-Security 1.1. So the reply to an earlier request cannot be taken for this one.

        Set it only for a service that sends it (WCF: WS-Security 1.1 with `RequireSignatureConfirmation`): the reply of
        another one is refused. It requires a certificate of type `.sign` or `.signAndEncryption`, or nothing is sent.
        Default off.
     */
    @objc public var requiresSignatureConfirmation: Bool = false

    /// In the `userInfo` of the error of a signed request: the fault string of a reply with HTTP status 400 or more
    /// that cannot be verified. **Anyone could have written it**: do not show it as a message of the server.
    @objc public static let unverifiedFaultStringKey = "SOAPEngineUnverifiedFaultString"

    /// In the `userInfo` of the error of a **SOAP** fault: its code as the service writes it, a text
    /// (`faultcode` of SOAP 1.1, `Code/Value` of SOAP 1.2).
    @objc public static let faultCodeKey = "SOAPEngineFaultCode"

    /// In the `userInfo` of the error of a SOAP 1.2 fault: the values of its `Subcode` elements, an array of texts,
    /// the outermost first.
    @objc public static let faultSubcodesKey = "SOAPEngineFaultSubcodes"

    /**
        Enables MTOM mechanism.
     
        Enables the reception/sending data through the MTOM mechanism, as MIME parts.
     
        Use the _mimePart_ method to get data of a specific part or use the _mimeParts_ property or the _MIMEPart_ delegate to retrieve all parts.
     
        - Note: SOAP 1.1 supports MTOM just on **basicHttpBinding**.
        - Note: SOAP 1.2 MTOM is tested on a WCF custom binding with `MtomMessageEncodingBindingElement` (`Soap12WSAddressing10`); `wsHttpBinding` with its default message security is not supported.
        
     */
    @objc public var enableMTOM: Bool = false
    /// Returns all MIME parts of the reply of the latest call that ended. While a reply is read, use those that
    /// `didMimeParts` gives.
    @objc public var mimeParts: [MIME] {
        return self.locked { self.latestReply.mimeParts }
    }
    /// Sets HTTP protocol method when **version** property is sets to REST. Default `.post`. Example : `.get`.
    @objc public var restMethod: SOAPEngine.HTTPMethod = .post
    /**
        Sets the content of the **SOAP** header for the `.custom` authorization, as an XML string or a dictionary.
        An XML string is written as it is: escape the values that you put in it.

        Example :

            soap.authorization.type = .custom
            soap.header = ["Credentials": ["Token": "abc123"]]
     */
    @objc public var header: Any?
    /// Enables communication with servers that have self-signed certificates. Default `false`.
    /// - Note: Without a `.pinning` certificate any server certificate is accepted: do not use it in production.
    @objc public var selfSigned: Bool = false
    /// Enables the attribute **xsi:type="xsd:..."** in the requests. Default `false`.
    @objc public var xsdDataTypes: Bool = false
    /// Enables retrieval the attributes of the tags in the SOAP response. Default `false`.
    @objc public var retrievesAttributes: Bool = false
    /// Enables the conversion of special characters in a compatible html format. Default `false`.
    @objc public var escapingHTML: Bool = false
    /// Sets default SOAP namespace **<soap:Envelope...**. Default `"soap"`. Example : `"soapenv"`.
    @objc public var soapNamespace: String = "soap"
    /// Sets the default tag name, default is **input**, for a value without key and for the arrays, sets and
    /// dictionaries that are items of an array without sub-key.
    @objc public var defaultTagName: String = Constants.Strings.defaultTagName
    /**
        Sets the custom attributes for Envelope tag in xml string or dictionary.
     
        Use this for extra namespace definitions like **xmlns:tmp="http://temp.org"**.
     */
    @objc public var envelope: Any?
    /// Sets the custom attributes for Body tag. Default empty. Example : `["Id": "body"]`.
    @objc public var bodyAttributes: SOAPEngine.Attributes = [:]
    /// Sets the default xPath query to retrieves data from SOAP response message.
    ///
    /// The default gives the elements of the result, as in 1.x. When nothing is found at this level (a single value),
    /// the whole body is returned. Use `/*/*` to always get the whole body (`Body`, `Header`).
    @objc public var xPath: String = Constants.Strings.resultXPath
    /// Sets the time out for all requests, in seconds. Default `60`.
    @objc public var requestTimeout: TimeInterval = 60
    /// Sets the password of the **AES256** encryption: every parameter value is sent encrypted (base64) and every
    /// value of the response is decrypted. The values of a custom header dictionary are encrypted too.
    /// Not encrypted: attributes, a header or parameters given as ready XML, MIME parts (MTOM).
    /// An empty password means no encryption.
    ///
    /// - Note: Sets this property before using _setParam_ method.
    @objc public var encryptionPassword: String?
    /// Block mode of the AES256 encryption, `.ecb` is the format of version 1.x.
    ///
    /// - Note: Sets this property before using _setParam_ method.
    @objc public var encryptionMode: SOAPEngine.EncryptionMode = .ecb

    /// Storage of the deprecated `legacyArrayItemNames`.
    internal var usesLegacyArrayItemNames: Bool = false

    /// Last value set through the 1.x `encryptionType`, `nil` when it was never set.
    internal var legacyEncryption: Bool?

    /// The cipher of the current settings, `nil` when values are sent in clear.
    private var cipher: AESCipher?
    {
        // the 1.x switch turns the encryption off and keeps the password, to turn it on again
        guard self.legacyEncryption != false else {
            return nil
        }
        return self.cipherOverride ?? AESCipher(password: self.encryptionPassword, mode: self.encryptionMode, encoding: self.encoding)
    }

    /**
        Sets the local certificates to be used with server communication, encryption or sign SOAP message.

        With a certificate of type `.sign` (**p12**) the request carries an XML signature of the `Body` and of the
        timestamp only: SOAP header content, HTTP headers and `SOAPAction` are not covered.
        Adding the **CER** (DER) certificate of the server with type `.encryption`, the `Body` content is also
        encrypted, and so is the signature (the rest of the header stays in clear).
        `.encryption` without `.sign` sends nothing.
        Without `.encryption` the signature is in clear.
        The reply must be signed by the server, whose certificate is the `.verification` one, or else the
        `.encryption` one: without it nothing is sent. Signed replies with a text over 10 MB are refused. The signature must cover the `Body` and a valid timestamp,
        otherwise the call fails and gives no data. Encrypted replies are decrypted, and only the `Body` is
        read: SOAP header content of the reply is discarded. Faults with an HTTP error status are reported
        even when unsigned, so their text is not authenticated. Unless `requiresSignatureConfirmation` is set, the reply
        is not tied to its request: an earlier reply of the server is accepted while its timestamp is valid.
        Before macOS 15 (iOS 18, tvOS 18, watchOS 11) reading the **p12** may add its private key to the keychain.
        A `.signAndEncryption` certificate (**p12**), shared with the server, does all of it alone: it signs,
        the server encrypts and signs with the same one, and it cannot be combined with those types.
        With a shared key, whoever holds it can forge replies, and a request signed with it by other software
        can pass as a reply while its timestamp is valid. Two certificates avoid this.

        **Reminder**: to convert a PEM certificate, like PayPal certificate, to a p12 use the command shown below:
     
            openssl pkcs12 -export -in cert_key_pem.txt -inkey cert_key_pem.txt -out paypal_cert.p12
     */
    @objc public var certificates: [SOAPEngine.Certificate] = []
    
    /// Version 1.x property: SOAPEngine is under the Apache 2.0 license and needs no key.
    @available(*, deprecated, message: "SOAPEngine needs no license key: this property does nothing.")
    @objc public var licenseKey: String?
    
    /// Sets the receiver of the delegates. The reference is weak: keep the object alive.
    /// Example : `soap.delegate = self`.
    @objc public weak var delegate: SOAPEngineProtocol?
    
    /// `DispatchQueue` passed to the `URLSessions` requests. Default: a queue of the engine, not the main one.
    @objc public var requestQueue: DispatchQueue?
    /// `DispatchQueue` passed to the serialization processes. Default: a queue of the engine; `nil` reads the reply
    /// on the queue that delivers it.
    @objc public var parsingQueue: DispatchQueue?

    /**
        Last HTTP status code received.
     
        - warning: Deprecated but maintained for compatibility with v.143.
        - note: The `statusCode` property has become obsolete, use status code returned from closures or delegates.
     */
    @available(*, deprecated, message: "The `statusCode` property has become obsolete, use status code returned from closures or delegates.")
    @objc public var statusCode: NSInteger {
        get { return self.locked { self.latestReply.statusCode } }
        set { self.locked { self.latestReply.statusCode = newValue } }
    }

    /// Prefix of the class names to replace, when a class name is used as a tag. Needs `replacePrefixObjectName`.
    ///
    /// - Note: Sets this property before using _setParam_ method.
    @objc public var prefixObjectName: NSString?
    /// Replacement of `prefixObjectName`. Example : prefix `"MyApp"`, replacement `""` writes the tag of `MyAppUser` as `User`.
    @objc public var replacePrefixObjectName: NSString?

    // MARK: - Legacy properties (version 1.x)
    // Properties with a 2.0 substitute (`username`, `password`, `realm`, `email`, `signature`, `token`,
    // `authorizationMethod`, `clientCertificate*`, `encryptionType`) are forwarded in Deprecated.swift.
    // The ones below have no substitute and are kept only so that 1.x code keeps compiling.

    /// `true` returns the whole message (`Header`, `Body`), `false` the elements of the result: a shortcut for `xPath`.
    @available(*, deprecated, message: "Use the `xPath` property: `/*/*` for the whole message.")
    @objc public var responseHeader: Bool {
        get { return self.xPath == Constants.Strings.xPath }
        set {
            if newValue {
                self.xPath = Constants.Strings.xPath
            }
            else if self.xPath == Constants.Strings.xPath {
                // only undo the whole message: a custom `xPath` stays
                self.xPath = Constants.Strings.resultXPath
            }
        }
    }
    /// Unavailable: social login of version 1.x.
    @available(*, unavailable, message: "Social login is no longer supported, use Facebook SDK (or similar) and set `authorization.token`.")
    @objc public var apiKey: String? { get { nil } set {} }
    /// Unavailable: social login of version 1.x.
    @available(*, unavailable, message: "Social login is no longer supported, use Facebook SDK (or similar) and set `authorization.token`.")
    @objc public var socialName: String? { get { nil } set {} }

    // MARK: - Private properties
    
    /// Dictionary of the latest call that ended.
    internal var dictResponse: SOAPEngine.Dictionary? {
        return self.locked { self.latestReply.dictionary }
    }
    /// Where the single-value getters start, of one reply: its first value in document order or, when its result is
    /// not read from elements, such as a JSON, its dictionary.
    internal var firstValueSource: Any? {
        return self.locked { self.latestReply.firstValue ?? self.latestReply.dictionary }
    }
    /// Attachments of the request being prepared: `mimeParts` holds those of the reply.
    private var requestMimes: [MIME] = []
    /// Guards the parameters, which `setParam` may add from several threads while a request is written.
    private let requestLock = NSRecursiveLock()
    /// The reply of the latest call that ended, published all together. Guarded by `callLock`.
    private var latestReply: (statusCode: NSInteger, response: URLResponse?, dictionary: SOAPEngine.Dictionary?, mimeParts: [MIME], firstValue: Any?) =
        (NSURLErrorUnknown, nil, nil, [], nil)
    /// The call that `latestReply` is of. Guarded by `callLock`.
    private weak var latestCall: ReadingState?
    /// The latest request prepared. Guarded by `callLock`.
    private var latestRequest: (url: URL?, soapAction: String?, methodName: String?)

    /// Of the latest WSDL read. Guarded by `requestLock`.
    private var apiVersion: String?
    /// XML of the parameters of the next request, already written by `setParam`.
    private var params: String = Constants.Strings.Empty
    {
        didSet {
            if self.params.count == 0 {
                self.paramsCiphers = []
                self.invalidXML = nil
            }
        }
    }
    /// For the tests only: used instead of the cipher of `encryptionPassword`.
    internal var cipherOverride: AESCipher?
    /// How the parameters were written: `AESCipher.fingerprint` of each encryption used, empty for a value in clear.
    /// The request is sent only with the encryption that they all have.
    private var paramsCiphers: Set<Data> = []
    /// Why the parameters, with an invalid name or character, must not be sent.
    private var invalidXML: String?

    /// Guards the calls in flight and what the engine publishes of them. Never held while the application is called.
    private let callLock = NSLock()
    /// The calls that `cancel` reaches. Weak: a call lives as long as its connections and its reading do.
    private let calls = NSHashTable<ReadingState>.weakObjects()
    /// Set by `didComplete`: converts the reply into the type of the closure of the application.
    private var completeHandler: ((Data?, Int, SOAPEngine.Dictionary?, ReadingState) -> Void)?
    
    // closures
    /// Registered by `didBeforeSendingURLRequest(_:)`. Each call copies the closures that follow when it starts.
    private var didBeforeSendingURLRequest: SOAPEngine.didBeforeSendingURLRequest?
    /// Registered by `didSendDataSize(_:)`.
    private var didSendDataSize: SOAPEngine.didSendDataSize?
    /// For the 1.x methods: the latest piece sent and the bytes to send.
    private var didSendPiece: SOAPEngine.didSendDataSize?
    /// Registered by `didResponseCode(_:)`.
    private var didReceiveResponse: SOAPEngine.didReceiveResponse?
    /// Registered by `didReceiveDataSize(_:)`.
    private var didReceiveDataSize: SOAPEngine.didReceiveDataSize?
    /// Registered by `didBeforeParsingResponseData(_:)`.
    private var didBeforeParsingResponseData: SOAPEngine.didBeforeParsingResponseData?
    /// Registered by `didFailed(_:)`.
    private var didFailed: SOAPEngine.didFailed?
    /// Registered by `didSendedProgress(_:)`.
    private var didSendedProgress: SOAPEngine.didSendedProgress?
    /// Registered by `didReceivedProgress(_:)`.
    private var didReceivedProgress: SOAPEngine.didReceivedProgress?
    /// Registered by `didMimeParts(_:)`.
    private var didMimeParts: SOAPEngine.didMimeParts?

    /**
        Creates an engine with the default settings.

        Example :

            let soap = SOAPEngine()
     */
    @objc public override init()
    {
        // default global queue
        let global = DispatchQueue.global()
        self.requestQueue = DispatchQueue(label: "com.prioregroup.requestQueue", target: global)
        self.parsingQueue = DispatchQueue(label: "com.prioregrouop.parsingQueue", target: global)
    }
    
    /// The object with the URL, **SOAPAction** and method name of the latest request prepared.
    @objc public override var description: String
    {
        return "<\(self): RequestURL: \(empty(self.currentRequestURL)), \(Constants.Strings.SOAPAction): \(empty(self.soapAction)), MethodName: \(empty(self.methodName))>"
    }
    
    deinit
    {
        self.cancel()
    }
    
    // MARK: - GetValues
    
    /**
        Returns the MIME part of a specific ID, equivalent to the Content-ID, for MTOM mode.
        The part is one of `mimeParts`, those of the latest call that ended.
        The whole id must match, ignoring case and accents, with or without `<` and `>` around it. Of two parts with one id,
        the first is returned.

        Example :

            let part = soap.mimePart(id: "<attachment-1@example.com>")

        - Parameter id: Content-ID of the part.
        - Returns: The part, or `nil` when there is none with that id.
     */
    @objc public func mimePart(id: String) -> MIME?
    {
        return self.mimeParts.first(where: { id.bareContentID.equal($0.id.bareContentID) })
    }
    
    /// Runs `work` while holding `callLock`.
    private func locked<T>(_ work: () -> T) -> T
    {
        self.callLock.lock()
        defer { self.callLock.unlock() }
        return work()
    }

    // MARK: - SetValues
    
    /**
        Sets a request parameter with a specific key and attribues.
        Parameters are written in the order of the calls, for the next request only.

        Example :

            soap.setParam("Anna", forKey: "name")
                .setParam(10, forKey: "price", attributes: ["currency": "EUR"])

        For _REST_ in _HTTP GET_ mode it is necessary to set the parameters inside a parent container to generate the right url with the parameters:

            let params = [
                "param1": value1,
                "param2": value2
            ]

            soap.setParam(
                params,
                forKey: "root")

        - Note: in MTOM mode only a `SOAPEngine.MIME` value is sent as an attachment: set its `type` and `disposition`.
          *Data* and images stay in the XML, as Base64 text (images as PNG).

        - Parameters:
            - value: value of parameter, can be any value, simple value, dictionary or a complex object.
            - key: key (XML tag) name of parameter, when `nil`, `defaultTagName` is used.
            - attributes: attributes for XML tag.
        - Returns: Current instance of object.
     */
    @discardableResult
    @objc public func setParam(_ value: Any?, forKey key: String? = nil, attributes: SOAPEngine.Attributes? = nil) -> Self
    {
        self.setParam(value, forKey: key, subKeyName: nil, attributes: attributes)
        return self
    }
    
    /**
        Sets a request parameter with a specific subkey and attribues in a parent key.

        Example :

            soap.setParam(["Anna", "Bob"], forKey: "names", subKeyName: "name")
            // <names><name>Anna</name><name>Bob</name></names>

        - Parameters:
            - value: value of parameter, can be any value, simple value, dictionary or a complex object.
            - key: parent key (XML tag) name of parameter.
            - subKeyName: sub-key (XML tag) name of parameter.
            - attributes: attributes for XML tag.
        - Returns: Current instance of object.
     */
    @discardableResult
    @objc public func setParam(_ value: Any?, forKey key: String? = nil, subKeyName: String? = nil, attributes: SOAPEngine.Attributes? = nil) -> Self
    {
        self.requestLock.lock()
        defer { self.requestLock.unlock() }
        
        if let prefix = self.prefixObjectName, let replacement = self.replacePrefixObjectName {
            Thread.current.threadDictionary[classPrefixThreadKey] = (prefix as String, replacement as String)
        }
        defer { Thread.current.threadDictionary[classPrefixThreadKey] = nil }
        
        // read once: the password may change while the value is written
        let cipher = self.cipher
        
        // appended below as it is: a request that asks for another encryption later must not be sent
        let length = self.params.utf8.count
        defer {
            if self.params.utf8.count > length {
                self.paramsCiphers.insert(cipher?.fingerprint ?? Data())
            }
        }
        
        // checked after the parameter is appended: the request must not be sent
        // what the caller found so far (a request being written adds the PayPal version) is put back at the end
        let found = takeInvalidXML()
        defer {
            if let reason = takeInvalidXML(), self.params.count > 0 {
                self.invalidXML = reason
            }
            if let reason = found {
                recordInvalidXML(reason)
            }
        }
        
        // the shared per-thread formatter serializes `Date` values with the format set by the user
        DateFormatter.prepare(format: self.dateFormat)
        
        // the value is turned into XML now, with the settings of this moment. The branches go from the most specific kind
        // of value to the least: Swift collection, Foundation or MIME object, any other Swift value, no value
        withArrayItemNames(defaultTag: self.defaultTagName, legacy: self.usesLegacyArrayItemNames) {
            if let v = value, !(type(of: v) is NSObject.Type), [.collection, .set].contains(Mirror(reflecting: v).displayStyle) {
                // Swift array or set: its items may be Swift structs, which an `NSArray` would only hold as opaque boxes
                self.params.append(anyToXML(v,
                                            key: key ?? self.defaultTagName,
                                            subKeyName: subKeyName,
                                            attributes: attributes,
                                            xsiType: self.xsdDataTypes,
                                            replaceNillable: self.replaceNillable,
                                            escapingHTML: self.escapingHTML,
                                            cipher: cipher,
                                            mimes: &self.requestMimes))
            }
            else if let v = value, v is NSObject,
                    let xml = itemXML(v,
                                      key: key ?? self.defaultTagName,
                                      subKeyName: subKeyName,
                                      attributes: attributes,
                                      xsiType: self.xsdDataTypes,
                                      replaceNillable: self.replaceNillable,
                                      escapingHTML: self.escapingHTML,
                                      cipher: cipher,
                                      mimes: &self.requestMimes) {
                self.params.append(xml)
            }
            else if let v = value {
                // Swift struct, enum or class that is not an NSObject
                let xml = anyToXML(v,
                                   key: key ?? self.defaultTagName,
                                   subKeyName: subKeyName,
                                   attributes: attributes,
                                   xsiType: self.xsdDataTypes,
                                   replaceNillable: self.replaceNillable,
                                   escapingHTML: self.escapingHTML,
                                   cipher: cipher,
                                   mimes: &self.requestMimes)
                self.params.append(xml)
            }
            else if self.replaceNillable {
                let name = key ?? self.defaultTagName
                checkXMLName(name)
                let xml = SOAPEngine.Constants.XML.elementNillable.format(name, attributes?.stringAttributes)
                self.params.append(xml)
            }
        }
        
        return self
    }
    
    /**
        Clear all parameters, usually used before a new request with the same instance.

        Example :

            soap.clearValues().setParam("Anna", forKey: "name")

        - Returns: Current instance of object.
     */
    @discardableResult
    @objc public func clearValues() -> Self
    {
        self.requestLock.lock()
        defer { self.requestLock.unlock() }
        
        self.params = Constants.Strings.Empty
        self.requestMimes.removeAll()
        return self
    }
    
    // MARK: - Requests

    /**
        Web service async request. The reply goes to the closures, the delegate and the notifications.

        Example :

            soap.requestURL("https://example.com/service.asmx", soapAction: "http://example.com/SayHello")

        - Parameters:
            - asmxURL: String or URL of asmx/svc service. A `?wsdl` string with an operation name as `soapAction` reads the
              WSDL first.
            - soapAction: Complete SOAPAction name. It is required: without it the call fails.
     */
    @objc public func requestURL(_ asmxURL: Any?, soapAction: String? = nil)
    {
        self.send(to: asmxURL, soapAction: soapAction, reading: self.newCall(self.currentSettings()))
    }
    
    /// The state of a new call, which `cancel` reaches from now on.
    private func newCall(_ settings: CallSettings) -> ReadingState
    {
        let call = ReadingState(settings: settings)
        self.locked { self.calls.add(call) }
        return call
    }
    
    /// Read by the thread that starts a call.
    internal func currentSettings() -> CallSettings
    {
        var ret = CallSettings()
        ret.version = self.version
        ret.xPath = self.xPath
        ret.enableMTOM = self.enableMTOM
        ret.retrievesAttributes = self.retrievesAttributes
        ret.encoding = self.encoding
        ret.cipher = self.cipher
        ret.legacyEncryption = self.legacyEncryption
        ret.encryptionPassword = self.encryptionPassword
        ret.maximumAttributes = self.maximumAttributes
        ret.maximumReplySize = self.maximumReplySize
        ret.requiresSignatureConfirmation = self.requiresSignatureConfirmation
        ret.certificates = self.certificates.map { $0.snapshot() }
        ret.selfSigned = self.selfSigned
        ret.authorization = self.authorization.snapshot()
        ret.actionAttributes = self.actionAttributes
        ret.actionNamespaceSlash = self.actionNamespaceSlash
        ret.actionQuotes = self.actionQuotes
        ret.soapActionRequest = self.soapActionRequest
        ret.soapNamespace = self.soapNamespace
        ret.envelope = self.envelope
        ret.header = self.header
        ret.bodyAttributes = self.bodyAttributes
        ret.restMethod = self.restMethod
        ret.dateFormat = self.dateFormat
        ret.defaultTagName = self.defaultTagName
        ret.usesLegacyArrayItemNames = self.usesLegacyArrayItemNames
        ret.xsdDataTypes = self.xsdDataTypes
        ret.escapingHTML = self.escapingHTML
        ret.userAgent = self.userAgent
        ret.cachePolicy = self.cachePolicy
        ret.requestTimeout = self.requestTimeout
        ret.requestQueue = self.requestQueue
        ret.parsingQueue = self.parsingQueue
        ret.delegate = self.delegate
        ret.didBeforeSendingURLRequest = self.didBeforeSendingURLRequest
        ret.didSendDataSize = self.didSendDataSize
        ret.didSendPiece = self.didSendPiece
        ret.didReceiveResponse = self.didReceiveResponse
        ret.didReceiveDataSize = self.didReceiveDataSize
        ret.didBeforeParsingResponseData = self.didBeforeParsingResponseData
        ret.didFailed = self.didFailed
        ret.didSendedProgress = self.didSendedProgress
        ret.didReceivedProgress = self.didReceivedProgress
        ret.didMimeParts = self.didMimeParts
        ret.completeHandler = self.completeHandler
        return ret
    }
    
    /// Creates and sends a request. `replaying` holds the parameters of a request that is sent again.
    private func send(to address: Any?, soapAction: String?, replaying: SOAPConnection.Parameters? = nil,
                      reading: ReadingState)
    {
        // a cancelled call prepares nothing: its hooks are not called
        if reading.isCanceled {
            return
        }
        
        // create the request
        guard let (request, replyKeys, parameters) = self.createRequest(to: address, soapAction: soapAction, replaying: replaying, reading: reading) else {
            return
        }
        reading.markParametersTaken()
        
        let settings = reading.settings
        let conn = SOAPConnection()
        conn.replyKeys = replyKeys
        conn.maximumReplySize = settings.maximumReplySize
        conn.maximumAttributes = settings.maximumAttributes
        conn.reading = reading
        conn.parameters = parameters
        conn.selfSigned = settings.selfSigned
        conn.username = settings.authorization.username
        conn.password = settings.authorization.password
        conn.identity = settings.certificates.first(where: { $0.type == .default })
        conn.pin = settings.certificates.first(where: { $0.type == .pinning })
        conn.queue = settings.requestQueue
        conn.delegate = self
        
        // cancelled while it was being prepared, as by a hook: nothing is sent
        if reading.isCanceled {
            return
        }
        
        // seen by `cancel` before it starts, and before the reply can send the request again with another one
        self.locked { reading.connection = conn }
        
        // call webservice: a connection cancelled meanwhile does not start
        conn.loadRequest(request: request)
    }
    
    /**
        Reads the **WSDL** and then sends the request of `operation` to the address that it declares.

        - Parameters:
            - wsdlURL: String or URL of WSDL service descripiton.
            - operation: Operation name.
            - reading: the call to go on with; `nil` starts a new one.
     */
    internal func startWSDL(_ wsdlURL: Any, operation: String, reading: ReadingState? = nil)
    {
        let reading = reading ?? self.newCall(self.currentSettings())
        if reading.isCanceled {
            return
        }
        // when the WSDL is asked for directly, the parameters of the engine are those of this call
        self.requestLock.lock()
        if reading.parameters == nil {
            reading.parameters = self.takeParameters()
            reading.markParametersTaken()
        }
        self.requestLock.unlock()
        
        let settings = reading.settings
        let wsdl = SOAPWSDL()
        wsdl.maximumReplySize = settings.maximumReplySize
        wsdl.maximumAttributes = settings.maximumAttributes
        wsdl.encoding = settings.encoding
        wsdl.userAgent = settings.userAgent
        wsdl.authorizationMethod = settings.authorization.type
        wsdl.cachePolicy = settings.cachePolicy
        wsdl.version = settings.version
        wsdl.selfSigned = settings.selfSigned
        wsdl.requestTimeout = settings.requestTimeout
        wsdl.username = settings.authorization.username
        wsdl.password = settings.authorization.password
        wsdl.identity = settings.certificates.first(where: { $0.type == .default })
        wsdl.pin = settings.certificates.first(where: { $0.type == .pinning })
        wsdl.requestQueue = settings.requestQueue
        wsdl.parsingQueue = settings.parsingQueue
        wsdl.delegate = self
        wsdl.reading = reading
        
        // call WSDL
        wsdl.requestWSDL(wsdlURL, operation: operation)
        let canceled: Bool = self.locked {
            reading.wsdl = wsdl
            return reading.isCanceled
        }
        if canceled {
            wsdl.cancel()
        }
    }
    
    /// Takes the parameters prepared so far out of the engine. Called with `requestLock`.
    private func takeParameters() -> SOAPConnection.PendingParameters
    {
        let ret: SOAPConnection.PendingParameters = (self.params, self.requestMimes, self.invalidXML, self.paramsCiphers)
        self.params = Constants.Strings.Empty
        self.requestMimes.removeAll()
        return ret
    }
    
    // MARK: - Sync requests
    
    /**
        Web service sync request. It blocks the calling thread until the reply: do not call it on the main thread.

        Example :

            let reply: [String: Any]? = try soap.syncRequestURL("https://example.com/service.asmx",
                                                                 soapAction: "http://example.com/SayHello")

        - Parameters:
            - asmxURL: String or URL of asmx/svc service.
            - soapAction: Complete SOAPAction name.
        - Returns: The result, as the requested type (the types of `didComplete`).
        - Note: It can be called from a callback: when it runs on `requestQueue` or `parsingQueue`, this call uses neither,
          and its hooks, progress closures and delegate calls come on other queues. Waiting for a queue that is held in
          another way, such as inside a `sync` of another queue, ends with a timeout.
        - Throws: The failure of the call, also an HTTP status of 400 or more, a cancellation (`NSURLErrorCancelled`), a
          timeout (`NSURLErrorTimedOut`) or a result that cannot be decoded.
     */
    public func syncRequestURL<T>(_ asmxURL: Any, soapAction: String) throws -> T?
    {
        var result: T?
        var error: Error?
        
        // the async flow is made synchronous: the closures of this call only store the outcome and signal the semaphore
        let sema = DispatchSemaphore(value: 0)
        // of this call only: the closures of the engine stay as the application set them
        var settings = self.currentSettings()
        settings.completeHandler = self.completion { (value: T?, statusCode) in
            result = value
            
            // error on call
            if statusCode >= 400 {
                error = NSError(domain: Constants.Strings.SOAPDomain,
                                code: statusCode,
                                userInfo: [NSLocalizedDescriptionKey: "Invalid response http status code!"])
            }
            
            sema.signal()
        }
        settings.didFailed = { (statusCode, _error) in
            error = _error
            sema.signal()
        }
        
        // called from a callback: the queue that it holds is needed by the reply too. The session makes its own, and
        // the reply is read there
        if Self.isRunning(on: settings.requestQueue) || Self.isRunning(on: settings.parsingQueue) {
            settings.requestQueue = nil
            settings.parsingQueue = nil
        }
        
        let reading = self.newCall(settings)
        // a call cancelled before it is sent has no callbacks to wait for
        reading.whenCanceled { sema.signal() }
        self.send(to: asmxURL, soapAction: soapAction, reading: reading)
        
        // the handler is not needed any more, however the call ends
        defer { reading.forgetCancelHandler() }
        try self.waitForReply(sema, reading: reading)
        
        // checked before reading what the callbacks write, which may still come for a cancelled call
        if reading.isCanceled {
            throw NSError(domain: Constants.Strings.SOAPDomain, code: NSURLErrorCancelled,
                          userInfo: [NSLocalizedDescriptionKey: "The request was cancelled!"])
        }
        
        if let failure = error {
            throw failure
        }
        
        return result
    }
    
    /// Whether the caller runs on `queue`: waiting there for what needs it would never end.
    private static func isRunning(on queue: DispatchQueue?) -> Bool
    {
        guard let queue = queue else {
            return false
        }
        // a key of this check only: what the application stores on its queue is not touched
        let key = DispatchSpecificKey<Bool>()
        queue.setSpecific(key: key, value: true)
        defer { queue.setSpecific(key: key, value: nil) }
        return DispatchQueue.getSpecific(key: key) == true
    }
    
    /// Blocks until the reply is delivered. A request that sends and receives nothing for longer than `requestTimeout`
    /// is cancelled: its callbacks may never come, as when the caller blocks the queue they need.
    private func waitForReply(_ sema: DispatchSemaphore, reading: ReadingState) throws
    {
        // time for the session to report its own timeout, and to parse the reply
        let grace: TimeInterval = 5
        var transferred: Int64 = 0
        while sema.wait(timeout: .now() + reading.settings.requestTimeout + grace) == .timedOut {
            let current = reading.sendedProgress.completedUnitCount + reading.receivedProgress.completedUnitCount
            // a long transfer that is still moving, or a long reply that is being read, goes on
            if current == transferred, !reading.isBeingRead {
                self.cancel(call: reading)
                throw NSError(domain: Constants.Strings.SOAPDomain, code: NSURLErrorTimedOut,
                              userInfo: [NSLocalizedDescriptionKey: "The request did not complete in time!"])
            }
            transferred = current
        }
    }
    
    // MARK: - Async requests

    /**
        Web service **async/await** request.

        The closures of progress, size and **MIME** parts, the delegate and the notifications are used as for
        `requestURL`. `didComplete` and `didFailed` of the engine are not called: the call returns or throws.
        The parameters are taken on the actor of the caller, before the first suspension. The request is prepared
        there too, except for a **WSDL** address, whose request is written after the description is read.

        - Parameters:
            - asmxURL: String or URL of asmx/svc service.
            - soapAction: Complete SOAPAction name.
        - Returns: The reply of this call.
        - Throws: `RequestError`, or `CancellationError` when the `Task` is cancelled, also if `cancel()` was
          called too.
     */
    nonisolated(nonsending) public func asyncRequestURL(_ asmxURL: Any, soapAction: String? = nil) async throws -> SOAPEngine.RequestResult
    {
        let outcome = SOAPContinuation()
        let settings = self.settings { outcome.resume(with: $0) }
        let reading = self.newCall(settings)
        // a task cancelled already sends nothing, and its parameters do not reach the next call
        if Task.isCancelled {
            self.clearValues()
            throw CancellationError()
        }

        do {
            return try await withTaskCancellationHandler {
                try await withCheckedThrowingContinuation { continuation in
                    outcome.wait(continuation)
                    // a cancelled call has no callbacks to wait for
                    reading.whenCanceled { outcome.resume(with: .failure(CancellationError())) }
                    self.sendCancellable(to: asmxURL, soapAction: soapAction, reading: reading)
                }
            } onCancel: {
                // this call only: others of the same engine go on
                self.cancel(call: reading)
            }
        } catch is CancellationError {
            reading.forgetCancelHandler()
            // thrown only by the handler above, which `cancel()` reaches too
            try Task.checkCancellation()
            throw self.canceledError()
        }
    }

    /**
        Web service **async/await** request that also gives the progress.

        The request starts when this method is called, as for `requestURL`, unless the `Task` is cancelled already:
        then nothing is sent and the stream is empty. The last event is `didComplete`.
        A cancelled `Task` ends the loop without an error (use `Task.checkCancellation()` after it, to know),
        and `cancel()` ends it with `RequestError`. The call is cancelled when the stream is released before its end.
        A slow reader loses old progress events, never the reply.

        - Parameters:
            - asmxURL: String or URL of asmx/svc service.
            - soapAction: Complete SOAPAction name.
        - Returns: The events of this call.
     */
    public func streamRequestURL(_ asmxURL: Any, soapAction: String? = nil) -> AsyncThrowingStream<SOAPEngine.RequestEvent, Error>
    {
        let (ret, continuation) = AsyncThrowingStream.makeStream(of: SOAPEngine.RequestEvent.self, throwing: Error.self,
                                                                 bufferingPolicy: .bufferingNewest(16))
        // a task cancelled already sends nothing, as for `asyncRequestURL`
        if Task.isCancelled {
            self.clearValues()
            continuation.finish()
            return ret
        }

        // the end of the call closes the stream: with the reply as last event, or with the error
        var settings = self.settings { result in
            switch result {
                case .success(let value):
                    continuation.yield(.didComplete(value))
                    continuation.finish()
                case .failure(let error):
                    continuation.finish(throwing: error)
            }
        }

        // after the closures of the application, which go on being called
        let sent = settings.didSendDataSize
        settings.didSendDataSize = { current, total in
            sent?(current, total)
            continuation.yield(.didSendDataSize(current: current, total: total))
        }
        let received = settings.didReceiveDataSize
        settings.didReceiveDataSize = { current, total in
            received?(current, total)
            continuation.yield(.didReceiveDataSize(current: current, total: total))
        }

        let reading = self.newCall(settings)
        continuation.onTermination = { [weak self, weak reading] termination in
            // not after the end of the call: the delegates of its reply may still be running
            guard case .cancelled = termination, let call = reading else { return }
            // the reader gave up: its stream ends by itself, without the error of `cancel()`
            call.forgetCancelHandler()
            self?.cancel(call: call)
        }
        let canceled = self.canceledError()
        reading.whenCanceled { continuation.finish(throwing: canceled) }
        self.sendCancellable(to: asmxURL, soapAction: soapAction, reading: reading)

        return ret
    }

    /// Sends a call that may be cancelled at any moment. Cancelled before it took the parameters, it drops them, so
    /// that the next call does not send them: still on the thread of the caller.
    private func sendCancellable(to address: Any, soapAction: String?, reading: ReadingState)
    {
        self.send(to: address, soapAction: soapAction, reading: reading)
        if reading.isCanceled, !reading.hasTakenParameters {
            self.clearValues()
        }
    }

    /// The settings of an async call, whose reply and failure go to `handler` instead of the closures of the engine.
    private func settings(delivering handler: @escaping (Result<SOAPEngine.RequestResult, Error>) -> Void) -> CallSettings
    {
        var ret = self.currentSettings()
        ret.completeHandler = { data, statusCode, reply, call in
            handler(.success(SOAPEngine.RequestResult(statusCode: statusCode,
                                                      response: call.response,
                                                      dictionary: reply,
                                                      data: data,
                                                      mimeParts: call.mimeParts)))
        }
        ret.didFailed = { statusCode, error in
            let underlying = error ?? NSError(domain: Constants.Strings.SOAPDomain, code: statusCode, userInfo: nil)
            handler(.failure(SOAPEngine.RequestError(statusCode: statusCode, underlying: underlying)))
        }
        return ret
    }

    /// The error of a call stopped by `cancel()`.
    private func canceledError() -> SOAPEngine.RequestError
    {
        let error = NSError(domain: Constants.Strings.SOAPDomain, code: NSURLErrorCancelled,
                            userInfo: [NSLocalizedDescriptionKey: "The request was cancelled!"])
        return SOAPEngine.RequestError(statusCode: NSURLErrorCancelled, underlying: error)
    }

    // MARK - Functions - Closures
    
    /**
        Sets the block called before calling the service to customize request.

        Example :

            soap.didBeforeSendingURLRequest { request in
                var ret = request
                ret?.setValue("abc", forHTTPHeaderField: "X-Trace")
                return ret
            }

        The block returns the request to send; `nil` keeps it unchanged.

        - Parameter handler: block of code to call.
        - Returns: Current instance of object.
     */
    @discardableResult
    @objc public func didBeforeSendingURLRequest(_ handler: @escaping SOAPEngine.didBeforeSendingURLRequest) -> Self
    {
        self.didBeforeSendingURLRequest = handler
        return self
    }

    /// The block of the 1.x methods takes the place of the one of 2.0, and the other way round.
    internal func replaceSendBlock(with piece: @escaping SOAPEngine.didSendDataSize)
    {
        self.didSendDataSize = nil
        self.didSendPiece = piece
    }
    
    /**
        Sets the block called during sending data, with the bytes sent so far and the bytes to send.

        Example :

            soap.didSendDataSize { current, total in
                print(current, total) // bytes sent so far, bytes to send
            }

        - Parameter handler: block of code to call.
        - Returns: Current instance of object.
     */
    @discardableResult
    @objc public func didSendDataSize(_ handler: @escaping SOAPEngine.didSendDataSize) -> Self
    {
        self.didSendDataSize = handler
        self.didSendPiece = nil
        return self
    }

    /**
        Sets the block called when recevie a response from server.

        Example :

            soap.didResponseCode { response, statusCode in
                return statusCode < 500
            }

        Return `false` to stop the transfer. With this block set, the `didReceiveResponse` delegate method is not called.

        - Parameter handler: block of code to call.
        - Returns: Current instance of object.
     */
    @discardableResult
    @objc public func didResponseCode(_ handler: @escaping SOAPEngine.didReceiveResponse) -> Self
    {
        self.didReceiveResponse = handler
        return self
    }

    /**
        Sets the block called during downloading data.

        Example :

            soap.didReceiveDataSize { current, total in
                print(current, total) // total is zero or less when unknown
            }

        - Parameter handler: block of code to call.
        - Returns: Current instance of object.
     */
    @discardableResult
    @objc public func didReceiveDataSize(_ handler: @escaping SOAPEngine.didReceiveDataSize) -> Self
    {
        self.didReceiveDataSize = handler
        return self
    }

    /**
        Sets the block called before parsing received data.

        Example :

            soap.didBeforeParsingResponseData { data in
                return data
            }

        - Note: **The data is not verified**, also for a signed request: the signature is checked afterwards, on what
          the block returns. Do not take decisions on its content.

        - Parameter handler: block of code to call.
        - Returns: Current instance of object.
     */
    @discardableResult
    @objc public func didBeforeParsingResponseData(_ handler: @escaping SOAPEngine.didBeforeParsingResponseData) -> Self
    {
        self.didBeforeParsingResponseData = handler
        return self
    }

    /**
        Sets the block called after all the data has been received.

        It's necessary to specify the type of data to be returned, example:

            soap.didComplete({(
                result: Data?,
                statusCode) in
                //
                // your code here
                //
            })

        Currently supports data types:

        * Data
        * String
        * Dictionary
        * Codable object

        The **Data** type can be decoded with *JSONDecoder*.

        The **String** format  returns a *JSON* string format.

        The **Dictionary** format returns a dictionary [String: Any] type.

        The **Codable object** it can be a custom structure/class that supports the *Codable protocol*.
        When the reply cannot be decoded into it, `didFailed` is called instead.

        - Parameter handler: block of code to call.
        - Returns: Current instance of object.
     */
    @discardableResult
    public func didComplete<T>(_ handler: @escaping SOAPEngine.didComplete<T>) -> Self
    {
        self.completeHandler = self.completion(handler)
        return self
    }
    
    /// What delivers a reply to `handler`, as the type that it takes.
    private func completion<T>(_ handler: @escaping SOAPEngine.didComplete<T>) -> (Data?, Int, SOAPEngine.Dictionary?, ReadingState) -> Void
    {
        return { [weak self] (data, statusCode, reply, call) in
            var result: T?
            
            do {
                switch T.self {
                    case is Data.Type:
                        // to json data
                        result = data as? T
                    case is String.Type:
                        // to json string
                        result = data?.string(encoding: call.settings.encoding) as? T
                    case is SOAPEngine.Dictionary.Type:
                        // to dictionary
                        result = reply as? T
                    default:
                        // to decodable object
                        result = try data?.toObject()
                }

                handler(result, statusCode)
            } catch let error {
                // the call itself succeeded: its result stays readable
                self?.errorWithCode(code: (error as NSError).code, error: error, keepingResult: true, of: call)
            }
        }
    }

    /**
        Sets the block called when an error occurs.

        Example :

            soap.didFailed { statusCode, error in
                print(statusCode, error?.localizedDescription ?? "")
            }

        - Parameter handler: block of code to call.
        - Returns: Current instance of object.
     */
    @discardableResult
    @objc public func didFailed(_ handler: @escaping SOAPEngine.didFailed) -> Self
    {
        self.didFailed = handler
        return self
    }
    
    /**
        Sets the block called during sending data.

        Example :

            soap.didSendedProgress { progress in
                print(progress.fractionCompleted) // 0.5
            }

        - Parameter handler: block of code to call.
        - Returns: Current instance of object.
     */
    @discardableResult
    @objc public func didSendedProgress(_ handler: @escaping SOAPEngine.didSendedProgress) -> Self
    {
        self.didSendedProgress = handler
        return self
    }

    /**
        Sets the block called during downloading data.

        Example :

            soap.didReceivedProgress { progress in
                print(progress.fractionCompleted) // 0.5
            }

        - Parameter handler: block of code to call.
        - Returns: Current instance of object.
     */
    @discardableResult
    @objc public func didReceivedProgress(_ handler: @escaping SOAPEngine.didReceivedProgress) -> Self
    {
        self.didReceivedProgress = handler
        return self
    }
    
    /**
        Sets the block called after the MIME parts of the MTOM message are separated.

        Example :

            soap.didMimeParts { parts in
                parts.forEach { print($0.id, $0.type, $0.data.count) }
            }

        - Parameter handler: block of code to call.
        - Returns: Current instance of object.
     */
    @discardableResult
    @objc public func didMimeParts(_ handler: @escaping SOAPEngine.didMimeParts) -> Self
    {
        self.didMimeParts = handler
        return self
    }

    /**
        Cancels every call in flight: no event of a call whose reply is not being delivered yet arrives. A sync call
        throws, an async one throws `RequestError` (`NSURLErrorCancelled`) and a stream ends with that error. Events that are already being delivered, on another thread, go on.

        Example :

            soap.cancel()
     */
    @objc public func cancel()
    {
        let all: [ReadingState] = self.locked { self.calls.allObjects }
        all.forEach { self.cancel(call: $0) }
    }
    
    /// A cancelled call sends and reports nothing more.
    private func cancel(call: ReadingState)
    {
        // marked under the lock: a connection kept from now on sees it, one kept before is read here
        let (handler, conn, wsdl) = self.locked { (call.markCanceled(), call.connection, call.wsdl) }
        handler?()
        conn?.cancel()
        wsdl?.cancel()
    }
    
    // MARK: - SOAPConnectionDelegate
    
    /// Upload progress: reported by notification, closures, delegate and 1.x delegate, in this order.
    internal func soapConnection(_ soapConnection: SOAPConnection, didSendBodyData bytesSent: Int64, _ totalBytesSent: Int64, _ totalBytesExpectedToSend: Int64)
    {
        // nothing of a cancelled call reaches the application, here and in the methods below
        if soapConnection.reading.isCanceled {
            return
        }
        
        let settings = soapConnection.reading.settings
        let progress = soapConnection.reading.sendedProgress
        progress.totalUnitCount = totalBytesExpectedToSend
        progress.completedUnitCount = totalBytesSent
        
        NotificationCenter.default.post(name: SOAPEngine.Nofitication.didSendDataSize,
                                        object: self,
                                        userInfo: [
                                            SOAPEngine.Nofitication.Key.size: bytesSent,
                                            SOAPEngine.Nofitication.Key.totalSize: totalBytesExpectedToSend
                                            ])
        
        settings.didSendDataSize?(totalBytesSent, totalBytesExpectedToSend)
        settings.didSendPiece?(bytesSent, totalBytesExpectedToSend)
        settings.didSendedProgress?(progress)

        settings.delegate?.soapEngine?(self, didSendDataSize: totalBytesSent, totalBytesExpectedToSend)
        settings.delegate?.soapEngine?(self, didSendedProgress: progress)
        (settings.delegate as? SOAPEngineDelegate)?.soapEngine?(self, didSendDataSize: UInt(clamping: bytesSent), total: UInt(clamping: totalBytesExpectedToSend))
    }

    /// The reply started. Returns `false` to stop the transfer.
    internal func soapConnection(_ soapConnection: SOAPConnection, didReceiveResponse response: URLResponse?) -> Bool?
    {
        if soapConnection.reading.isCanceled {
            return false
        }
        
        let settings = soapConnection.reading.settings
        soapConnection.reading.response = response
        let statusCode = (response as? HTTPURLResponse)?.statusCode ?? NSURLErrorUnknown
        
        NotificationCenter.default.post(name: SOAPEngine.Nofitication.didReceiveResponseCode,
                                        object: self,
                                        userInfo: [
                                            SOAPEngine.Nofitication.Key.statusCode: statusCode,
                                            SOAPEngine.Nofitication.Key.response: response as Any
                                            ])
        
        if statusCode == 400 && settings.enableMTOM {
            debugPrint("\(Constants.Strings.SOAPDomain): type of SOAP version requested from the service is different than that set.")
            debugPrint("Try to change the SOAP version to \(settings.version == .version_1_1 ? "1.2" : "1.1").")
        }
        else if let len = response?.expectedContentLength, len <= 0 {
            debugPrint("\(Constants.Strings.SOAPDomain): missing Content-Length in the header of the HTTP response or its value is equal zero!")
            debugPrint("Warning! NSProgress not work without Content-Length.")
        }

        return settings.didReceiveResponse?(response, statusCode) ?? settings.delegate?.soapEngine?(self, didReceiveResponse: response, statusCode) ?? (settings.delegate as? SOAPEngineDelegate)?.soapEngine?(self, didReceiveResponseCode: statusCode) ?? true
    }
    
    /// Download progress of the call.
    internal func soapConnection(_ soapConnection: SOAPConnection, didReceiveData bytesReceived: Int64, _ totalBytesExpected: Int64,
                                 _ chunk: Data)
    {
        if soapConnection.reading.isCanceled {
            return
        }
        
        let settings = soapConnection.reading.settings
        let progress = soapConnection.reading.receivedProgress
        progress.totalUnitCount = totalBytesExpected
        progress.completedUnitCount = bytesReceived

        // as in 1.x: the part just received, and zero when the total is not known
        NotificationCenter.default.post(name: SOAPEngine.Nofitication.didReceiveDataSize,
                                        object: self,
                                        userInfo: [
                                            SOAPEngine.Nofitication.Key.size: chunk.count,
                                            SOAPEngine.Nofitication.Key.data: chunk,
                                            SOAPEngine.Nofitication.Key.totalSize: max(totalBytesExpected, 0)
                                            ])

        settings.didReceiveDataSize?(bytesReceived, totalBytesExpected)
        settings.didReceivedProgress?(progress)
        
        settings.delegate?.soapEngine?(self, didReceiveDataSize: bytesReceived, totalBytesExpected)
        settings.delegate?.soapEngine?(self, didReceivedProgress: progress)
        (settings.delegate as? SOAPEngineDelegate)?.soapEngine?(self, didReceiveDataSize: UInt(clamping: bytesReceived), total: totalBytesExpected)
    }

    /// The transfer ended: runs the before-parsing hooks, then reads the reply on the parsing queue.
    internal func soapConnection(_ soapConnection: SOAPConnection, didCompleted statusCode: Int, _ data: Data?)
    {
        // needed only to send the request again: released with the reply, whatever happens to it
        let parameters = soapConnection.parameters
        soapConnection.parameters = nil
        if soapConnection.reading.isCanceled {
            return
        }
        
        let settings = soapConnection.reading.settings
        // the closure and then the delegate may replace the data that will be parsed
        var customData = data

        NotificationCenter.default.post(name: SOAPEngine.Nofitication.didBeforeParsingResponseData,
                                        object: self,
                                        userInfo: [
                                            SOAPEngine.Nofitication.Key.statusCode: statusCode,
                                            SOAPEngine.Nofitication.Key.data: data as Any
                                            ])
        
        // closure
        if let hook = settings.didBeforeParsingResponseData {
            customData = hook(data)
        }

        // delegate
        if let delegate = settings.delegate, let result = delegate.soapEngine?(self, didBeforeParsingResponseData: customData) {
            if result.count > 0 {
                customData = result
            } else {
                // if returns empty data then aborts
                customData = nil
            }
        }
        
        // `replyKeys` is set only for a signed request, whose reply must be verified
        let replyKeys = soapConnection.replyKeys
        let maximumAttributes = soapConnection.maximumAttributes
        if replyKeys != nil || statusCode >= 400, customData?.isEmpty != false {
            // no data after an HTTP error, or nothing to verify: not a success
            self.errorWithCode(code: statusCode < 400 ? NSURLErrorZeroByteResource : statusCode,
                               error: replyKeys != nil ? "The reply cannot be verified: there is no data!"
                                                       : HTTPURLResponse.localizedString(forStatusCode: statusCode),
                               of: soapConnection.reading)
            return
        }
        
        guard let _data = customData, !_data.isEmpty else {
            // if there is no data received then stops parsing: the reply of a one-way operation, or a hook that
            // read it by itself. Nothing of an earlier call stays readable.
            soapConnection.read(on: settings.parsingQueue) {
                // cancelled by a hook, or while it waited for the queue
                if soapConnection.reading.isCanceled {
                    return
                }
                soapConnection.reading.mimeParts = []
                soapConnection.reading.firstValue = nil
                self.didFinishLoading(statusCode: statusCode, response: nil, result: nil, of: soapConnection.reading)
            }
            return
        }
        
        // parsing SOAP message
        soapConnection.read(on: settings.parsingQueue) {
            if soapConnection.reading.isCanceled {
                return
            }
            self.parseSOAP(statusCode: statusCode, data: _data, replyKeys: replyKeys, parameters: parameters, maximumAttributes: maximumAttributes,
                           reading: soapConnection.reading)
        }
    }
    
    /// The transfer failed: reports the error of the call.
    internal func soapConnection(_ soapConnection: SOAPConnection, didFailed statusCode: Int, _ error: Error?)
    {
        soapConnection.parameters = nil
        if soapConnection.reading.isCanceled {
            return
        }
        self.errorWithCode(code: statusCode, error: error, of: soapConnection.reading)
    }
    
    // MARK: - WSDLProtocol
    
    /// Part of the WSDL arrived.
    internal func wsdl(_ wsdl: SOAPWSDL, didReceive bytesReceived: Int64)
    {
        if wsdl.reading.isCanceled {
            return
        }
        // a slow description is not a silent one
        wsdl.reading.receivedProgress.completedUnitCount = bytesReceived
    }
    
    /// The WSDL was read: the request of the operation is sent as the same call.
    internal func wsdl(_ wsdl: SOAPWSDL, didCompleted apiVersion: String?, _ location: String, _ soapAction: String)
    {
        wsdl.reading.apiVersion = apiVersion
        self.requestLock.lock()
        self.apiVersion = apiVersion
        self.requestLock.unlock()
        self.send(to: location, soapAction: soapAction, reading: wsdl.reading)
    }
    
    /// The WSDL could not be read: the call fails.
    internal func wsdl(_ wsdl: SOAPWSDL, didFailed code: Int, _ error: Any?)
    {
        if wsdl.reading.isCanceled {
            return
        }
        self.errorWithCode(code: code, error: error, of: wsdl.reading)
    }

    /// Whether the authorization of a call is sent in the SOAP header only.
    private static func writesSOAPHeader(_ settings: CallSettings) -> Bool
    {
        switch settings.authorization.type {
            case .basicAuth, .wssSecurity, .wssSecurityText, .paypal:
                return true
            case .custom:
                if let text = settings.header as? String { return !text.isEmpty }
                return settings.header != nil
            case .none, .basic, .digest, .digest_RCF2617, .token:
                return false
        }
    }

    // MARK: - Create request
    
    /// The request to send and, for a signed one, the keys that verify its reply: returned together, so that
    /// a request prepared meanwhile on another thread cannot replace them.
    private func createRequest(to address: Any?, soapAction requestedAction: String?,
                               replaying: SOAPConnection.Parameters?, reading: ReadingState) -> (URLRequest, XMLSignature.ReplyKeys?, SOAPConnection.Parameters)?
    {
        // a refusal is reported, and a WSDL asked for, only after the lock is released (this `defer` runs last):
        // both call the application, which may use the engine from another thread and wait for it
        var failure: (code: Int, error: Any)?
        var description: (url: String, operation: String)?
        defer {
            if let refused = failure {
                self.errorWithCode(code: refused.code, error: refused.error, of: reading)
            }
            if let wsdl = description {
                self.startWSDL(wsdl.url, operation: wsdl.operation, reading: reading)
            }
        }
        
        let settings = reading.settings
        
        // released before the hooks, which are code of the application
        self.requestLock.lock()
        var locked = true
        // what is being prepared for the next request is set aside while another one is sent again
        var pending: SOAPConnection.PendingParameters?
        func unlockRequest() {
            if let held = pending {
                // `params` first: emptying it clears the two states that follow
                self.params = held.params
                self.requestMimes = held.mimes
                self.invalidXML = held.invalidXML
                self.paramsCiphers = held.paramsCiphers
            } else if self.params.count == 0 {
                // the attachments are dropped with their parameters
                self.requestMimes.removeAll()
            }
            locked = false
            self.requestLock.unlock()
        }
        defer {
            if locked {
                unlockRequest()
            }
        }
        
        if let sent = replaying {
            pending = (self.params, self.requestMimes, self.invalidXML, self.paramsCiphers)
            self.params = sent.params
            self.requestMimes = sent.mimes
            // it was sent once already
            self.invalidXML = nil
            self.paramsCiphers = []
        }
        else if let held = reading.parameters {
            // taken when the call read its WSDL; what is being prepared meanwhile is set aside
            reading.parameters = nil
            pending = self.takeParameters()
            // `params` first: emptying it clears the two states that follow
            self.params = held.params
            self.requestMimes = held.mimes
            self.invalidXML = held.invalidXML
            self.paramsCiphers = held.paramsCiphers
        }
        var address = address
        var methodName: String?
        self.locked { self.latestRequest.soapAction = requestedAction }
        
        // freed while the request is written: kept for a retry
        let unsent = (params: self.params, mimes: self.requestMimes)
        
        self.locked { self.latestRequest.url = nil }
        // read now: the parameters, and with them this name, are freed while the body is written
        let invalidParamXML = self.invalidXML
        // header and attributes are serialized below
        _ = takeInvalidXML()
        
        // a request sent again starts its transfer over
        for progress in [reading.sendedProgress, reading.receivedProgress] {
            progress.totalUnitCount = 0
            progress.completedUnitCount = 0
        }

        var header: String?
        var bodyData = Data()
        var contentType = Constants.Strings.Empty
        let actionAttr = settings.actionAttributes?.stringAttributes

        // from here the request is built in this order: SOAP action check, address, SOAP namespace and method name, envelope
        // attributes, checks that refuse the call, SOAP header of the authorization, body (REST or SOAP), HTTP headers, hooks of the application
        guard let action = requestedAction else {
            // invalid soap action
            failure = (NSURLErrorResourceUnavailable, "Invalid soap action!")
            return nil
        }

        // chosen for each request: a retry asks for the other form, and no slash is added with `#`
        let namespaceSlash = replaying.map { !$0.namespaceSlash } ?? (settings.actionNamespaceSlash && !action.contains("#"))
        var written: SOAPConnection.Parameters = (unsent.params, unsent.mimes, address, requestedAction,
                                                  namespaceSlash, replaying != nil, "", "")

        // a text address ending with `?wsdl` is either the service itself, or a description to read first
        var url: URL? = address as? URL
        if var s_url = address as? String {
            if s_url.hasSuffix(Constants.Strings.wsdl) {
                // remove ?wsdl why not a valid action
                if action.hasPrefix("http://") || action.hasPrefix("https://") {
                    s_url = s_url.replacingOccurrences(of: Constants.Strings.wsdl, with: Constants.Strings.Empty)
                    address = s_url
                }
                else {
                    // if instead it is a correct call to the wsdl, then turn the call to the correct method
                    description = (s_url, action)
                    reading.parameters = self.takeParameters()
                    reading.markParametersTaken()
                    return nil
                }
            }
            
            url = URL(string: s_url)
        }
        
        if url == nil {
            // invalid url
            failure = (NSURLErrorUnsupportedURL, "Invalid type of url!")
            return nil
        }
        
        // as in 1.x, an action with anything but letters, digits and `_` is quoted
        let quotesAction = settings.actionQuotes || action.range(of: "[^A-Za-z0-9_]", options: .regularExpression) != nil

        // SOAP namespace
        // `http://example.com/SayHello`: the namespace is the path of the action, the method its last component
        var xmlns = action.httpPath
        methodName = NSString(string: action).lastPathComponent
        
        // SOAPAction with #
        if action.contains("#") {
            let actions = action.components(separatedBy: "#")
            xmlns = empty(actions.first)
            methodName = actions.last
        }
        self.locked { self.latestRequest.methodName = methodName }
        
        // extra attributes on envelope
        var envelope: String?
        if let dict = settings.envelope as? SOAPEngine.Attributes {
            envelope = dict.stringAttributes
        } else if let text = settings.envelope as? String {
            envelope = text
        }

        // dates inside a custom header dictionary use the same format
        DateFormatter.prepare(format: settings.dateFormat)

        // SOAP Auth
        // authorizations written in the SOAP header; those of the HTTP header are added after the request is created
        let auth = settings.authorization
        
        // never send in clear what was asked to be encrypted, or unsigned what was asked to be signed
        // one certificate shared with the server signs, encrypts and verifies
        let single = settings.certificates.first(where: { $0.type == .signAndEncryption })
        let signer = single ?? settings.certificates.first(where: { $0.type == .sign })
        let recipient = single ?? settings.certificates.first(where: { $0.type == .encryption })
        // certificate of the server that must have signed the reply
        let verifier = single ?? settings.certificates.first(where: { $0.type == .verification }) ?? recipient
        var replyKeys: XMLSignature.ReplyKeys?
        let confirms = settings.requiresSignatureConfirmation
        var refusal: String?
        if settings.legacyEncryption == true, empty(settings.encryptionPassword).count == 0 {
            refusal = "AES256 encryption requires an encryptionPassword: the request was not sent!"
        } else if settings.cipher != nil, self.paramsCiphers.contains(Data()) {
            refusal = "Set the encryptionPassword before the parameters: the request was not sent!"
        } else if self.paramsCiphers.contains(where: { !$0.isEmpty && $0 != settings.cipher?.fingerprint }) {
            refusal = "The encryption changed after the parameters were added: the request was not sent!"
        } else if settings.version == .rest, Self.writesSOAPHeader(settings) {
            // REST has no SOAP header: the request would leave without its credentials
            refusal = "This authorization is written in the SOAP header, which REST does not have: the request was not sent!"
        } else if single != nil, settings.certificates.contains(where: { [.sign, .encryption, .verification].contains($0.type) }) {
            refusal = "A certificate of type .signAndEncryption cannot be combined with .sign, .encryption or .verification!"
        } else if recipient != nil, signer == nil {
            refusal = "XML encryption requires also a certificate of type .sign: the request was not sent!"
        } else if verifier != nil, signer == nil {
            refusal = "A .verification certificate requires also a certificate of type .sign: the request was not sent!"
        } else if signer != nil, verifier == nil {
            refusal = "The reply could not be verified: add the server certificate with type .verification (or .encryption)!"
        } else if confirms, signer == nil {
            refusal = "requiresSignatureConfirmation requires a certificate of type .sign or .signAndEncryption: the request was not sent!"
        }
        if let message = refusal {
            self.params.removeAll()
            failure = (NSURLErrorClientCertificateRejected, message)
            return nil
        }
        // the parts leave only in an MTOM message: without it the request would refer to nothing
        if !self.requestMimes.isEmpty, !settings.enableMTOM || settings.version == .rest {
            self.params.removeAll()
            failure = (NSURLErrorCannotDecodeRawData,
                       "A MIME attachment requires enableMTOM with a SOAP version: the request was not sent!")
            return nil
        }
        if signer != nil, settings.version == .rest || settings.enableMTOM || auth.type == .wssSecurity || auth.type == .wssSecurityText {
            self.params.removeAll()
            failure = (NSURLErrorClientCertificateRejected, "The XML signature is not supported with REST, MTOM or WS-Security user name authentication!")
            return nil
        }
        if auth.type == .wssSecurity || auth.type == .wssSecurityText {
            // new values for each request, unless the application set them
            let values = auth.requestValues()
            let nonce64 = values.nonce.toBase64
            if auth.type == .wssSecurityText {
                // wss text header
                header = Constants.Authentication.WSS.format("Text", headerText(values.cnonce), headerText(auth.username), headerText(auth.password), nonce64, headerText(values.created))
            }
            else {
                // wss digest header
                let s_digest = "\(values.nonce)\(values.created)" + empty(auth.password)
                let digest64 = s_digest.sha1.base64
                header = Constants.Authentication.WSS.format("Digest", headerText(values.cnonce), headerText(auth.username), digest64, nonce64, headerText(values.created))
            }
        }
        else if auth.type == .basicAuth {
            header = Constants.Authentication.BasicAuth.format(settings.soapNamespace, headerText(auth.username), headerText(auth.password))
        }
        else if auth.type == .custom {
            if let dict = settings.header as? SOAPEngine.Dictionary {
                var parts: [MIME] = []
                header = withArrayItemNames(defaultTag: settings.defaultTagName, legacy: settings.usesLegacyArrayItemNames) {
                    dict.toXML(cipher: settings.cipher, mimes: &parts)
                }
                if !parts.isEmpty {
                    self.params.removeAll()
                    failure = (NSURLErrorCannotDecodeRawData,
                               "A MIME value in the SOAP header is not supported: the request was not sent!")
                    return nil
                }
            } else if let newHeader = settings.header as? String {
                header = newHeader
            }
        }
        else if auth.type == .paypal {
            header = Constants.Authentication.PayPal.format(headerText(auth.username), headerText(auth.password), headerText(auth.signature), headerText(auth.email))
            envelope = Constants.Namespaces.PayPal
            
            // paypal version from wsdl
            if let version = reading.apiVersion ?? self.apiVersion, version.count > 0,
               let xml = itemXML(version as NSString,
                                 key: "paypal1:Version",
                                 subKeyName: nil,
                                 attributes: nil,
                                 xsiType: settings.xsdDataTypes,
                                 replaceNillable: false,
                                 escapingHTML: settings.escapingHTML,
                                 cipher: settings.cipher,
                                 mimes: &self.requestMimes) {
                self.params.append(xml)
            }
            
            // parameters
            self.params = Constants.XML.paypalRequest.format(methodName, self.params)
            methodName = "paypal:\(empty(methodName))Req"
            self.locked { self.latestRequest.methodName = methodName }
        }
        
        // both come from the SOAP action and the settings, and are written as names
        if settings.version != .rest {
            checkXMLName(methodName)
            checkXMLName(settings.soapNamespace)
            // a prefix: a colon would make two of it
            if settings.soapNamespace.contains(":") {
                recordInvalidXML("\"\(settings.soapNamespace)\" is not a valid namespace prefix: the request was not sent!")
            }
        }
        
        // for WCF, whose actions end with the contract and the operation
        if settings.version == .version_wcf_1_1 {
            xmlns = xmlns.httpPath
        }
        
        // with no namespace, or one that ends with a slash, the other form would be the same request
        if settings.version != .rest, xmlns.isEmpty || xmlns.hasSuffix("/") {
            written.isRetry = true
        }
        
        if xmlns.count > 0 {
            xmlns = " xmlns=\"\(headerText(xmlns))"
            if namespaceSlash, !xmlns.hasSuffix("/") {
                xmlns += "/"
            }
            
            xmlns += "\""
        }
        
        // action tag on header
        // the one chosen by the application, or that of this request: never kept for the next
        let sentAction = empty(settings.soapActionRequest).count > 0 ? empty(settings.soapActionRequest) : action
        // both go into HTTP and MIME headers, where a line break would add headers of its own, a quote would end
        // the parameter `action="…"` of a content type and a backslash would escape the closing quote
        // by Unicode scalars and for each one: a combining mark would join a quote to its neighbour in one Character
        if [action, sentAction].contains(where: { $0.hasControlCharacter || $0.unicodeScalars.contains { $0 == "\"" || $0 == "\\" } }) {
            recordInvalidXML("A control character, a quote or a backslash in the SOAP action: the request was not sent!")
        }
        
        // REST chooses its method, SOAP is always posted
        let method: SOAPEngine.HTTPMethod = settings.version == .rest ? settings.restMethod : .post

        // REST
        if settings.version == .rest {
            // for a GET request
            if method == .get {
                // with params
                if self.params.count > 0 {
                    do {
                        let query = try self.queryString(of: self.params, encoding: settings.encoding)
                        self.params.removeAll() // free memory
                        
                        if query.count > 0, let base = url {
                            // combine url + params, before the fragment of the address
                            var parts = URLComponents(url: base, resolvingAgainstBaseURL: true)
                            // the strict encoding of `query` is what this setter requires
                            let existing = parts?.percentEncodedQuery
                            parts?.percentEncodedQuery = [existing, query]
                                .compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: "&")
                            guard let full = parts?.url else {
                                // invalid url
                                failure = (NSURLErrorUnsupportedURL, "Invalid type of url!")
                                return nil
                            }
                            url = full
                        }
                    } catch let error {
                        self.params.removeAll()
                        failure = ((error as NSError).code, error)
                        return nil
                    }
                }
            } else {
                // post, put etc.
                contentType = Constants.Envelope.SOAP1_1.contentType.format(settings.encoding.stringValue)
                // append xml request string to data
                do {
                    try bodyData.append(string: self.params, encoding: settings.encoding)
                } catch {
                    self.params.removeAll()
                    failure = ((error as NSError).code, error)
                    return nil
                }
                self.params.removeAll() // free memory
            }
            

        } else {
            // SOAP
            let boundary = String.uuid

            // soap version with standard header <?xml...
            var xml_header = Constants.XML.version.format(settings.encoding.stringValue)
            // MTOM: headers of the first part, in UTF-8 whatever the encoding of the XML
            var rootHeaders: String = Constants.Strings.Empty

            var xml_req: String = Constants.Strings.Empty
            switch settings.version {
                // SOAP 1.1, WCF 1.1 and MTOM
                case .version_1_1, .version_wcf_1_1:
                    xml_req = Constants.Envelope.SOAP1_1.XML
                    contentType = Constants.Envelope.SOAP1_1.contentType.format(settings.encoding.stringValue)
                    if settings.enableMTOM {
                        // sets headers for MTOM data
                        contentType = Constants.MTOM.SOAP1_1.headerContentType.format(boundary)
                        rootHeaders = Constants.MTOM.SOAP1_1.mimeContentType.format(boundary, settings.encoding.stringValue)
                        xml_header = Constants.Strings.Empty
                        envelope = empty(envelope) + Constants.Namespaces.MTOM
                    }
                // SOAP 1.2 or MTOM
                case .version_1_2:
                    xml_req = Constants.Envelope.SOAP1_2.XML
                    contentType = Constants.Envelope.SOAP1_2.contentType.format(settings.encoding.stringValue, sentAction)
                    if settings.enableMTOM {
                        // sets headers for MTOM data
                        contentType = Constants.MTOM.SOAP1_2.headerContentType.format(sentAction, boundary)
                        header = empty(header) + Constants.MTOM.wsaHeader.format(headerText(sentAction), headerText(url?.absoluteString))
                        rootHeaders = Constants.MTOM.SOAP1_2.mimeContentType.format(boundary, settings.encoding.stringValue, sentAction)
                        xml_header = Constants.Strings.Empty
                        envelope = empty(envelope) + Constants.Namespaces.MTOM
                    }
                default:
                    break
            }
            
            // if required encryption or sign XML message
            var bodyAttributes = settings.bodyAttributes.stringAttributes
            if signer != nil {
                bodyAttributes += Constants.Namespaces.xmlSig
            }
            
            // place of the signature in the header
            let signatureMarker = "<!--\(String.uuid)-->"
            if signer != nil {
                header = empty(header) + signatureMarker
            }
            
            // SOAP message
            var xmlRequest = xml_req.format(xml_header,
                                            settings.soapNamespace,
                                            envelope,
                                            header,
                                            bodyAttributes,
                                            methodName,
                                            xmlns,
                                            actionAttr,
                                            self.params)
            // to compare the reply with what is sent
            written.method = empty(methodName)
            written.message = xmlRequest
            
            if let certificate = signer, let server = verifier {
                do {
                    replyKeys = try XMLSignature.replyKeys(signer: certificate, server: server, encrypted: recipient != nil)
                    let signed = try XMLSignature.sign(xmlRequest, replacing: signatureMarker, certificate: certificate,
                                                       encryption: recipient,
                                                       bodyStart: "<\(settings.soapNamespace):Body\(bodyAttributes)>",
                                                       soapNamespace: settings.soapNamespace)
                    xmlRequest = signed.message
                    if confirms {
                        replyKeys?.confirmation = signed.signature
                    }
                    if xmlRequest.data(using: settings.encoding) == nil {
                        throw NSError(domain: Constants.Strings.SOAPDomain, code: NSURLErrorCannotDecodeRawData,
                                      userInfo: [NSLocalizedDescriptionKey: "The signed request cannot be written with this encoding!"])
                    }
                } catch {
                    self.params.removeAll()
                    failure = ((error as NSError).code, error)
                    return nil
                }
            }
            
            // append xml request string to data
            do {
                bodyData.append(Data(rootHeaders.utf8))
                try bodyData.append(string: xmlRequest, encoding: settings.encoding)
            } catch {
                self.params.removeAll()
                    failure = ((error as NSError).code, error)
                    return nil
            }
            self.params.removeAll() // free memory
            
            if settings.enableMTOM {
                // append MTOM MIME binary data
                guard let parts = self.requestMimes.mime(boundary: boundary) else {
                    failure = (NSURLErrorCannotDecodeRawData,
                               "A control character in the id, type, encoding or disposition of a MIME part: the request was not sent!")
                    return nil
                }
                bodyData.append(parts)
            }
        }
        
        // save current url
        self.locked { self.latestRequest.url = url }
        
        // request
        let accept = Constants.Envelope.SOAP1_1.contentType.format(settings.encoding.stringValue)
        var request = URLRequest(url: url!, cachePolicy: settings.cachePolicy, timeoutInterval: settings.requestTimeout)
        request.setValue(Constants.Headers.gzip, forHTTPHeaderField: Constants.Encoding.acceptEncoding)
        request.setValue(settings.userAgent, forHTTPHeaderField: Constants.Headers.userAgent)
        request.setValue("1.0", forHTTPHeaderField: "MIME-Version")
        request.setValue(accept, forHTTPHeaderField: Constants.Headers.accept)
        request.httpMethod = method.raw()
        
        if method != .get {
            request.setValue(contentType, forHTTPHeaderField: Constants.Headers.contentType)
            request.setValue("\(bodyData.count)", forHTTPHeaderField: Constants.Headers.contentLength)
            request.httpBody = bodyData
        }
        
        if settings.version != .rest, settings.version != .version_1_2 {
            // soap action on header of request
            if quotesAction {
                // require quotes
                request.setValue("\"" + sentAction + "\"", forHTTPHeaderField: Constants.Strings.SOAPAction)
            } else {
                // no quotes
                request.setValue(sentAction, forHTTPHeaderField: Constants.Strings.SOAPAction)
            }
        }
        
        // the Digest header that is written, to write it again after the hooks
        var digest: (header: String, values: SOAPDigestValues)?
        
        // authorization on header of request
        if auth.type == .basic {
            // basic authorization
            let auth64 = Constants.Authentication.DoubleDots.params2.format(auth.username, auth.password).toBase64
            let value = "\(Constants.Strings.basic) \(auth64)"
            request.addValue(value, forHTTPHeaderField: Constants.Strings.authorization)
        }
        else if auth.type == .digest || auth.type == .digest_RCF2617 {
            // digest authorization
            let values = auth.digestValues()
            if let value = Self.digestHeader(auth, for: request, values: values) {
                request.addValue(value, forHTTPHeaderField: Constants.Strings.authorization)
                digest = (value, values)
            }
        }
        else if auth.type == .token {
            // token authorization
            let value = Constants.Authentication.Bearer.format(auth.token)
            request.addValue(value, forHTTPHeaderField: Constants.Strings.authorization)
        }
        
        // the attachments leave with this request
        self.requestMimes.removeAll()
        unlockRequest()
        
        if let reason = invalidParamXML ?? takeInvalidXML() {
            failure = (NSURLErrorCannotDecodeRawData, reason)
            return nil
        }
        
        // as in 1.x, the observers get a mutable request, and what they change is sent
        if let mutable = (request as NSURLRequest).mutableCopy() as? NSMutableURLRequest {
            NotificationCenter.default.post(name: SOAPEngine.Nofitication.didBeforeSendingURLRequest,
                                            object: self,
                                            userInfo: [SOAPEngine.Nofitication.Key.request: mutable])
            request = mutable as URLRequest
        }
        
        // closure
        if let userRequest = settings.didBeforeSendingURLRequest?(request) {
            // replaces the request with the custom user request
            request = userRequest
        }
        
        // delegate
        if let userRequest = self.delegateRequest(for: request, delegate: settings.delegate) {
            // replaces the request with the custom user request
            request = userRequest
        }
        
        // the hooks may have changed what the Digest header was computed from. A header of theirs stays as it is
        if let digest = digest, request.value(forHTTPHeaderField: Constants.Strings.authorization) == digest.header {
            // `auth-int` covers the body, and a stream cannot be read before it is sent: no header is better than a
            // wrong one, and the challenge of the server is answered with user name and password
            let unreadable = auth.type == .digest_RCF2617 && auth.usedQOP == "auth-int" && request.httpBodyStream != nil
            request.setValue(unreadable ? nil : Self.digestHeader(auth, for: request, values: digest.values),
                             forHTTPHeaderField: Constants.Strings.authorization)
        }
        return (request, replyKeys, written)
    }
    
    /// The `Authorization` header of the Digest type of `auth`.
    private static func digestHeader(_ auth: SOAPEngine.AuthorizationType, for request: URLRequest, values: SOAPDigestValues) -> String?
    {
        return auth.type == .digest ? auth.digestHeader(for: request, values: values)
                                    : auth.digestRFC2617Header(for: request, values: values)
    }

    /// `name=value&name=value` of the elements inside the root element of the parameters (first level only).
    private func queryString(of parameters: String, encoding: String.Encoding) throws -> String
    {
        func refusal(_ code: Int, _ message: String) -> NSError {
            return NSError(domain: Constants.Strings.SOAPDomain, code: code, userInfo: [NSLocalizedDescriptionKey: message])
        }
        guard parameters.data(using: encoding) != nil else {
            throw refusal(NSURLErrorCannotDecodeRawData, "The request cannot be written with this encoding!")
        }
        let doc = try XMLDocument(string: parameters)
        guard let children = doc.root?.children, children.count > 0 else {
            throw refusal(NSURLErrorZeroByteResource, "Attention, no parameters inside a root element!")
        }
        // only the characters that never have a meaning in a query
        let allowed = CharacterSet(charactersIn: "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-._~")
        func encoded(_ text: String) -> String { return empty(text.addingPercentEncoding(withAllowedCharacters: allowed)) }
        return children.map { "\(encoded(empty($0.tag)))=\(encoded($0.stringValue))" }.joined(separator: "&")
    }
    
    /// Text written in the header or in an attribute of the request: escaped, and without forbidden characters.
    private func headerText(_ value: String?) -> String
    {
        let text = empty(value)
        checkXMLText(text)
        return text.escapingXML(quotes: true)
    }
    
    // MARK: - SOAP message parser
    
    /// The default namespace written on the opening tag of an operation or of its reply, in lower case.
    /// The pattern stays inside one tag: it runs on the text of a reply.
    private func namespace(of method: String, in xml: String) -> String?
    {
        let pattern = "<\(NSRegularExpression.escapedPattern(for: method))(?:Response)?(?=[\\s/>])[^<>]*?\\sxmlns=\"([^\"<>]*)\""
        guard let expression = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive),
              let match = expression.firstMatch(in: xml, options: [], range: NSRange(xml.startIndex..., in: xml)),
              let range = Range(match.range(at: 1), in: xml) else { return nil }
        return xml[range].lowercased()
    }

    /// Reads a reply: MTOM parts, verification of a signed one, faults, result selected by `xPath`.
    private func parseSOAP(statusCode: Int, data: Data, replyKeys: XMLSignature.ReplyKeys?, parameters: SOAPConnection.Parameters?,
                           maximumAttributes: Int,
                           reading: ReadingState)
    {
        let settings = reading.settings
        // a request sent again gets a reply of its own
        reading.mimeParts = []
        reading.firstValue = nil
        
        // the reply to a signed request is read before anyone has verified it, and keeps the checks even when they are
        // off: anyone could have written it, and a document type could declare what the parser expands
        let limit = replyKeys != nil && maximumAttributes <= 0 ? Int.max : maximumAttributes

        do {
            // a signed request is never sent as MTOM: MIME parts, which no signature covers, are not read from its reply,
            // even if `enableMTOM` was switched on while it was in flight
            var _data = replyKeys == nil ? self.parseMTOM(data: data, of: reading) : data
            // for the 1.x delegate: a local, so that a reply parsed meanwhile cannot take its place
            var response = data

            // an HTTP error of a signed request whose reply cannot be verified: anyone could have written it
            var unverified = false

            // reply to a signed request: only a verified Body is read
            if let keys = replyKeys {
                do {
                    _data = try XMLSignature.verifiedReply(_data, keys: keys, maximumAttributes: limit)
                    response = _data
                } catch {
                    // an HTTP error goes on: it gives no data, and servers do not sign their security faults
                    if statusCode < 400 {
                        self.errorWithCode(code: (error as NSError).code, error: error, of: reading)
                        return
                    }
                    unverified = true
                }
            }

            // in MTOM mode the attributes are needed too: for this reply, without changing the setting
            let retrievesAttributes = settings.retrievesAttributes || (replyKeys == nil && settings.enableMTOM)

            // XML
            let doc = try XMLDocument.read(_data, maximumAttributes: limit)
            // `xPath` of the whole message first: a fault must be seen whatever the application selects
            var nodes = doc.xpath(Constants.Strings.xPath) // takes the header and response of the body

            // look for any error returned in the soap message
            if let body = nodes.first(where: { $0.tag!.contains(string: "body") }),
                let fault = body.firstChild(tag: "fault") {
                // SOAP 1.1 and SOAP 1.2 name the code and the text of a fault differently
                let faultCode = fault.firstChild(tag: "faultcode") ?? fault.firstChild(tag: "code")?.firstChild(tag: "value")
                let faultText = fault.firstChild(tag: "faultstring") ?? fault.firstChild(tag: "reason")?.firstChild(tag: "text")
                let code = faultCode?.numberValue?.intValue ?? NSURLErrorUnknown
                // never optional: an error with a missing description stops the application when it is read
                // anyone may have written the reply: a text is cut to the length of a message, by Unicode scalars
                // (a character may hold thousands of combining marks)
                let maximumText = 1000
                func cut(_ text: String?) -> String { return empty(String(String.UnicodeScalarView((text ?? "").unicodeScalars.prefix(maximumText)))) }
                let text = cut(faultText?.stringValue)
                let message = text.isEmpty ? "SOAP fault without a message!" : text
                if unverified {
                    var info: [String: Any] = [NSLocalizedDescriptionKey:
                        "The server answered with an error that cannot be verified (HTTP \(statusCode))."]
                    info[SOAPEngine.unverifiedFaultStringKey] = message
                    self.errorWithCode(code: statusCode, error: NSError(domain: SOAPEngine.Constants.Strings.SOAPDomain,
                                                                        code: statusCode, userInfo: info), of: reading)
                    return
                }
                var info: [String: Any] = [NSLocalizedDescriptionKey: message]
                let codeText = cut(faultCode?.stringValue)
                if !codeText.isEmpty { info[SOAPEngine.faultCodeKey] = codeText }
                var subcodes: [String] = []
                var subcode = fault.firstChild(tag: "code")?.firstChild(tag: "subcode")
                // anyone may have written the reply: not more of them than a service uses
                var depth = 0
                while let current = subcode, depth < 16 {
                    depth += 1
                    let value = cut(current.firstChild(tag: "value")?.stringValue)
                    if !value.isEmpty { subcodes.append(value) }
                    subcode = current.firstChild(tag: "subcode")
                }
                if !subcodes.isEmpty { info[SOAPEngine.faultSubcodesKey] = subcodes }
                let error = NSError(domain: SOAPEngine.Constants.Strings.SOAPDomain, code: code, userInfo: info)
                self.errorWithCode(code: statusCode, error: error, of: reading)
                return
            }
            
            if statusCode >= 400 {
                // an HTTP error whose body is not a SOAP fault
                self.errorWithCode(code: statusCode, error: HTTPURLResponse.localizedString(forStatusCode: statusCode), of: reading)
                return
            }
            
            // the parser recovers from anything: a success must be a SOAP envelope, or at least XML for REST
            guard let root = doc.root, settings.version == .rest || root.tag?.lowercased() == "envelope" else {
                let type = (reading.response as? HTTPURLResponse)?.allHeaderFields.key(Constants.Headers.contentType)?.value as? String
                let unread = !settings.enableMTOM && replyKeys == nil && type?.lowercased().hasPrefix("multipart/related") == true
                self.errorWithCode(code: NSURLErrorCannotParseResponse,
                                   error: unread ? "The reply is a MIME message: set enableMTOM to read it!"
                                                 : "The reply is not a SOAP message!",
                                   of: reading)
                return
            }
            
            // local, so that replies parsed together never write the same dictionary
            var result: SOAPEngine.Dictionary? = [:]
            if settings.xPath != Constants.Strings.xPath {
                // get message from server with custom xpath
                nodes = doc.xpath(settings.xPath)
            }
            
            if nodes.isEmpty, settings.xPath != Constants.Strings.xPath {
                // the result may be a text that holds a JSON or another XML, as in 1.x
                if let inner = try parseInnerValue(of: doc, retrievesAttributes: retrievesAttributes, cipher: settings.cipher, maximumAttributes: maximumAttributes) {
                    self.didFinishLoading(statusCode: statusCode, response: response, result: inner, of: reading)
                    return
                }

                // a single-value result has nothing at the custom level: give the whole body
                nodes = doc.xpath(Constants.Strings.xPath)
            }
            
            // built once: a reply may hold many `Include` and many parts
            var attachments: [String: MIME] = [:]
            if replyKeys == nil, settings.enableMTOM {
                for part in reading.mimeParts {
                    let id = part.id.bareContentID
                    // of two parts with one id, the first
                    if attachments[id] == nil {
                        attachments[id] = part
                    }
                }
            }
            
            if nodes.count > 0 {
                // if there are nodes converts them into a dictionary
                // the first value of the body; that of the header only without one
                var bodyValue: Any?
                var headerValue: Any?
                for elem in nodes {
                    elem.toDictionary(retrievesAttributes: retrievesAttributes,
                                      cipher: settings.cipher,
                                      parent: &result,
                                      didReadValue: { value, element in
                                          // decided for each value: one node may hold both the header and the body
                                          if bodyValue != nil { return }
                                          if element.isInSOAPHeader {
                                              headerValue = headerValue ?? value
                                          } else {
                                              bodyValue = value
                                          }
                                      }) { id in
                        // MTOM
                        if replyKeys == nil, settings.enableMTOM {
                            // whenever finds an Include tag recovers data from the previously retrieved MIME parts
                            // a `cid:` address is percent encoded (RFC 2392), the Content-ID of the part is not
                            // the address as it is comes first
                            for name in [id, id.removingPercentEncoding ?? id] {
                                if let part = attachments[name] {
                                    return part.dictionary
                                }
                            }
                        }
                        
                        return nil
                    }
                }
                
                reading.firstValue = bodyValue ?? headerValue
                self.didFinishLoading(statusCode: statusCode, response: response, result: result, of: reading)
                return
            }
            
            // if there are no values ​​yet
            if result?.count == 0, let xml = doc.root?.rawXML {
                // check if the response is an xmlns action without slash
                // never for a signed request: sending it again is up to the application
                if replyKeys == nil, let sent = parameters, !sent.isRetry, !sent.method.isEmpty,
                    let requested = namespace(of: sent.method, in: sent.message),
                    let replied = namespace(of: sent.method, in: xml),
                    // compare the request with the response if they are different, once for each call
                    requested != replied
                {
                    // log message
                    let act = sent.namespaceSlash ? "false" : "true"
                    let msg = "\(Constants.Strings.SOAPDomain): no valid response, try again with actionNamespaceSlash set to \(act) or/and change xPath property value to avoid the double recovery call and optimize response times."
                    debugPrint(msg)
                    
                    // try with the double recovery call
                    self.send(to: sent.url, soapAction: sent.soapAction, replaying: sent, reading: reading)
                    
                    return
                }
            }

            self.didFinishLoading(statusCode: statusCode, response: response, result: result, of: reading)

        } catch let error {
            if statusCode >= 400 {
                self.errorWithCode(code: statusCode, error: HTTPURLResponse.localizedString(forStatusCode: statusCode), of: reading)
            } else {
                self.errorWithCode(code: NSURLErrorCannotParseResponse, error: error, of: reading)
            }
            return
        }
    }
    
    // MARK: - Inner value parser

    /**
        Fills the response with the content of a result that is a JSON text (object or array) or an XML document.
        Returns `nil` when the result is anything else.
     */
    private func parseInnerValue(of doc: XMLDocument, retrievesAttributes: Bool, cipher: AESCipher?, maximumAttributes: Int) throws -> SOAPEngine.Dictionary?
    {
        var parsed: SOAPEngine.Dictionary? = [:]
        guard let result = doc.xpath("/*/*[local-name()='Body']/*/*").first,
              result.children.isEmpty else {
            return nil
        }

        // only the first element of the result, when it has no child elements, gets here
        let value = result.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)

        if value.hasPrefix("<?xml") {
            // text of the reply, checked as the reply itself: the very bytes that the parser reads. In another encoding
            // those bytes end at the first zero: such a value was never parsed, and stays a text
            let encoding = value.utfType
            guard [.utf8, .isoLatin1, .ascii].contains(encoding), let characters = value.cString(using: encoding) else { return nil }
            try XMLLimits.check(characters.withUnsafeBytes { Data($0) }, maximumAttributes: maximumAttributes)
            guard let xml = try? XMLDocument(cChars: characters) else {
                return nil
            }
            for elem in xml.xpath(Constants.Strings.dot) {
                elem.toDictionary(retrievesAttributes: retrievesAttributes,
                                  cipher: cipher,
                                  parent: &parsed)
            }
        }
        else if value.hasPrefix("{") || value.hasPrefix("[") {
            // a text that only looks like JSON (for example a GUID in braces) is not an error
            let json = try? JSONSerialization.jsonObject(with: Data(value.utf8), options: .mutableContainers)
            if let dict = json as? SOAPEngine.Dictionary {
                parsed = dict
            }
            else if let array = json as? SOAPEngine.Array {
                parsed = ["array": array]
            }
            else {
                return nil
            }
        }
        else {
            return nil
        }

        return parsed
    }

    // MARK: - MTOM parser
    
    /// With `enableMTOM`, splits a multipart reply and returns its XML part; otherwise returns `data`.
    private func parseMTOM(data: Data, of call: ReadingState) -> Data
    {
        let settings = call.settings
        guard settings.enableMTOM else {
            return data
        }

        var xml = data
        let response = call.response as? HTTPURLResponse

        if let contentType = response?.allHeaderFields.key(Constants.Headers.contentType)?.value as? String {
            // search boundary id on content-type headers
            let values = contentType.components(separatedBy: ";").map { $0.trimmingCharacters(in: CharacterSet.whitespaces) }
            if let boundary = values.contentTypeValue(key: "boundary"),
                let startId = values.contentTypeValue(key: "start")
            {
                // parse MIME content
                // each section between two boundaries is a part; the XML is the one named by `start`
                let sections = data.split(separator: "--\(boundary)", encoding: .utf8)
                call.mimeParts = sections.mime()
                // search and retrieve the XML response
                if let index = call.mimeParts.firstIndex(where: { $0.id == startId }) {
                    xml = call.mimeParts[index].data // get xml data
                }
            }
        }
        
        NotificationCenter.default.post(name: SOAPEngine.Nofitication.didMimeParts,
                                        object: self,
                                        userInfo: [SOAPEngine.Nofitication.Key.mime: call.mimeParts])
        
        settings.didMimeParts?(call.mimeParts)
        settings.delegate?.soapEngine?(self, didMimeParts: call.mimeParts)

        return xml
    }
    
    // MARK: - Delegates

    /**
        Asks the delegate to customize the request.
        The selector `soapEngine:didBeforeSendingURLRequest:` is the same of the 1.x delegate, that received an
        `NSMutableURLRequest`: the message is sent with a mutable copy so that 1.x Objective-C code can modify it.
     */
    private func delegateRequest(for request: URLRequest, delegate receiver: SOAPEngineProtocol?) -> URLRequest?
    {
        guard let delegate = receiver as? NSObject else {
            // a Swift delegate that does not inherit from NSObject
            return receiver?.soapEngine?(self, didBeforeSendingURLRequest: request)
        }
        
        let selector = NSSelectorFromString("soapEngine:didBeforeSendingURLRequest:")
        guard delegate.responds(to: selector),
              let mutable = (request as NSURLRequest).mutableCopy() as? NSMutableURLRequest,
              let result = delegate.perform(selector, with: self, with: mutable)?.takeUnretainedValue() as? NSURLRequest else {
            return nil
        }
        
        return result as URLRequest
    }

    // MARK: - Finish loading
    
    /// What the engine shows of a call changes once, when it ends, unless it was cancelled.
    private func publish(_ call: ReadingState, statusCode: Int, result: SOAPEngine.Dictionary?) -> Bool
    {
        // checked and written under one lock, so that `cancel` cannot come in between
        return self.locked {
            if call.isCanceled {
                return false
            }
            self.latestReply = (statusCode, call.response, result, call.mimeParts, result == nil ? nil : call.firstValue)
            self.latestCall = call
            return true
        }
    }
    
    /// `response` is the reply after the before-parsing hooks, verified for a signed request: the 1.x delegate receives it.
    private func didFinishLoading(statusCode: Int, response: Data?, result: SOAPEngine.Dictionary?, of call: ReadingState)
    {
        // cancelled while the reply was read
        guard self.publish(call, statusCode: statusCode, result: result) else {
            return
        }
        let settings = call.settings
        
        // json data
        let data = result?.data

        NotificationCenter.default.post(name: SOAPEngine.Nofitication.didFinishLoading,
                                        object: self,
                                        userInfo: [
                                            SOAPEngine.Nofitication.Key.statusCode: statusCode,
                                            SOAPEngine.Nofitication.Key.dictionary: result as Any,
                                            SOAPEngine.Nofitication.Key.data: data as Any
                                            ])
        
        settings.completeHandler?(data, statusCode, result, call)

        settings.delegate?.soapEngine?(self, didCompleted: statusCode)
        settings.delegate?.soapEngine?(self, didCompletedWithData: data, statusCode)
        settings.delegate?.soapEngine?(self, didCompletedWithDictionary: result, statusCode)
        // 1.x delegates received the response XML, not the JSON data
        (settings.delegate as? SOAPEngineDelegate)?.soapEngine?(self, didFinishLoadingWith: result, data: response)
    }
    
    // MARK: - Errors
    
    /// Reports a failure by notification, closure and delegates. `error` is an `Error` or a message.
    /// `keepingResult` for a failure after the reply was published: its result stays readable.
    private func errorWithCode(code: Int, error: Any?, keepingResult: Bool = false, of call: ReadingState)
    {
        if keepingResult {
            if call.isCanceled {
                return
            }
            // another call may be the published one by now: its values stay together
            self.locked {
                if self.latestCall === call {
                    self.latestReply.statusCode = code
                }
            }
        }
        // a failed call leaves nothing of an earlier one to read
        else if !self.publish(call, statusCode: code, result: nil) {
            return
        }
        let settings = call.settings
        
        // a text message becomes an `NSError`; without an error there is nothing to report
        var _err: Error? = error as? Error
        if let message = error as? String {
            _err = NSError(domain: Constants.Strings.SOAPDomain, code: code, userInfo: [NSLocalizedDescriptionKey: message])
        }
        
        if _err != nil {
            NotificationCenter.default.post(name: SOAPEngine.Nofitication.didFailWithError,
                                            object: self,
                                            userInfo: [
                                                SOAPEngine.Nofitication.Key.statusCode: code,
                                                SOAPEngine.Nofitication.Key.error : _err!
                                                ])
            settings.didFailed?(code, _err)
            settings.delegate?.soapEngine?(self, didFailed: code, _err)
            (settings.delegate as? SOAPEngineDelegate)?.soapEngine?(self, didFailWithError: _err)
        }
    }
}







