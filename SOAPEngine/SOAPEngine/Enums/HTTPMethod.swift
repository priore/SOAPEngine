//
//  HTTPMethod.swift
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
        HTTP methods of the **REST** mode, set with `restMethod`. **SOAP** requests are always sent with `POST`.

        Example :

            soap.version = .rest
            soap.restMethod = .get
     */
    @objc enum HTTPMethod : Int
    {
        /// `CONNECT`.
        case connect
        /// `DELETE`.
        case delete
        /// `GET`: the parameters go in the query of the address, the request has no body.
        case get
        /// `HEAD`.
        case head
        /// `OPTIONS`.
        case options
        /// `POST`, the default of `restMethod`.
        case post
        /// `PUT`.
        case put
        /// `TRACE`.
        case trace
        
        /// The method as it is written in the request, for example `GET`.
        internal func raw() -> String {
            switch self {
                case .connect:
                    return "CONNECT"
                case .delete:
                    return "DELETE"
                case .get:
                    return "GET"
                case .head:
                    return "HEAD"
                case .options:
                    return "OPTIONS"
                case .post:
                    return "POST"
                case .put:
                    return "PUT"
                case .trace:
                    return "TRACE"
            }
        }
    }
}
