//
//  Digest.swift
//  SOAPEngine
//
//  Created by Priore on 20/02/2021.
//  Copyright © 2012-2026 Priore.
//  Licensed under the Apache License 2.0. See LICENSE.md.
//

import Foundation

@objc public extension SOAPEngine {
    
    /**
        Authorization method and credentials of the requests, used through `authorization` of the engine.

        Each call keeps a copy of the values: a later change does not reach a request that is being sent.
        Only `count` has a lock: do not change the other properties while a request that uses this object may be in flight.

        Example :

            soap.authorization = SOAPEngine.AuthorizationType(username: "user", password: "secret", authorization: .wssSecurity)
     */
    @objc class AuthorizationType: NSObject {
        
        /// Sets the type of authorization you want to use. Example : `.basic`. Default `.none`.
        @objc public var type: Authorization = .none
        /// Sets username for selected authorization method or for server authorization or for client certifcate password.
        /// Example : `"user"`.
        @objc public var username: String?
        /// Sets password for selected authorization method or for server authorization or for client certifcate password.
        /// Example : `"secret"`.
        @objc public var password: String?
        /// Sets REALM value for Digest authorization. Example : `"example.com"`.
        @objc public var realm: String?
        /// Sets ALGORITHM value for Digest (RCF 2617) authorization. `"MD5"` (default) or `"MD5-sess"`.
        @objc public var algorithm: String
        /// Sets OPAQUE for Digest (RCF 2617) authorization, as given by the server. Example : `"5ccc069c403ebaf9f0171e9517f40e41"`.
        @objc public var opaque: String?
        /// Sets METHOD for Digest authorization. When not set, the method of the request is used. Example : `"POST"`.
        @objc public var method: String {
            didSet { self.isMethodSet = true }
        }
        /**
            Sets NONCE value for Digest and WS-Security authorization.

            When not set, each request is sent with a new one and this property does not change.
            A value set here is sent as it is with every request. A different one restarts `count`.
         */
        @objc public var nonce: String {
            didSet {
                // `count` counts the requests of one nonce. The copies that the calls hold keep the old counter
                if self.isNonceSet, oldValue != self.nonce {
                    self.counter = SOAPDigestCounter()
                }
                self.isNonceSet = true
            }
        }
        /// Sets QOP value for Digest (RCF 2617) authorization: `"auth"` (default), `"auth-int"` or the list offered by the
        /// server, for example `"auth,auth-int"`.
        @objc public var qop: String
        /**
            Sets CREATED date of the WS-Security authorization.

            When not set, each request is sent with the current time and this property does not change.
            A value set here is sent as it is with every request.
         */
        @objc public var created: String {
            didSet { self.isCreatedSet = true }
        }
        /// Sets COUNT value for Digest (RCF 2617) authorization. `digest_RCF2617` only: with a `nonce` that you set, it goes
        /// up with each request that uses a quality of protection (`auth` or `auth-int`), and restarts from `1` with another
        /// `nonce`. A request with a new nonce of its own is sent with `1`. Default `1`.
        @objc public var count: Int {
            get { return self.counter.value }
            set { self.counter.value = newValue }
        }
        /// Shared with the copies that the calls hold, so that no two requests send one value.
        private var counter: SOAPDigestCounter = SOAPDigestCounter()
        
        /**
            Sets email for **PAYPAL** authorization.
         
            When calling **PAYPAL** APIs, you must authenticate each request using a set of API credentials
            PayPal associates a set of API credentials with a specific PayPal account.
         
            * https://developer.paypal.com/docs/classic/api/apiCredentials
        */
        @objc public var email: String?
        /// Sets signature for **PAYPAL** authorization: the API signature of the account.
        @objc public var signature: String?
        /// Sets the token of the `.token` authorization, sent as `Authorization: Bearer <token>`. Example : `"eyJhbGciOi..."`.
        @objc public var token: String?

        // set by the application: `didSet` does not run in `init`
        /// Whether the application set `method`.
        private var isMethodSet: Bool = false
        /// Whether the application set `nonce`.
        private var isNonceSet: Bool = false
        /// Whether the application set `created`.
        private var isCreatedSet: Bool = false

        /**
            Creates an object with no authorization (`type` is `.none`): `method` is `POST`, `qop` is `auth`,
            `algorithm` is `MD5`, `nonce` is a random text and `created` is the current time.
         */
        @objc public override init() {

            self.created = Self.timestamp()
            self.nonce = Self.randomNonce()
            self.method = HTTPMethod.post.raw()
            self.qop = Constants.Strings.auth
            self.algorithm = "MD5"
        }
        
        /// What a call keeps: a later change of this object does not reach a request that is being sent.
        internal func snapshot() -> SOAPEngine.AuthorizationType
        {
            let ret = SOAPEngine.AuthorizationType()
            ret.type = self.type
            ret.username = self.username
            ret.password = self.password
            ret.realm = self.realm
            ret.algorithm = self.algorithm
            ret.opaque = self.opaque
            ret.method = self.method
            ret.nonce = self.nonce
            ret.qop = self.qop
            ret.created = self.created
            ret.email = self.email
            ret.signature = self.signature
            ret.token = self.token
            ret.counter = self.counter
            // after the assignments above, which mark the values as set by the application
            ret.isMethodSet = self.isMethodSet
            ret.isNonceSet = self.isNonceSet
            ret.isCreatedSet = self.isCreatedSet
            return ret
        }
        
        /**
            Sets logins with a token, sent in the `Authorization` header as `Bearer`.

            Example :

                soap.authorization = SOAPEngine.AuthorizationType(token: accessToken)

            - Parameters:
                - token: access token.
            - Returns: Current instance of object.
         */
        @objc public convenience init(token: String) {
            self.init()
            
            self.type = .token
            self.token = token
        }
        
        /**
            Sets logins for a specific authorization type.

            Example :

                soap.authorization = SOAPEngine.AuthorizationType(username: "user", password: "secret", authorization: .wssSecurityText)

            - Parameters:
                - username: username to authentication.
                - password: password to authentication.
                - authorization: authenticaton type.
            - Returns: Current instance of object.
         */
        @objc public convenience init(username: String, password: String, authorization:SOAPEngine.Authorization) {
            self.init()
            
            self.type = authorization
            self.username = username
            self.password = password
            self.realm = nil
        }
        
        /**
            Sets logins for **Basic Authentication** (HTTP header), like `login:password:` of version 1.x.

            Example :

                soap.authorization = SOAPEngine.AuthorizationType(username: "user", password: "secret")

            - Parameters:
                - username: username to authentication.
                - password: password to authentication.
            - Returns: Current instance of object.
         */
        @objc public convenience init(username: String, password: String) {
            self.init(username: username, password: password, authorization: .basic)
        }
        
        /**
            Sets logins for **Digest Authentication**.

            Example :

                soap.authorization = SOAPEngine.AuthorizationType(username: "user", password: "secret", realm: "example.com")

            - Parameters:
                - username: username to authentication.
                - password: password to authentication.
                - realm: **relam** value to authentication.
            - Returns: Current instance of object.
         */
        @objc public convenience init(username: String, password: String, realm: String?) {
            self.init(username: username, password: password, authorization: .digest)
            self.realm = realm
        }
        
        /**
            Sets logins for **PAYPAL**.

            Example :

                soap.authorization = SOAPEngine.AuthorizationType(username: "api_user", password: "api_password",
                                                                  email: "seller@example.com", signature: "api_signature")

            - Parameters:
                - username: username to authentication.
                - password: password to authentication.
                - email: email to authentication.
                - signature: signature for authentication.
            - Returns: Current instance of object.
         */
        @objc public convenience init(username: String, password: String, email: String, signature: String? = nil) {
            self.init(username: username, password: password, authorization: .paypal)
            self.email = email
            self.signature = signature
        }

    }
}

/// The values of one Digest header: kept, so that it can be written again for a request that a hook changed.
internal struct SOAPDigestValues
{
    /// The nonce of the client.
    let cnonce: String
    /// The nonce of the server, or a new one.
    let nonce: String
    /// The number of this request among those of `nonce`.
    let count: Int
}

/// The count of the Digest requests of one `AuthorizationType`.
internal class SOAPDigestCounter
{
    /// Guards `number`.
    private let lock = NSLock()
    /// The count of the next request.
    private var number: Int = 1

    /// The current count, read and written under the lock.
    var value: Int {
        get {
            self.lock.lock()
            defer { self.lock.unlock() }
            return self.number
        }
        set {
            self.lock.lock()
            defer { self.lock.unlock() }
            self.number = newValue
        }
    }

    /// The value for one request: the next one gets another.
    func next() -> Int
    {
        self.lock.lock()
        defer { self.lock.unlock() }
        let ret = self.number
        self.number += 1
        return ret
    }
}

// MARK: - Values of one request

internal extension SOAPEngine.AuthorizationType
{
    /// The values that change with each request, unless the application set them.
    func requestValues() -> (cnonce: String, nonce: String, created: String)
    {
        let cnonce = String.uuid
        let nonce = self.isNonceSet ? self.nonce : Self.randomNonce()
        let created = self.isCreatedSet ? self.created : Self.timestamp()
        return (cnonce, nonce, created)
    }

    /// The quality of protection that is used: the server may offer a list, one of them is used and sent back.
    var usedQOP: String?
    {
        let offered = self.qop.split(separator: ",").map({ $0.trimmingCharacters(in: .whitespaces).lowercased() })
        return [SOAPEngine.Constants.Strings.auth, "auth-int"].first(where: { offered.contains($0) })
    }

    /// The values of the Digest header of one request. Only a request that sends the count of a `nonce` set by the
    /// application takes one.
    func digestValues() -> SOAPDigestValues
    {
        let values = self.requestValues()
        let counts = self.type == .digest_RCF2617 && self.isNonceSet && self.usedQOP != nil
        return SOAPDigestValues(cnonce: values.cnonce, nonce: values.nonce, count: counts ? self.counter.next() : 1)
    }

    /// The `Authorization` header of **Digest** (RFC 2069), without quality of protection.
    func digestHeader(for request: URLRequest, values: SOAPDigestValues) -> String?
    {
        guard let url = request.url, let requestMethod = request.httpMethod else { return nil }
        let method = self.isMethodSet ? self.method : requestMethod
        let uri = Self.digestURI(url)
        let nonce = values.nonce
        let a1 = SOAPEngine.Constants.Authentication.DoubleDots.params3.format(self.username, self.realm, self.password).md5.hex
        let a2 = SOAPEngine.Constants.Authentication.DoubleDots.params2.format(method, uri).md5.hex
        let response = SOAPEngine.Constants.Authentication.DoubleDots.params3.format(a1, nonce, a2).md5.hex
        return SOAPEngine.Constants.Authentication.Digest.RFC2069.format(Self.quotable(self.username),
                                                                         Self.quotable(self.realm),
                                                                         Self.quotable(nonce),
                                                                         Self.quotable(uri),
                                                                         response)
    }

    /// The `Authorization` header of **Digest** (RFC 2617).
    func digestRFC2617Header(for request: URLRequest, values: SOAPDigestValues) -> String?
    {
        guard let url = request.url, let requestMethod = request.httpMethod else { return nil }
        let body = request.httpBody ?? Data()
        let method = self.isMethodSet ? self.method : requestMethod
        let uri = Self.digestURI(url)
        let isSession = self.algorithm.lowercased() == "md5-sess"
        let qop = self.usedQOP

        var ha1 = SOAPEngine.Constants.Authentication.DoubleDots.params3.format(self.username, self.realm, self.password).md5.hex
        if isSession {
            ha1 = SOAPEngine.Constants.Authentication.DoubleDots.params3.format(ha1, values.nonce, values.cnonce).md5.hex
        }

        var ha2 = SOAPEngine.Constants.Authentication.DoubleDots.params2.format(method, uri).md5.hex
        if qop == "auth-int" {
            ha2 = SOAPEngine.Constants.Authentication.DoubleDots.params3.format(method, uri, body.md5.hex).md5.hex
        }

        var response = SOAPEngine.Constants.Authentication.DoubleDots.params3.format(ha1, values.nonce, ha2).md5.hex
        var extra = SOAPEngine.Constants.Strings.Empty
        if let used = qop {
            let nc = String(format: "%08lx", values.count)
            response = SOAPEngine.Constants.Authentication.DoubleDots.params6.format(ha1, values.nonce, nc, values.cnonce, used, ha2).md5.hex
            extra = SOAPEngine.Constants.Authentication.Digest.protection.format(used, nc, values.cnonce)
        } else if isSession {
            extra = SOAPEngine.Constants.Authentication.Digest.sessionNonce.format(values.cnonce)
        }
        if let opaque = self.opaque {
            extra += SOAPEngine.Constants.Authentication.Digest.opaque.format(Self.quotable(opaque))
        }

        return SOAPEngine.Constants.Authentication.Digest.RFC2617.format(Self.quotable(self.username),
                                                                         Self.quotable(self.realm),
                                                                         Self.quotable(values.nonce),
                                                                         Self.quotable(uri),
                                                                         response,
                                                                         isSession ? "MD5-sess" : "MD5",
                                                                         Self.quotable(method),
                                                                         extra)
    }

    // MARK: - Private

    /// 128 random bits as 32 hexadecimal digits, from the secure generator of the system.
    private static func randomNonce() -> String
    {
        return (0..<16).map { _ in String(format: "%02x", UInt8.random(in: .min ... .max)) }.joined()
    }

    /// The current time in UTC, as `Created` of **WS-Security** requires it: `2026-01-31T10:20:30.123Z`.
    private static func timestamp() -> String
    {
        // own formatter: the shared per-thread one is configured by `SOAPEngine.dateFormat`
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd'T'HH:mm:ss.SSS'Z'"
        formatter.timeZone = TimeZone(abbreviation: "UTC")
        // the same text whatever the calendar and the clock of the device
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.calendar = Calendar(identifier: .gregorian)
        return formatter.string(from: Date())
    }

    /// The path and query as they are sent.
    private static func digestURI(_ url: URL) -> String
    {
        let parts = URLComponents(url: url, resolvingAgainstBaseURL: true)
        let path = parts?.percentEncodedPath ?? url.path
        let query = parts?.percentEncodedQuery.map({ "?\($0)" }) ?? SOAPEngine.Constants.Strings.Empty
        return (path.isEmpty ? "/" : path) + query
    }

    /// The content of a quoted string of a header: without control characters, which could add lines to it.
    private static func quotable(_ value: String?) -> String
    {
        let text = (value ?? SOAPEngine.Constants.Strings.Empty).unicodeScalars
            .filter { !CharacterSet.controlCharacters.contains($0) }
        return String(String.UnicodeScalarView(text))
            .replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "\"", with: "\\\"")
    }
}
