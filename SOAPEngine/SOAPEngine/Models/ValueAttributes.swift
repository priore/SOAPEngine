//
//  ValueAttributes.swift
//  SOAPEngine
//
//  Created by Priore on 26/04/2020.
//  Copyright © 2012-2026 Priore.
//  Licensed under the Apache License 2.0. See LICENSE.md.
//

import Foundation

@objc public extension SOAPEngine
{
    /**
        A value of an XML tag together with the attributes of that tag.

        Use it for an item, as a value of a dictionary or of an array, that needs attributes of its own.

        Example :

            let price = SOAPEngine.ValueAttributes(value: 10, attributes: ["currency": "EUR"])
            soap.setParam(["price": price], forKey: "item")
     */
    @objc class ValueAttributes: NSObject
    {
        /// Content of the tag: a simple value, a dictionary, an array or an object. Example : `10`.
        @objc public var value: Any?
        /// Attributes of the tag. Example : `["currency": "EUR"]`.
        @objc public var attributes: SOAPEngine.Attributes?
        
        /**
            Creates a value with its tag attributes.

            - Parameters:
                - value: content of the tag.
                - attributes: attributes of the tag.
         */
        @objc public init(value: Any?, attributes: SOAPEngine.Attributes?) {
            self.value = value
            self.attributes = attributes
        }
    }

}
