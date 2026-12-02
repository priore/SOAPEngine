//
//  RequestResult.swift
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
        What one call of the **async** API returned: a later call replaces nothing in it.

        It is not `Sendable`: to hand it to another actor, or to return it from a `Task`, decode it first into a
        `Sendable` type.
     */
    struct RequestResult
    {
        /// HTTP status code, for example `200`.
        public let statusCode: Int
        /// The response of the server.
        public let response: URLResponse?
        /// The reply as a dictionary, `nil` when the reply is empty.
        public let dictionary: SOAPEngine.Dictionary?
        /// The dictionary as **JSON** data, as `didComplete` gives for `Data`.
        public let data: Data?
        /// The attachments of an **MTOM** reply: the delegates receive the same objects, do not change them.
        public let mimeParts: [SOAPEngine.MIME]

        /**
            The engine creates the results: this is for the tests of an application, to try its code without a server.

            - Note: `decode` reads `data`: `dictionary` is not converted into it.
         */
        public init(statusCode: Int,
                    response: URLResponse? = nil,
                    dictionary: SOAPEngine.Dictionary? = nil,
                    data: Data? = nil,
                    mimeParts: [SOAPEngine.MIME] = [])
        {
            self.statusCode = statusCode
            self.response = response
            self.dictionary = dictionary
            self.data = data
            self.mimeParts = mimeParts
        }

        /**
            Decodes the reply into a `Decodable` type, as `didComplete` does.

            - Note: With the default `MainActor` isolation, a type decoded outside the main actor must be `nonisolated`.

            - Parameter type: type to decode.
            - Returns: The decoded object.
            - Throws: `NSURLErrorZeroByteResource` for an empty reply, or the error of the decoding.
         */
        public func decode<T: Decodable>(_ type: T.Type = T.self) throws -> T
        {
            guard let data = self.data, let ret: T = try data.toObject() else {
                throw NSError(domain: SOAPEngine.Constants.Strings.SOAPDomain, code: NSURLErrorZeroByteResource,
                              userInfo: [NSLocalizedDescriptionKey: "The reply has no data to decode!"])
            }

            return ret
        }
    }
}
