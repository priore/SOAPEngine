//
//  Namespaces.swift
//  SOAPEngine
//
//  Created by Priore on 09/05/2020.
//  Copyright © 2012-2026 Priore.
//  Licensed under the Apache License 2.0. See LICENSE.md.
//

import Foundation

internal extension SOAPEngine.Constants
{
    /// Namespace declarations added to the request.
    struct Namespaces
    {
        /// `xop` namespace.
        static let MTOM: String = " xmlns:xop=\"http://www.w3.org/2004/08/xop/include\""
        /// PayPal namespaces.
        static let PayPal: String = " xmlns:paypal=\"urn:ebay:api:PayPalAPI\" xmlns:paypal1=\"urn:ebay:apis:eBLBaseComponents\""
        /// Namespace and identifier of a signed `Body`.
        static let xmlSig: String = " xmlns:wsu=\"http://docs.oasis-open.org/wss/2004/01/oasis-200401-wss-wssecurity-utility-1.0.xsd\" wsu:Id=\"body00\""
    }
}
