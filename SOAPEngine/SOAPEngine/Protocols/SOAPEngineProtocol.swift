//
//  SOAPEngineProtocol.swift
//  SOAPEngine
//
//  Created by Priore on 15/04/2020.
//  Copyright © 2012-2026 Priore.
//  Licensed under the Apache License 2.0. See LICENSE.md.
//

import Foundation

/**
    Delegate of the engine, set with `delegate`. Every method is optional.

    Network and reply events are called on the queues of the library, not on the main one: move to the main queue to
    update the UI. `didBeforeSendingURLRequest`, and a failure found before sending, run on the thread that calls
    `requestURL`, which can be the main one.

    Example :

        final class Service: NSObject, SOAPEngineProtocol {
            func soapEngine(_ soapEngine: SOAPEngine, didFailed statusCode: Int, _ error: Error?) {
                print(statusCode, error as Any)
            }
        }

        soap.delegate = service
 */
@objc public protocol SOAPEngineProtocol
{
    /**
        Delegate called before calling the service to customize request. It runs after the notification and the closure.

        Example :

            func soapEngine(_ soapEngine: SOAPEngine, didBeforeSendingURLRequest request: URLRequest) -> URLRequest? {
                var ret = request
                ret.setValue("abc", forHTTPHeaderField: "X-Trace")
                return ret
            }

        - Parameters:
            - soapEngine: the engine that sends the request.
            - request: the request ready to be sent.
        - Returns: The request to send, or `nil` to send `request` unchanged.
     */
    @objc optional func soapEngine(_ soapEngine: SOAPEngine, didBeforeSendingURLRequest request: URLRequest) -> URLRequest?
    /**
        Delegate called during sending data, with the bytes sent so far and the bytes to send.

        - Parameters:
            - soapEngine: the engine that sends the request.
            - current: bytes sent so far.
            - total: bytes to send.
     */
    @objc optional func soapEngine(_ soapEngine: SOAPEngine, didSendDataSize current: Int64, _ total: Int64) -> Void
    /**
        Delegate called when recevie a response from server. It is not called when the `didResponseCode` closure is set.

        - Parameters:
            - soapEngine: the engine that sent the request.
            - response: response of the server.
            - statusCode: HTTP status code, for example `200`.
        - Returns: `true` to read the reply, `false` to stop the transfer.
     */
    @objc optional func soapEngine(_ soapEngine: SOAPEngine, didReceiveResponse response: URLResponse?, _ statusCode: Int) -> Bool
    /**
        Delegate called during downloading data.

        - Parameters:
            - soapEngine: the engine that sent the request.
            - current: bytes received so far.
            - total: bytes expected, zero or less when unknown.
     */
    @objc optional func soapEngine(_ soapEngine: SOAPEngine, didReceiveDataSize current: Int64, _ total: Int64) -> Void
    /**
        Delegate called before parsing received data, after the closure, whose result it receives.

        **The data is not verified**, also for a signed request: the signature is checked afterwards, on what is returned.

        - Parameters:
            - soapEngine: the engine that sent the request.
            - data: data of the reply.
        - Returns: The data to parse. `nil` keeps `data`; empty data means that nothing is parsed (the call then fails for
          an HTTP error or a signed request, otherwise it completes without a result).
     */
    @objc optional func soapEngine(_ soapEngine: SOAPEngine, didBeforeParsingResponseData data: Data?) -> Data?
    /**
        Delegate called after all data are received and parsed. It is the first of the three completion methods.

        - Parameters:
            - soapEngine: the engine that sent the request.
            - statusCode: HTTP status code.
     */
    @objc optional func soapEngine(_ soapEngine: SOAPEngine, didCompleted statusCode: Int) -> Void
    /**
        Delegate called after all data are received and parsed, with the result as **JSON** data.

        - Parameters:
            - soapEngine: the engine that sent the request.
            - data: the result as JSON, for example `{"HelloResult":"Hello"}`.
            - statusCode: HTTP status code.
     */
    @objc optional func soapEngine(_ soapEngine: SOAPEngine, didCompletedWithData data: Data?, _ statusCode: Int) -> Void
    /**
        Delegate called after all data are received and parsed, with the result as a dictionary.

        - Parameters:
            - soapEngine: the engine that sent the request.
            - dictionary: the result, for example `["HelloResult": "Hello"]`.
            - statusCode: HTTP status code.
     */
    @objc optional func soapEngine(_ soapEngine: SOAPEngine, didCompletedWithDictionary dictionary: SOAPEngine.Dictionary?, _ statusCode: Int) -> Void
    /**
        Delegate called after an error has occurred.

        - Parameters:
            - soapEngine: the engine that sent the request.
            - statusCode: HTTP status code, `NSURLError` code or other error code: it may also be 200.
            - error: the failure.
     */
    @objc optional func soapEngine(_ soapEngine: SOAPEngine, didFailed statusCode: Int, _ error: Error?) -> Void
    /**
        Delegate called during sending data.

        - Parameters:
            - soapEngine: the engine that sends the request.
            - progress: progress of this call, in bytes.
     */
    @objc optional func soapEngine(_ soapEngine: SOAPEngine, didSendedProgress progress: Progress) -> Void
    /**
        Delegate called during downloading data.

        - Parameters:
            - soapEngine: the engine that sent the request.
            - progress: progress of this call, in bytes.
     */
    @objc optional func soapEngine(_ soapEngine: SOAPEngine, didReceivedProgress progress: Progress) -> Void
    /**
        Delegate called after the MIME parts of the MTOM message are separated, only with `enableMTOM`.

        - Parameters:
            - soapEngine: the engine that sent the request.
            - mime: parts of the reply, empty when the reply is not a multipart message.
     */
    @objc optional func soapEngine(_ soapEngine: SOAPEngine, didMimeParts mime: [MIME]) -> Void
}
