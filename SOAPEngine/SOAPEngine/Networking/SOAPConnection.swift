//
//  SOAPConnection.swift
//  SOAPEngine
//
//  Created by Priore on 03/04/2020.
//  Copyright © 2012-2026 Priore.
//  Licensed under the Apache License 2.0. See LICENSE.md.
//

import Foundation

/// The settings and closures of the engine as they were when a call started. The library queues read only these:
/// the application may change those of the engine, or start another call, while this one runs.
/// Certificates and authorization are copies; other objects, as those inside `header` or `envelope`, are not.
internal struct CallSettings
{
    /// `version` of the engine.
    var version: SOAPEngine.Version = .version_1_1
    /// `xPath` of the engine.
    var xPath: String = SOAPEngine.Constants.Strings.resultXPath
    /// `enableMTOM` of the engine.
    var enableMTOM: Bool = false
    /// `retrievesAttributes` of the engine.
    var retrievesAttributes: Bool = false
    /// `encoding` of the engine.
    var encoding: String.Encoding = .utf8
    /// AES256 cipher of the call, `nil` when values are sent in clear.
    var cipher: AESCipher?
    /// Last value set through the 1.x `encryptionType`.
    var legacyEncryption: Bool?
    /// `encryptionPassword` of the engine.
    var encryptionPassword: String?
    /// `maximumAttributes` of the engine.
    var maximumAttributes: Int = 1000
    /// `maximumReplySize` of the engine.
    var maximumReplySize: Int = 0
    /// `requiresSignatureConfirmation` of the engine.
    var requiresSignatureConfirmation: Bool = false
    /// `certificates` of the engine.
    var certificates: [SOAPEngine.Certificate] = []
    /// `selfSigned` of the engine.
    var selfSigned: Bool = false
    /// `authorization` of the engine.
    var authorization: SOAPEngine.AuthorizationType = SOAPEngine.AuthorizationType()
    /// `actionAttributes` of the engine.
    var actionAttributes: SOAPEngine.Attributes?
    /// `actionNamespaceSlash` of the engine.
    var actionNamespaceSlash: Bool = false
    /// `actionQuotes` of the engine.
    var actionQuotes: Bool = false
    /// `soapActionRequest` of the engine.
    var soapActionRequest: String?
    /// `soapNamespace` of the engine.
    var soapNamespace: String = "soap"
    /// `envelope` of the engine.
    var envelope: Any?
    /// `header` of the engine.
    var header: Any?
    /// `bodyAttributes` of the engine.
    var bodyAttributes: SOAPEngine.Attributes = [:]
    /// `restMethod` of the engine.
    var restMethod: SOAPEngine.HTTPMethod = .post
    /// `dateFormat` of the engine.
    var dateFormat: String = "yyyy-MM-dd"
    /// `defaultTagName` of the engine.
    var defaultTagName: String = SOAPEngine.Constants.Strings.defaultTagName
    /// `usesLegacyArrayItemNames` of the engine.
    var usesLegacyArrayItemNames: Bool = false
    /// `xsdDataTypes` of the engine.
    var xsdDataTypes: Bool = false
    /// `escapingHTML` of the engine.
    var escapingHTML: Bool = false
    /// `userAgent` of the engine.
    var userAgent: String = SOAPEngine.Constants.Strings.SOAPDomain
    /// `cachePolicy` of the engine.
    var cachePolicy: URLRequest.CachePolicy = .reloadIgnoringLocalCacheData
    /// `requestTimeout` of the engine.
    var requestTimeout: TimeInterval = 60
    /// `requestQueue` of the engine.
    var requestQueue: DispatchQueue?
    /// `parsingQueue` of the engine.
    var parsingQueue: DispatchQueue?
    /// `delegate` of the engine, weak.
    weak var delegate: SOAPEngineProtocol?
    // closures
    /// Closure registered with `didBeforeSendingURLRequest`.
    var didBeforeSendingURLRequest: SOAPEngine.didBeforeSendingURLRequest?
    /// Closure registered with `didSendDataSize`.
    var didSendDataSize: SOAPEngine.didSendDataSize?
    /// The send closure of the 1.x methods.
    var didSendPiece: SOAPEngine.didSendDataSize?
    /// Closure registered by `didResponseCode`.
    var didReceiveResponse: SOAPEngine.didReceiveResponse?
    /// Closure registered with `didReceiveDataSize`.
    var didReceiveDataSize: SOAPEngine.didReceiveDataSize?
    /// Closure registered with `didBeforeParsingResponseData`.
    var didBeforeParsingResponseData: SOAPEngine.didBeforeParsingResponseData?
    /// Closure registered with `didFailed`.
    var didFailed: SOAPEngine.didFailed?
    /// Closure registered with `didSendedProgress`.
    var didSendedProgress: SOAPEngine.didSendedProgress?
    /// Closure registered with `didReceivedProgress`.
    var didReceivedProgress: SOAPEngine.didReceivedProgress?
    /// Closure registered with `didMimeParts`.
    var didMimeParts: SOAPEngine.didMimeParts?
    /// Delivers the reply to the closure of `didComplete`, or to the async and sync APIs.
    var completeHandler: ((Data?, Int, SOAPEngine.Dictionary?, ReadingState) -> Void)?
}

/// The state of one call: whether a reply of it is being read, and whether it was cancelled. The connections that
/// a call leads to, through a WSDL or a request sent again, share it; another call, even one made from a callback
/// of this one, has its own.
internal final class ReadingState
{
    /// What the call keeps of the engine.
    let settings: CallSettings
    /// Of the reply being received. Written on the queue of the session, read on the parsing queue, which it
    /// reaches only afterwards; published by the engine when the call ends.
    var response: URLResponse?
    /// The attachments of the reply being read: parsing queue only.
    var mimeParts: [SOAPEngine.MIME] = []
    /// The first value of the reply, in document order, for the single-value getters of 1.x: parsing queue only.
    var firstValue: Any?
    /// What a WSDL, read first, told about the service.
    var apiVersion: String?
    /// The parameters of a call that reads a WSDL first: they leave the engine, which may prepare another call.
    /// Guarded by the lock of the requests of the engine.
    var parameters: SOAPConnection.PendingParameters?
    /// What `cancel` stops. Weak, because they keep this object. Guarded by the lock of the engine.
    weak var connection: SOAPConnection?
    /// The WSDL reader of the call, while it reads.
    weak var wsdl: SOAPWSDL?

    /// Creates the state of a call that has not started.
    init(settings: CallSettings = CallSettings())
    {
        self.settings = settings
    }

    /// Guards the private state below.
    private let lock = NSLock()
    /// The transfer of this call: of its own, because calls of one engine may overlap.
    /// Not children of a progress of the application.
    let sendedProgress = Progress.discreteProgress(totalUnitCount: 0)
    /// Download of this call.
    let receivedProgress = Progress.discreteProgress(totalUnitCount: 0)
    /// How many replies of this call are being read.
    private var readings: Int = 0
    /// Whether the call was cancelled.
    private var wasCanceled: Bool = false
    /// Runs once when the call is cancelled.
    private var cancelHandler: (() -> Void)?
    /// Storage of `hasTakenParameters`.
    private var tookParameters: Bool = false
    
    /// Whether the parameters of the engine became those of this call.
    var hasTakenParameters: Bool {
        self.lock.lock()
        defer { self.lock.unlock() }
        return self.tookParameters
    }
    
    /// Records that the call took the parameters of the engine.
    func markParametersTaken()
    {
        self.lock.lock()
        defer { self.lock.unlock() }
        self.tookParameters = true
    }
    
    /// Whether the call was cancelled.
    var isCanceled: Bool {
        self.lock.lock()
        defer { self.lock.unlock() }
        return self.wasCanceled
    }
    
    /// A cancelled call sends nothing more. Returns what `whenCanceled` asked to run, to be called by the caller
    /// once it holds no lock.
    func markCanceled() -> (() -> Void)?
    {
        self.lock.lock()
        defer { self.lock.unlock() }
        self.wasCanceled = true
        let handler = self.cancelHandler
        self.cancelHandler = nil
        return handler
    }
    
    /// Drops the handler of `whenCanceled` without running it.
    func forgetCancelHandler()
    {
        self.lock.lock()
        defer { self.lock.unlock() }
        self.cancelHandler = nil
    }
    
    /// Calls `handler` when the call is cancelled, at once when it already was.
    func whenCanceled(_ handler: @escaping () -> Void)
    {
        self.lock.lock()
        let canceled = self.wasCanceled
        self.cancelHandler = canceled ? nil : handler
        self.lock.unlock()
        if canceled { handler() }
    }
    
    /// Whether a reply is being read: the sync API does not time out meanwhile.
    var isBeingRead: Bool {
        lock.lock()
        defer { lock.unlock() }
        return readings > 0
    }
    
    /// Runs `work`, counted as a reading in progress.
    func during(_ work: () -> Void)
    {
        add(1)
        defer { add(-1) }
        work()
    }
    
    /// Changes the count of the readings.
    private func add(_ value: Int)
    {
        lock.lock()
        defer { lock.unlock() }
        readings += value
    }
}

/// One HTTP transfer: authentication, certificates, redirects, size limit and cancellation.
/// It owns its `URLSession`.
internal class SOAPConnection: NSObject, URLSessionTaskDelegate, URLSessionDataDelegate
{
    
    /// Accepts any certificate of the server, or with a `pin` drops only the trust of the system.
    var selfSigned: Bool = false
    /// User of the password challenges.
    var username: String?
    /// Password of the password challenges and, without one of its own, of the client certificate.
    var password: String?
    /// The identity of the client (type `.default`) and the certificate the server must have (type `.pinning`).
    var identity: SOAPEngine.Certificate?
    /// The certificate that the server must present.
    var pin: SOAPEngine.Certificate?
    /// Set when the request of this connection is signed: its reply must be signed by the server.
    var replyKeys: XMLSignature.ReplyKeys?
    /// `method` and `message` are the operation and the XML that were sent, empty without an envelope.
    typealias Parameters = (params: String, mimes: [MIME], url: Any?, soapAction: String?, namespaceSlash: Bool, isRetry: Bool,
                            method: String, message: String)
    /// The parameters of a request that is not written yet.
    typealias PendingParameters = (params: String, mimes: [MIME], invalidXML: String?, paramsCiphers: Set<Data>)
    /// What the request was written from, to send it again.
    var parameters: Parameters?
    
    /// Used by the delegate queue only, once the task runs.
    var webData: Data?
    /// The most bytes a reply may have, decompressed: 0 without a limit.
    var maximumReplySize: Int = 0
    /// For what reads the reply of this connection.
    var maximumAttributes: Int = 1000

    /// The state of the call that this connection belongs to.
    var reading = ReadingState()
    /// Guards the state below, read and written by different threads.
    private let stateLock = NSLock()
    /// Storage of `canceled`.
    private var wasCanceled: Bool = false
    /// Whether `cancel` was called.
    var canceled: Bool {
        stateLock.lock()
        defer { stateLock.unlock() }
        return wasCanceled
    }
    /// HTTP status code of the reply.
    var statusCode: Int = NSURLErrorUnknown
    /// Bytes expected for the reply, negative when unknown.
    var expectedContentLength: Int64 = 0

    /// Guarded by `stateLock`: `cancel` may come from any thread. The delegate methods use the session they are given.
    private var session: URLSession?
    /// The running task.
    private var task: URLSessionDataTask?
    /// The address of the request, set before the task runs.
    private var requestURL: URL?
    
    /// Queue underlying the delegate queue of the session.
    var queue: DispatchQueue?
    
    /// Strong, so that a call keeps its engine alive; released when the session ends, or nothing would release
    /// the engine, which keeps the connection.
    var delegate: SOAPConnectionProtocol?

    /// Why a challenge was cancelled: reported when the task ends.
    private var refusal: (code: Int, message: String, response: URLResponse?)?

    /// Challenges answered with user name and password.
    private static let passwordMethods: [String] = [NSURLAuthenticationMethodNTLM, NSURLAuthenticationMethodDefault,
                                                    NSURLAuthenticationMethodHTTPBasic, NSURLAuthenticationMethodHTTPDigest]

    /// Reads the reply on `queue`, or at once when there is none.
    func read(on queue: DispatchQueue?, _ work: @escaping () -> Void)
    {
        // a reply still waiting for the queue does not count
        let state = self.reading
        let block = { state.during(work) }
        guard let queue = queue else {
            block()
            return
        }
        queue.async(execute: block)
    }
    
    /// A connection serves one request.
    @discardableResult
    func loadRequest(request: URLRequest) -> Self
    {
        self.webData = nil
        self.refusal = nil
        self.requestURL = request.url
        // `cancel` marks the call: this connection may not be reachable yet
        if self.canceled || self.reading.isCanceled {
            self.delegate = nil
            return self
        }

        let opQueue = OperationQueue()
        opQueue.qualityOfService = .default
        opQueue.maxConcurrentOperationCount = 1
        opQueue.underlyingQueue = self.queue
        opQueue.name = "com.prioregroup.session.sessionDelegateQueue"
        
        // without the shared storage of credentials: the system would send a stored one whatever this class decides
        let configuration = URLSessionConfiguration.default
        configuration.urlCredentialStorage = nil
        let session = URLSession(configuration: configuration, delegate: self, delegateQueue: opQueue)
        let task = session.dataTask(with: request)
        
        // `cancel` may have come while the session was made
        self.stateLock.lock()
        let canceled = self.wasCanceled || self.reading.isCanceled
        if !canceled {
            self.session = session
            self.task = task
        }
        self.stateLock.unlock()
        
        if canceled {
            session.invalidateAndCancel()
        } else {
            task.resume()
        }
        return self
    }
    
    /// Stops the transfer; safe from any thread.
    func cancel()
    {
        // only the references change under the lock: the system is called outside it
        self.stateLock.lock()
        self.wasCanceled = true
        let (session, task) = (self.session, self.task)
        self.session = nil
        self.task = nil
        self.stateLock.unlock()
        
        task?.cancel()
        session?.invalidateAndCancel()
    }
    
    deinit
    {
        self.cancel()
    }

    // MARK: - URLTaskSessionDelegates

    /// **Basic** and **Digest** challenges come to the task. **NTLM** ones come to the method of the session, which
    /// hands them to `answerPassword`.
    func urlSession(_ session: URLSession, task: URLSessionTask, didReceive challenge: URLAuthenticationChallenge, completionHandler: @escaping (URLSession.AuthChallengeDisposition, URLCredential?) -> Void)
    {
        guard Self.passwordMethods.contains(challenge.protectionSpace.authenticationMethod) else {
            self.urlSession(session, didReceive: challenge, completionHandler: completionHandler)
            return
        }

        self.answerPassword(challenge, for: task.originalRequest?.url, completionHandler: completionHandler)
    }

    /// Answers once with the credential, and only to the server of the request; a second failure is reported as an error.
    private func answerPassword(_ challenge: URLAuthenticationChallenge, for url: URL?, completionHandler: @escaping (URLSession.AuthChallengeDisposition, URLCredential?) -> Void)
    {
        if challenge.previousFailureCount > 0 {
            // reported when the task ends, so that the failure is reported once
            self.refusal = (135, "Could not authenticate you!", challenge.failureResponse)
            completionHandler(.cancelAuthenticationChallenge, nil)
            return
        }

        guard empty(self.username).count > 0, Self.mayReceivePassword(challenge.protectionSpace, for: url) else {
            // the reply of the server is delivered as it is
            completionHandler(.performDefaultHandling, nil)
            return
        }

        // not stored: a stored one goes to the shared storage, from which other engines would send it
        let credential = URLCredential(user: empty(self.username), password: empty(self.password), persistence: .none)
        completionHandler(.useCredential, credential)
    }

    /// The password goes only where the application sent the request: same host, port and scheme, or from `http`
    /// to `https` on the same host. **Basic** sends it as it is, so only with TLS.
    internal static func mayReceivePassword(_ space: URLProtectionSpace, for url: URL?) -> Bool
    {
        guard !space.isProxy(), let url = url, let challenged = space.protocol else { return false }

        let sendsAsIs = [NSURLAuthenticationMethodHTTPBasic, NSURLAuthenticationMethodDefault].contains(space.authenticationMethod)
        if sendsAsIs && challenged.lowercased() != "https" {
            return false
        }

        return Self.isSameServer(url, scheme: challenged, host: space.host, port: space.port)
    }

    /// Whether what was meant for `url` may go to this address: same host, port and scheme, or from `http` to
    /// `https` on the same host, whatever the port.
    internal static func isSameServer(_ url: URL, scheme: String, host: String, port: Int) -> Bool
    {
        guard let from = url.scheme?.lowercased(),
              let name = url.host, name.caseInsensitiveCompare(host) == .orderedSame
        else { return false }

        let to = scheme.lowercased()
        if from == "http" && to == "https" {
            return true
        }
        return from == to && (url.port ?? Self.defaultPort(from)) == port
    }

    /// `443` for `https`, `80` otherwise.
    private static func defaultPort(_ scheme: String) -> Int
    {
        return scheme == "https" ? 443 : 80
    }

    /// The headers, in lower case, that may follow a redirect to another server.
    private static let publicHeaders: Set<String> = ["accept", "accept-encoding", "accept-language", "user-agent", "mime-version"]

    /// `request` without the other headers: those of the application, `SOAPAction` and cookies included, were meant
    /// for the server of the request.
    private static func withPublicHeaders(_ request: URLRequest) -> URLRequest
    {
        var ret = request
        for name in (request.allHTTPHeaderFields ?? [:]).keys where !Self.publicHeaders.contains(name.lowercased()) {
            ret.setValue(nil, forHTTPHeaderField: name)
        }
        return ret
    }

    /// A body may hold credentials and data that were meant for the server of the request: a redirect that sends
    /// it again (307 and 308, or any that keeps a method with a body) is followed only to that server.
    func urlSession(_ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse,
                    newRequest request: URLRequest, completionHandler: @escaping (URLRequest?) -> Void)
    {
        // `newRequest` may not show the body that the system will send: the method says whether it keeps it
        let dropsBody = [SOAPEngine.Constants.Headers.GET, "HEAD"].contains(request.httpMethod?.uppercased() ?? "")
        var staysOnServer = false
        if let origin = task.originalRequest?.url, let target = request.url, let scheme = target.scheme, let host = target.host {
            staysOnServer = Self.isSameServer(origin, scheme: scheme, host: host,
                                              port: target.port ?? Self.defaultPort(scheme.lowercased()))
        }

        guard !staysOnServer else {
            completionHandler(request)
            return
        }

        guard !dropsBody else {
            // to another server go only the headers that say nothing of the user or of the service
            completionHandler(Self.withPublicHeaders(request))
            return
        }

        // reported when the task ends, so that the failure is reported once
        self.refusal = (response.statusCode,
                        "The server redirects the request to another server: its body was not sent there.", response)
        completionHandler(nil)
    }

    /// Upload progress.
    func urlSession(_ session: URLSession, task: URLSessionTask, didSendBodyData bytesSent: Int64, totalBytesSent: Int64, totalBytesExpectedToSend: Int64)
    {
        self.delegate?.soapConnection(self, didSendBodyData: bytesSent, totalBytesSent, totalBytesExpectedToSend)
    }

    /// SOAP servers answer faults with HTTP 500: the body is handed to the engine, which reports the fault string.
    private var mayContainFault: Bool
    {
        // NULs removed so that UTF-16 bodies are searched too; Latin-1 never fails to decode
        guard let data = self.webData, let text = String(data: data.prefix(65536).filter { $0 != 0 }, encoding: .isoLatin1) else { return false }
        return ["faultstring", ":fault", "<fault"].contains { text.range(of: $0, options: .caseInsensitive) != nil }
    }

    /// End of the transfer: reports the failure, or hands the reply to the delegate.
    func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?)
    {
        if let refused = self.refusal {
            self.errorWithCode(code: refused.code, error: refused.message)
            session.invalidateAndCancel()
        } else if (error != nil) {
            if self.statusCode == 0 {
                self.statusCode = (error! as NSError).code
            }
            
            self.errorWithCode(code: self.statusCode, error: error)
            session.invalidateAndCancel()
        } else if self.statusCode >= 400, !self.mayContainFault {
            let descr = HTTPURLResponse.localizedString(forStatusCode: self.statusCode)
            self.errorWithCode(code: self.statusCode, error: descr)
            session.invalidateAndCancel()
        } else {
            self.delegate?.soapConnection(self, didCompleted: self.statusCode, self.webData)
            session.finishTasksAndInvalidate()
        }
    }

    // MARK: - URLSessionDataDelegate

    /// The last message of a session: it comes after all the others, on the same queue.
    func urlSession(_ session: URLSession, didBecomeInvalidWithError error: Error?)
    {
        self.delegate = nil
        self.webData = nil
    }

    /// Challenges of the session: password, trust of the server and client certificate.
    func urlSession(_ session: URLSession, didReceive challenge: URLAuthenticationChallenge, completionHandler: @escaping (URLSession.AuthChallengeDisposition, URLCredential?) -> Void)
    {
        if Self.passwordMethods.contains(challenge.protectionSpace.authenticationMethod) {
            self.answerPassword(challenge, for: self.requestURL, completionHandler: completionHandler)
            return
        }

        switch challenge.protectionSpace.authenticationMethod {
            case NSURLAuthenticationMethodServerTrust:
                self.answerServerTrust(challenge, completionHandler: completionHandler)
            case NSURLAuthenticationMethodClientCertificate:
                self.answerClientCertificate(challenge, completionHandler: completionHandler)
            default:
                completionHandler(.performDefaultHandling, nil)
        }
    }

    // MARK: - Certificates

    /// With a pinned certificate the one of the server must be that one, whatever `selfSigned` says: `selfSigned`
    /// only drops the trust of the system. Without a pin, `selfSigned` accepts any server.
    private func answerServerTrust(_ challenge: URLAuthenticationChallenge, completionHandler: @escaping (URLSession.AuthChallengeDisposition, URLCredential?) -> Void)
    {
        guard let pin = self.pin else {
            if self.selfSigned, let serverTrust = challenge.protectionSpace.serverTrust {
                // self-signed
                completionHandler(.useCredential, URLCredential(trust: serverTrust))
            } else {
                completionHandler(.performDefaultHandling, nil)
            }
            return
        }

        func refuse(_ code: Int, _ message: String) {
            // reported when the task ends, so that the failure is reported once
            self.refusal = (code, message, challenge.failureResponse)
            completionHandler(.cancelAuthenticationChallenge, nil)
        }

        guard let pinned = Self.contents(of: pin) else {
            refuse(NSURLErrorServerCertificateUntrusted, "The pinned certificate was not found!")
            return
        }
        guard let serverTrust = challenge.protectionSpace.serverTrust,
              let leaf = (SecTrustCopyCertificateChain(serverTrust) as? [SecCertificate])?.first,
              SecCertificateCopyData(leaf) as Data == pinned
        else {
            refuse(NSURLErrorServerCertificateUntrusted, "The certificate of the server is not the pinned one!")
            return
        }
        guard self.selfSigned || SecTrustEvaluateWithError(serverTrust, nil) else {
            refuse(NSURLErrorServerCertificateUntrusted, "The certificate of the server is not trusted!")
            return
        }
        completionHandler(.useCredential, URLCredential(trust: serverTrust))
    }

    /// Presents the identity of the client.
    private func answerClientCertificate(_ challenge: URLAuthenticationChallenge, completionHandler: @escaping (URLSession.AuthChallengeDisposition, URLCredential?) -> Void)
    {
        guard let identity = self.identity else {
            completionHandler(.performDefaultHandling, nil)
            return
        }
        guard let credential = self.credential(of: identity) else {
            self.refusal = (Int(errSecAuthFailed), "Certificate not found or invalid password!", challenge.failureResponse)
            completionHandler(.cancelAuthenticationChallenge, nil)
            return
        }
        completionHandler(.useCredential, credential)
    }

    /// The identity of a **PKCS#12** certificate.
    private func credential(of certificate: SOAPEngine.Certificate) -> URLCredential?
    {
        guard let data = Self.contents(of: certificate) else { return nil }

        var options: [String: Any] = [kSecImportExportPassphrase as String: empty(certificate.password ?? self.password)]
        // keeps the private key and the certificates out of the keychain of the user on macOS; before macOS 15 the import still adds them
        if #available(macOS 15.0, iOS 18.0, tvOS 18.0, watchOS 11.0, *) {
            options[kSecImportToMemoryOnly as String] = true
        }
        var items: CFArray?
        guard SecPKCS12Import(data as CFData, options as CFDictionary, &items) == errSecSuccess,
              let entry = (items as? [[String: Any]])?.first,
              let value = entry[kSecImportItemIdentity as String]
        else { return nil }

        // the type is checked by its Core Foundation identifier: a conditional cast always succeeds
        let object = value as CFTypeRef
        guard CFGetTypeID(object) == SecIdentityGetTypeID() else { return nil }
        let secIdentity = unsafeBitCast(object, to: SecIdentity.self)

        var leaf: SecCertificate?
        SecIdentityCopyCertificate(secIdentity, &leaf)
        guard let certificateOfIdentity = leaf else { return nil }
        // the certificates between that of the identity and the root, which a server that knows only the root needs
        // (when `kSecImportItemCertChain` holds the root, it is sent with them)
        let chain = (entry[kSecImportItemCertChain as String] as? [AnyObject] ?? [])
            .filter { CFGetTypeID($0) == SecCertificateGetTypeID() }
            .map { unsafeBitCast($0, to: SecCertificate.self) }
            .filter { !CFEqual($0, certificateOfIdentity) }
        return URLCredential(identity: secIdentity, certificates: chain.isEmpty ? nil : chain, persistence: .forSession)
    }

    /// A file of the main bundle or a path, as for the certificates of the XML signature.
    private static func contents(of certificate: SOAPEngine.Certificate) -> Data?
    {
        let name = empty(certificate.fileName)
        guard name.count > 0 else { return nil }
        return FileManager.default.contents(atPath: Bundle.main.path(forResource: name, ofType: SOAPEngine.Constants.Strings.Empty) ?? name)
    }

    /// The reply started: the delegate may stop the transfer.
    func urlSession(_ session: URLSession, dataTask: URLSessionDataTask, didReceive response: URLResponse, completionHandler: @escaping (URLSession.ResponseDisposition) -> Void)
    {
        self.statusCode = (response as? HTTPURLResponse)?.statusCode ?? NSURLErrorUnknown
        self.expectedContentLength = response.expectedContentLength
        
        let ret = self.delegate?.soapConnection(self, didReceiveResponse: response) ?? true
        
        // if ret is false, or canceled is true, ends continuation
        if (self.canceled || !ret) {
            completionHandler(.cancel)
            session.invalidateAndCancel()
        } else {
            completionHandler(.allow)
        }
    }
    
    /// A piece of the reply: checked against `maximumReplySize`, then accumulated.
    func urlSession(_ session: URLSession, dataTask: URLSessionDataTask, didReceive data: Data)
    {
        // refused already: what is still on its way is dropped
        if self.refusal != nil {
            return
        }
        // before it is kept, so that the memory of a reply never goes over the limit
        if self.maximumReplySize > 0, data.count > self.maximumReplySize - (self.webData?.count ?? 0) {
            self.webData = nil
            self.refusal = (NSURLErrorDataLengthExceedsMaximum,
                            "The reply is longer than \(self.maximumReplySize) bytes (see maximumReplySize).", dataTask.response)
            dataTask.cancel()
            return
        }

        if self.webData == nil {
            self.webData = Data()
        }

        self.webData!.append(data)
        self.delegate?.soapConnection(self, didReceiveData: Int64(self.webData!.count), self.expectedContentLength, data)
    }
    
    /// Hands a failure to the delegate; `error` is an `Error` or a message.
    private func errorWithCode(code: Int, error: Any?)
    {
        var _err: Error? = error as? Error
        if let message = error as? String {
            _err = NSError(domain: SOAPEngine.Constants.Strings.SOAPDomain,
                           code: code,
                           userInfo: [NSLocalizedDescriptionKey: message])
        }
        
        if _err != nil {
            self.delegate?.soapConnection(self, didFailed: code, _err)
        }
    }

}
