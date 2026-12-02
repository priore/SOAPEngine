//
//  Certificate.swift
//  SOAPEngine
//
//  Created by Priore on 10/05/2020.
//  Copyright © 2012-2026 Priore.
//  Licensed under the Apache License 2.0. See LICENSE.md.
//

import Foundation

@objc public extension SOAPEngine
{
    /**
        Certificate object for certificates properties, used in `certificates` of the engine.

        Example :

            soap.certificates = [SOAPEngine.Certificate(fileName: "client.p12", password: "secret", type: .sign),
                                 SOAPEngine.Certificate(fileName: "server.cer", type: .verification)]
     */
    @objc class Certificate: NSObject
    {
        /// Local cerficate file: a name in the main bundle, or a full path. Example : `"client.p12"`.
        @objc public var fileName: String?
        /// Password to open the certificate, if necessary. Example : `"secret"`.
        @objc public var password: String?
        /// Certificate type. Default `.default`.
        @objc public var type: SOAPEngine.CertificateType = .default
        
        /**
            Sets certificate type.
         
            - Parameters:
                - fileName: Certificate file name.
                - type: Certificate type.
            - Returns: Current instance of object.
         */
        @objc public convenience init(fileName: String, type: SOAPEngine.CertificateType = .default)
        {
            self.init()
            
            self.fileName = fileName
            self.type = type
        }
    
        /**
            Sets certificate type.
         
            - Parameters:
                - fileName: Certificate file name.
                - password: Certificate password.
                - type: Certificate type.
            - Returns: Current instance of object.
         */
        @objc public convenience init(fileName: String, password: String, type: SOAPEngine.CertificateType = .default)
        {
            self.init(fileName: fileName, type: type)
            self.password = password
        }
        
        /// What a call keeps: a later change of this object does not reach it.
        internal func snapshot() -> SOAPEngine.Certificate
        {
            let ret = SOAPEngine.Certificate()
            ret.fileName = self.fileName
            ret.password = self.password
            ret.type = self.type
            return ret
        }
    }
}
