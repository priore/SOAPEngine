//
//  SOAPEngine.Version.swift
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
        SOAP versions, set with `version` of the engine.

        Example :

            soap.version = .version_1_2
     */
    @objc enum Version : Int
    {
        /// SOAP version 1.1.
        case version_1_1
        /// SOAP version 1.2.
        case version_1_2
        /// SOAP version 1.1 WCF .svc only in basicHttpBinding.
        case version_wcf_1_1
        /// REST XML implementation.
        case rest
    }

}
