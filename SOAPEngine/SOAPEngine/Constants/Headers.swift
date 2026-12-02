//
//  Headers.swift
//  SOAPEngine
//
//  Created by Priore on 09/05/2020.
//  Copyright © 2012-2026 Priore.
//  Licensed under the Apache License 2.0. See LICENSE.md.
//

import Foundation

internal extension SOAPEngine.Constants
{
    /// Names and values of HTTP headers and methods.
    struct Headers
    {
        /// `User-Agent` header.
        static let userAgent: String = "User-Agent"
        /// `Accept` header.
        static let accept: String = "Accept"
        /// `GET` method.
        static let GET: String = "GET"
        /// Accepted compressions.
        static let gzip: String = "gzip, deflate"
        /// `Content-Type` header.
        static let contentType: String = "Content-Type"
        /// `Content-Length` header.
        static let contentLength: String = "Content-Length"
    }
}
