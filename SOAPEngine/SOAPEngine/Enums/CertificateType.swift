//
//  Certificate.swift
//  SOAPEngine
//
//  Created by Priore on 24/04/2020.
//  Copyright © 2012-2026 Priore.
//  Licensed under the Apache License 2.0. See LICENSE.md.
//

import Foundation

@objc public extension SOAPEngine
{
    /**
        Types of certificates for SOAP authorization.

        Example :

            let pin = SOAPEngine.Certificate(fileName: "server.cer", type: .pinning)
     */
    @objc enum CertificateType : Int
    {
        /// No certificate required for server communications or use a **p12** certificate if required.
        case `default`
        /// Certificate type for pinning mode server communications, support **CER** or **DER** certificate.
        case pinning
        /// Certificate type for encrypt xml data.
        case encryption
        /// Certificate type for sign the xml.
        case sign
        /// Combine sign and encryption with one single certificate.
        case signAndEncryption
        /// Certificate of the server (**CER**, DER) that only verifies the replies to requests signed with `.sign`.
        case verification
    }
}
