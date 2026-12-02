//
//  Notification.swift
//  SOAPEngine
//
//  Created by Priore on 08/04/2020.
//  Copyright © 2012-2026 Priore.
//  Licensed under the Apache License 2.0. See LICENSE.md.
//

import Foundation

@objc public extension SOAPEngine
{
    /**
        Notifications posted by the engine, with the engine as `object`. The values of `userInfo` use the keys of `Key`.
        They are posted on the thread where the event happens, not necessarily the main one.

        Example :

            let token = NotificationCenter.default.addObserver(forName: SOAPEngine.Nofitication.didFailWithError,
                                                               object: soap, queue: .main) { note in
                print(note.userInfo?[SOAPEngine.Nofitication.Key.error] as Any)
            }
     */
    @objc class Nofitication: NSObject {
        
        /// Notification keys
        @objc public class Key: NSObject {
            /// Notification key for HTTP status code.
            @objc public static let statusCode = "statusCode"
            /// Notification key for dictionary data type.
            @objc public static let dictionary = "dictionary"
            /// Notification key for binary data type.
            @objc public static let data       = "data"
            /// Notification key for current URLRequest.
            @objc public static let request    = "request"
            /// Notification key for URLResponse of last request.
            @objc public static let response   = "response"
            /// Notification key for MIME parts.
            @objc public static let mime       = "mime"
            /// Notification key for generated last error.
            @objc public static let error      = "error"
            /// Notification key for current data size received/sended.
            @objc public static let size       = "size"
            /// Notification key for current total data size to sent or received expected.
            @objc public static let totalSize  = "totalSize"
        }
        
        /// Notification before send request. `userInfo`: `request` (`NSMutableURLRequest`: what an observer changes is sent).
        @objc public static let didBeforeSendingURLRequest     = Notification.Name("SOAPEngineDidBeforeSendingURLRequest")
        /// Notification generated when sending data. `userInfo`: `size` (bytes of the latest piece sent), `totalSize` (bytes to send).
        @objc public static let didSendDataSize                = Notification.Name("SOAPEngineDidSendDataSize")
        /// Notification when received a response from server. `userInfo`: `statusCode`, `response`.
        @objc public static let didReceiveResponseCode         = Notification.Name("SOAPEngineDidReceiveResponseCode")
        /// Notification generated during data reception. `userInfo`: `size` (bytes of the latest piece), `data` (that piece),
        /// `totalSize` (bytes expected, 0 when unknown).
        @objc public static let didReceiveDataSize             = Notification.Name("SOAPEngineDidReceiveDataSize")
        /// Notification when all data are been downloaded and parsed. `userInfo`: `statusCode`, `dictionary`, `data` (JSON).
        @objc public static let didFinishLoading               = Notification.Name("SOAPEngineDidFinishLoading")
        /// Notification before parsing received data. `userInfo`: `statusCode`, `data` (as received, **not verified**).
        @objc public static let didBeforeParsingResponseData   = Notification.Name("SOAPEngineDidBeforeParsingResponseString")
        /// Notification when error occurs. `userInfo`: `statusCode`, `error`.
        @objc public static let didFailWithError               = Notification.Name("SOAPEngineDidFailWithError")
        /// Notification when the MIME parts of the MTOM message are separated. `userInfo`: `mime` (`[MIME]`).
        @objc public static let didMimeParts                   = Notification.Name("SOAPEngineDidMimeParts")
        
    }
}

