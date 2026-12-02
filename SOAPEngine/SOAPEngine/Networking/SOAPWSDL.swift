//
//  WSDL.swift
//  SOAPEngine
//
//  Created by Priore on 10/05/2020.
//  Copyright © 2012-2026 Priore.
//  Licensed under the Apache License 2.0. See LICENSE.md.
//

import Foundation

/// Reads a **WSDL** to find the address and the **SOAPAction** of an operation.
internal class SOAPWSDL: SOAPConnectionProtocol
{
    /// `encoding` of the call.
    var encoding: String.Encoding = .utf8
    /// `userAgent` of the call.
    var userAgent: String = SOAPEngine.Constants.Strings.SOAPDomain
    /// Authorization type of the call: with PayPal it selects the binding.
    var authorizationMethod: SOAPEngine.Authorization = .none
    /// `cachePolicy` of the call.
    var cachePolicy: URLRequest.CachePolicy = .reloadIgnoringLocalCacheData
    /// `version` of the call.
    var version: SOAPEngine.Version = .version_1_1
    /// `selfSigned` of the call.
    var selfSigned: Bool = false
    /// `requestTimeout` of the call.
    var requestTimeout: TimeInterval = 60
    /// `maximumReplySize` of the call.
    var maximumReplySize: Int = 0
    /// `maximumAttributes` of the call.
    var maximumAttributes: Int = 1000
    /// `username` of the call.
    var username: String?
    /// `password` of the call.
    var password: String?
    /// Client certificate of type `.default`.
    var identity: SOAPEngine.Certificate?
    /// Certificate of type `.pinning`.
    var pin: SOAPEngine.Certificate?
    /// `requestQueue` of the call.
    var requestQueue: DispatchQueue?
    /// `parsingQueue` of the call.
    var parsingQueue: DispatchQueue?
    
    /// Receiver of the outcome, released at the end.
    var delegate: SOAPWSDLProtocol?
    /// The state of the call that asked for this description.
    var reading = ReadingState()
    
    /// Operation to find.
    private var operation: String?
    /// Connection that downloads the description.
    private var conn: SOAPConnection?
    
    deinit {
        self.cancel()
    }
    
    /// Web service **WSDL** async request.
    func requestWSDL(_ wsdlURL: Any, operation: String)
    {
        self.operation = operation
        
        var url: URL? = wsdlURL as? URL
        if let _url = wsdlURL as? String {
            url = URL(string: _url)
        }
        
        guard url != nil else {
            // invalid url
            self.delegate?.wsdl(self, didFailed: NSURLErrorUnsupportedURL, "Invalid type of url!")
            return
        }
        
        // request
        let accept = SOAPEngine.Constants.Envelope.SOAP1_1.contentType.format(self.encoding.stringValue)
        var request = URLRequest(url: url!, cachePolicy: self.cachePolicy, timeoutInterval: self.requestTimeout)
        request.setValue(SOAPEngine.Constants.Headers.gzip, forHTTPHeaderField: SOAPEngine.Constants.Encoding.acceptEncoding)
        request.setValue(self.userAgent, forHTTPHeaderField: SOAPEngine.Constants.Headers.userAgent)
        request.setValue(accept, forHTTPHeaderField: SOAPEngine.Constants.Headers.accept)
        request.httpMethod = SOAPEngine.Constants.Headers.GET

        let conn = SOAPConnection()
        conn.selfSigned = self.selfSigned
        conn.maximumReplySize = self.maximumReplySize
        conn.username = self.username
        conn.password = self.password
        conn.identity = self.identity
        conn.pin = self.pin
        conn.queue = self.requestQueue
        conn.delegate = self
        conn.reading = self.reading
        
        // kept before the request starts: the reply, on another queue, reads it
        self.conn = conn
        conn.loadRequest(request: request)
    }
    
    /// Stops the download.
    func cancel()
    {
        self.conn?.cancel()
    }
    
    // MARK: - SOAPConnectionProtocol
    
    /// Always goes on.
    func soapConnection(_ soapConnection: SOAPConnection, didReceiveResponse response: URLResponse?) -> Bool?
    {
        return true
    }
    
    /// Parses the description on the parsing queue.
    func soapConnection(_ soapConnection: SOAPConnection, didCompleted statusCode: Int, _ data: Data?)
    {
        // if there is no data received then stops parsing
        guard let _data = data else {
            self.delegate?.wsdl(self, didFailed: NSURLErrorZeroByteResource, "WSDL empty response!")
            self.delegate = nil
            return
        }

        // parsing WSDL message
        soapConnection.read(on: self.parsingQueue) {
            self.parseWSDL(data: _data)
            // the description is done with: the engine, which keeps it, can be released
            self.delegate = nil
        }
    }
    
    /// Forwards the failure.
    func soapConnection(_ soapConnection: SOAPConnection, didFailed statusCode: Int, _ error: Error?) {
        self.delegate?.wsdl(self, didFailed: statusCode, error)
        self.delegate = nil
    }
    
    /// Not used: the request has no body.
    func soapConnection(_ soapConnection: SOAPConnection, didSendBodyData bytesSent: Int64, _ totalBytesSent: Int64, _ totalBytesExpectedToSend: Int64) { }
    
    /// Reports that the description is still arriving.
    func soapConnection(_ soapConnection: SOAPConnection, didReceiveData bytesReceived: Int64, _ totalBytesExpected: Int64, _ chunk: Data)
    {
        self.delegate?.wsdl(self, didReceive: bytesReceived)
    }

    // MARK: - WSDL Parser
    
    // Parse WSDL.
    /// Finds the address of the service and the **SOAPAction** of the operation, then gives them to the delegate.
    private func parseWSDL(data: Data)
    {
        // cancelled while the description waited to be read, as by the timeout of the sync API: nothing is sent
        if self.reading.isCanceled || self.conn?.canceled == true {
            return
        }
        
        do
        {
            let doc = try XMLDocument.read(data, maximumAttributes: self.maximumAttributes)
            
            // get message from server
            let nodes = doc.xpath(SOAPEngine.Constants.Strings.dot)
            if nodes.count == 0 {
                // invalid wsdl
                self.delegate?.wsdl(self, didFailed: NSURLErrorCannotParseResponse, "Invalid WSDL format!")
                return
            }

            var dict: SOAPEngine.Dictionary? = [:]

            // if there are nodes converts them into a dictionary
            for elem in nodes {
                elem.toDictionary(retrievesAttributes: true, cipher: nil, parent: &dict)
            }
            
            // take edefinitions tag
            guard let def = dict?.keyPath("definitions") as? SOAPEngine.Dictionary else {
                // invalid wsdl
                self.delegate?.wsdl(self, didFailed: NSURLErrorCannotParseResponse, "Invalid WSDL format, definitions tag not found!")
                return
            }
            
            // paypal api version
            let apiVersion = def.keyPath("attributes.version") as? String
            
            var soapType = self.version == .version_1_2 ? "Soap12" : "Soap"
            if self.authorizationMethod == .paypal {
                // paypal authentication type, certificate or signature
                soapType = [self.identity, self.pin].contains(where: { empty($0?.fileName).count > 0 }) ? "PayPalAPISoapBinding" : "PayPalAPIAASoapBinding"
            }
            
            // with several ports, the one whose binding ends with the name for the SOAP version wins, else the first
            // retrieve service url
            var location: String? = nil
            let ports = def.keyPath("service.port")
            if let d_ports = ports as? SOAPEngine.Dictionary {
                location = d_ports.keyPath("address.attributes.location")
            }
            else if let a_ports = ports as? SOAPEngine.Array {
                // by default take the first url
                location = (a_ports.first as? SOAPEngine.Dictionary)?.keyPath("address.attributes.location")
                for port in a_ports.compactMap({ $0 as? SOAPEngine.Dictionary }) {
                    // look for the respective soap version
                    let binding: String? = port.keyPath("attributes.binding") ?? port.keyPath("attributes.name")
                    if binding?.hasSuffix(soapType) == true {
                        location = port.keyPath("address.attributes.location")
                        break
                    }
                }
            }
            
            // retrieve soapaction
            var soapAction: String? = nil
            if let binding = def.keyPath("binding") {
                // binding is an dictionary
                if let d_binding = binding as? SOAPEngine.Dictionary {
                    soapAction = d_binding.WSDLSOAPAction(operationName: self.operation)
                }
                else if let a_binding = binding as? SOAPEngine.Array {
                    // binding is an array
                    for item in a_binding.compactMap({ $0 as? SOAPEngine.Dictionary}) {
                        soapAction = item.WSDLSOAPAction(operationName: self.operation)
                        if empty(soapAction).count > 0 {
                            break
                        }
                    }
                }
            }

            if empty(location).count > 0, empty(soapAction).count > 0 {
                // call webservice
                let novalid = CharacterSet(charactersIn: "!*'();@&=+$,\\?%#[]")
                let action = soapAction!.components(separatedBy: novalid).joined()
                // cancelled while it was being read
                if self.reading.isCanceled || self.conn?.canceled == true {
                    return
                }
                self.delegate?.wsdl(self, didCompleted: apiVersion, location!, action)
            }
            else {
                self.delegate?.wsdl(self, didFailed: NSURLErrorCannotParseResponse, "Invalid WSDL format, the location attribute and soapAction attribute not found!")
            }

        } catch let error {
            self.delegate?.wsdl(self, didFailed: NSURLErrorCannotParseResponse, error)
        }
    }
}
