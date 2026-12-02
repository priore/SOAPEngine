//
//  Authentication.swift
//  SOAPEngine
//
//  Created by Priore on 09/05/2020.
//  Copyright © 2012-2026 Priore.
//  Licensed under the Apache License 2.0. See LICENSE.md.
//

import Foundation

internal extension SOAPEngine.Constants
{
    /// Templates of the authorizations; `%0`, `%1` ... are filled with `format`.
    struct Authentication
    {
        /// `Authorization` header of **Digest**.
        struct Digest {
            // %0 username
            // %1 realm
            // %2 nonce
            // %3 uri
            // %4 response
            /// Header without quality of protection.
            static let RFC2069: String = "Digest username=\"%0\",realm=\"%1\",nonce=\"%2\",uri=\"%3\",response=\"%4\""

            // %0 username
            // %1 realm
            // %2 nonce
            // %3 uri
            // %4 response
            // %5 algorithm
            // %6 method
            // %7 extra: the parts below
            /// Header of RFC 2617.
            static let RFC2617: String = "Digest username=\"%0\", realm=\"%1\", nonce=\"%2\", uri=\"%3\", response=\"%4\", algorithm=%5, method=\"%6\"%7"

            // %0 qop
            // %1 nonce count, 8 hexadecimal digits
            // %2 cnonce
            /// Part added with a quality of protection.
            static let protection: String = ", qop=%0, nc=%1, cnonce=\"%2\""

            // %0 cnonce
            /// Part added by `MD5-sess` without quality of protection.
            static let sessionNonce: String = ", cnonce=\"%0\""

            // %0 opaque
            /// Part that sends back `opaque`.
            static let opaque: String = ", opaque=\"%0\""
        }
        
        /// Values joined by colons, as used by Digest and Basic.
        struct DoubleDots {
            /// Two values.
            static let params2 = "%0:%1"
            /// Three values.
            static let params3 = "%0:%1:%2"
            /// Six values.
            static let params6 = "%0:%1:%2:%3:%4:%5"
        }
        
        // %0 token
        /// Value of the header of the `.token` authorization.
        static let Bearer: String = "Bearer %0"
        
        // %0 SOAP namespace
        // %1 username
        // %2 password
        /// SOAP header of `.basicAuth`.
        static let BasicAuth: String = """
            <auth:BasicAuth xmlns:auth="http://soap-authentication.org/basic/2001/10/" %0:mustUnderstand="1">
                <Name>%1</Name>
                <Password>%2</Password>
            </auth:BasicAuth>
            """
        
        // %0 Text or Digest password
        // %1 user token
        // %2 username
        // %3 password
        // %4 nonce base64
        // %5 date time
        /// SOAP header of **WS-Security** user name token.
        static let WSS: String = """
            <wsse:Security xmlns:wsse="http://docs.oasis-open.org/wss/2004/01/oasis-200401-wss-wssecurity-secext-1.0.xsd">
                <wsse:UsernameToken xmlns:wsu="http://docs.oasis-open.org/wss/2004/01/oasis-200401-wss-wssecurity-utility-1.0.xsd" wsu:Id="Id-%1">
                    <wsse:Username>%2</wsse:Username>
                    <wsse:Password Type="http://docs.oasis-open.org/wss/2004/01/oasis-200401-wss-username-token-profile-1.0#Password%0">%3</wsse:Password>
                    <wsse:Nonce EncodingType="http://docs.oasis-open.org/wss/2004/01/oasis-200401-wss-soap-message-security-1.0#Base64Binary">%4</wsse:Nonce
                    ><wsu:Created>%5</wsu:Created>
                </wsse:UsernameToken>
            </wsse:Security>
            """
        
        // %0 username
        // %1 password
        // %2 signature
        // %3 email
        /// SOAP header of **PayPal**.
        static let PayPal: String = """
            <paypal:RequesterCredentials>
                <paypal1:Credentials>
                    <paypal1:Username>%0</paypal1:Username>
                    <paypal1:Password>%1</paypal1:Password>
                    <paypal1:Signature>%2</paypal1:Signature>
                    <paypal1:Subject>%3</paypal1:Subject>
                </paypal1:Credentials>
            </paypal:RequesterCredentials>
            """
    }
}
