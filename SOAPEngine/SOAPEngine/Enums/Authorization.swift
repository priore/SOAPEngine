//
//  Authorization.swift
//  SOAPEngine
//
//  Created by Priore on 24/04/2020.
//  Copyright © 2012-2026 Priore.
//  Licensed under the Apache License 2.0. See LICENSE.md.
//

import Foundation

@objc public extension SOAPEngine
{
    /**
        Authorization types, set with `authorization.type` of the engine.

        Example :

            soap.authorization.type = .basic
            soap.authorization.username = "user"
            soap.authorization.password = "secret"
     */
    @objc enum Authorization : Int
    {
        /// None authentication.
        case none
        /// Basic authentication (base64).
        case basic
        /// Basic authentication written in a `BasicAuth` element of the **SOAP** header, for services that ask for it.
        case basicAuth
        /// Digest authentication.
        case digest
        /// Digest autentication RCF2617
        case digest_RCF2617
        /// WSS authentication with digest password.
        case wssSecurity
        /// WSS authentication with text password.
        case wssSecurityText
        /// Custom authentication sets in the header property.
        case custom
        /// PayPal authentication.
        case paypal
        /// OAuth token authentication.
        case token
        /**
            Social authentication.
         
            - warning: Has been replaced with `token`.
            - note: Use Facebook SDK instead and set the `token` property with token retrieved from SDK.
         */
        @available(*, unavailable, renamed: "token", message: "Use Facebook SDK instead and set the `token` property with token retrieved from SDK.")
        case social
    }
}
