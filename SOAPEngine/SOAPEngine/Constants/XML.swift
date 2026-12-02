//
//  XML.swift
//  SOAPEngine
//
//  Created by Priore on 09/05/2020.
//  Copyright © 2012-2026 Priore.
//  Licensed under the Apache License 2.0. See LICENSE.md.
//

import Foundation

internal extension SOAPEngine.Constants
{
    /// Templates of XML elements.
    struct XML
    {
        // %0 character set (utf-8 etc.)
        /// XML declaration.
        static let version = "<?xml version=\"1.0\" encoding=\"%0\"?>"
        
        // %0 SOAP Action
        // %1 params
        /// Request element of a PayPal operation.
        static let paypalRequest: String = "<paypal:%0Request>%1</paypal:%0Request>"

        // %0 XML tag name
        // %1 attributes
        /// Opening tag.
        static let openElement: String = "<%0%1>"
        
        // %0 XML tag name
        /// Closing tag.
        static let closeElement: String = "</%0>"

        // %0 XML tag name
        // %1 attributes
        // %2 value
        /// Element with its value.
        static let elementWithAttributes: String = "<%0%1>%2</%0>"

        // %0 XML tag name
        // %1 attributes
        /// Empty element marked as nil.
        static let elementNillable: String = "<%0%1 xsi:nil=\"true\" />"

        /// Name of the attribute of the data type.
        static let xsiType: String = "xsi:type"
    }
}
