//
//  WSDLProtocol.swift
//  SOAPEngine
//
//  Created by Priore on 10/05/2020.
//  Copyright © 2012-2026 Priore.
//  Licensed under the Apache License 2.0. See LICENSE.md.
//

import Foundation

/// What the reader of a **WSDL** reports to the engine.
internal protocol SOAPWSDLProtocol
{
    /// Delegate called while the data arrive, with the bytes received so far.
    func wsdl(_ wsdl: SOAPWSDL, didReceive bytesReceived: Int64) -> Void
    /// Delegate called after all data are received and parsed.
    func wsdl(_ wsdl: SOAPWSDL, didCompleted apiVersion: String?, _ location: String, _ soapAction: String) -> Void
    /// Delegate called after an error has occurred.
    func wsdl(_ wsdl: SOAPWSDL, didFailed code: Int, _ error: Any?) -> Void
}
