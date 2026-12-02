//
//  RequestError.swift
//  SOAPEngine
//
//  Created by Priore on 30/11/2026.
//  Copyright © 2012-2026 Priore.
//  Licensed under the Apache License 2.0. See LICENSE.md.
//

import Foundation

public extension SOAPEngine
{
    /**
        The failure of a call of the **async** API. A cancelled `Task` throws `CancellationError` instead.

        Example :

            do {
                let result = try await soap.asyncRequestURL(url, soapAction: action)
            } catch let error as SOAPEngine.RequestError {
                print(error.statusCode, error.underlying)
            }
     */
    struct RequestError: LocalizedError
    {
        /// The status code that `didFailed` gives: not always an HTTP error, it may be 200 or an `NSURLError` code.
        public let statusCode: Int
        /// The same error that closures and delegates receive.
        public let underlying: Error

        /// The engine creates the errors: this is for the tests of an application, to try how its code handles them.
        public init(statusCode: Int, underlying: Error)
        {
            self.statusCode = statusCode
            self.underlying = underlying
        }

        /// The description of `underlying`, so that `localizedDescription` gives the text of the failure.
        public var errorDescription: String? {
            return self.underlying.localizedDescription
        }
    }
}
