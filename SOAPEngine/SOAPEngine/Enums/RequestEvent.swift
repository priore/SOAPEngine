//
//  RequestEvent.swift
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
        The events of `streamRequestURL`, named after the closures of the engine.

        Example :

            for try await event in soap.streamRequestURL(url, soapAction: action) {
                if case .didComplete(let result) = event {
                    print(result.statusCode)
                }
            }
     */
    enum RequestEvent
    {
        /// Bytes sent so far and bytes to send.
        case didSendDataSize(current: Int64, total: Int64)
        /// Bytes received so far and bytes expected: the total may be unknown (zero or less).
        case didReceiveDataSize(current: Int64, total: Int64)
        /// The reply, always the last event.
        case didComplete(SOAPEngine.RequestResult)
    }
}
