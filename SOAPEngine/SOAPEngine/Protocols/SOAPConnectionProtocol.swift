//
//  SOAPConnectionProtocol.swift
//  SOAPEngine
//
//  Created by Priore on 10/05/2020.
//  Copyright © 2012-2026 Priore.
//  Licensed under the Apache License 2.0. See LICENSE.md.
//

import Foundation

/// What a `SOAPConnection` reports to its owner: the engine, or the reader of a WSDL.
internal protocol SOAPConnectionProtocol
{
    /// Part of the body was sent: bytes of this piece, bytes sent so far and bytes to send.
    func soapConnection(_ soapConnection: SOAPConnection, didSendBodyData bytesSent: Int64, _ totalBytesSent: Int64, _ totalBytesExpectedToSend: Int64) -> Void
    /// The reply started: `false` stops the transfer.
    func soapConnection(_ soapConnection: SOAPConnection, didReceiveResponse response: URLResponse?) -> Bool?
    /// A piece of the reply arrived: bytes received so far, bytes expected (negative when unknown) and the piece.
    func soapConnection(_ soapConnection: SOAPConnection, didReceiveData bytesReceived: Int64, _ totalBytesExpected: Int64, _ chunk: Data) -> Void
    /// The transfer ended with a reply to read.
    func soapConnection(_ soapConnection: SOAPConnection, didCompleted statusCode: Int, _ data: Data?) -> Void
    /// The transfer failed, or was refused by the connection.
    func soapConnection(_ soapConnection: SOAPConnection, didFailed statusCode: Int, _ error: Error?) -> Void
}

