//
//  Dictionary.swift
//  SOAPEngine
//
//  Created by Priore on 07/04/2018.
//  Copyright © 2012-2026 Priore.
//  Licensed under the Apache License 2.0. See LICENSE.md.
//

import Foundation

extension Dictionary
{
    // MARK: - Properties

    /// The values only, in no particular order.
    internal var array: SOAPEngine.Array
    {
        return self.values.map { $0 }
    }
    
    /// Returns a JSON data from dictionary.
    internal var data: Data?
    {
        return try? JSONSerialization.data(withJSONObject: self, options: [])
    }

    /// Returns a string like _key=value_ from dictionary.
    internal var stringAttributes: String
    {
        var attr = SOAPEngine.Constants.Strings.Empty
        // sorted: the order of a dictionary changes from run to run
        self.keys.sorted(by: { "\($0)" < "\($1)" }).forEach { (key) in
            if let value = self[key] {
                checkXMLName("\(key)")
                checkXMLText("\(value)")
                // tab and line feed too: the XML parser turns them into spaces inside an attribute
                let text = "\(value)".escapingXML(quotes: true)
                    .replacingOccurrences(of: "\n", with: "&#10;", options: .literal)
                    .replacingOccurrences(of: "\t", with: "&#9;", options: .literal)
                attr += " \(key)=\"\(text)\""
            }
        }
        
        return attr
    }

    /// Returns an element from key without case sensitivity.
    internal func key(_ key: String) -> Element?
    {
        return self.first(where: { empty($0.key).lowercased() == key.lowercased() })
    }

    // MARK: - Functions
    
    /**
        Returns value of specific key path. Keys are compared without case sensitivity.

        Example :

            let result: [String: Any] = ["User": ["Name": "Anna"]]
            let name = result.keyPath("user.name") as Any? // "Anna"

        - Parameter keyPath: key path separated by dots
        - Returns: Any value, `nil` when a key is missing.
     */
    public func keyPath(_ keyPath: String) -> Any?
    {
        let array = keyPath.components(separatedBy: ".")
        return value(keys: array, dictionary: self)
    }

    /**
        Returns value of specific key path as the requested type. Keys are compared without case sensitivity.

        Example :

            let name: String? = result.keyPath("user.name")

        - Parameter keyPath: key path separated by dots.
        - Returns: specific type value, `nil` when a key is missing or the value has another type.
     */
    public func keyPath<T>(_ keyPath: String) -> T?
    {
        let array = keyPath.components(separatedBy: SOAPEngine.Constants.Strings.dot)
        return value(keys: array, dictionary: self) as? T
    }
        
    /// Walks the dictionary one key at a time.
    private func value(keys: [String], dictionary: Any?) -> Any? {
        guard let dict = dictionary as? [String: Any],  !keys.isEmpty else {
            return nil
        }
        
        if keys.count == 1 {
            return dict.key(keys.first!)?.value
        }
        
        let a_keys = Array(keys.suffix(keys.count - 1))
        return value(keys: a_keys, dictionary: dict.key(keys.first!)?.value)
    }
}

extension SOAPEngine.Dictionary
{
    /**
        Returns a dictionary structure that support value and attributes for SOAPEngine parameters.

        Usually used to facilitate the creation of xml parameters that also require values ​​for attributes.

        Example :

            soap.setParam(SOAPEngine.Dictionary(forKey: "price", value: 10, attributes: ["currency": "EUR"]), forKey: "item")

        - Parameters:
            - key: specific key (xml tag).
            - value: value for key.
            - attributes: attributes of key.
     */
    public init(forKey key: String, value: Any?, attributes: SOAPEngine.Attributes?)
    {
        self.init()
        self[key] = SOAPEngine.ValueAttributes(value: value, attributes: attributes)
    }
    
    /// Returns the SOAP operation name from a WSDL structure.
    internal func WSDLSOAPAction(operationName: String?) -> String? {
        if let operation = self["operation"], operationName != nil {
            if let d_op = operation as? SOAPEngine.Dictionary {
                // operation is an dictionary
                let soapAction: String? = d_op.keyPath("attributes.soapAction")
                if empty(soapAction).count == 0 {
                    return d_op.WSDLSOAPAction(operationName: operationName!)
                }

                return soapAction
            }
            else if let a_op = operation as? SOAPEngine.Array {
                // operation is an array
                for op in a_op.compactMap({ $0 as? SOAPEngine.Dictionary }) {
                    if let name: String? = op.keyPath("attributes.name"), name == operationName {
                        return op.keyPath("operation.attributes.soapAction")
                    }
                }
            }
        }
        
        return nil
    }
    
    /// Return XML from dictionary content.
    internal func toXML(cipher: AESCipher?, mimes: inout [MIME]) -> String
    {
        return toXML(key: nil,
                     subKeyName: nil,
                     xsiType: false,
                     replaceNillable: false,
                     escapingHTML: false,
                     attributes: nil,
                     cipher: cipher,
                     mimes: &mimes)
    }

    /**
        Return XML from dictionary content, with the keys as tags, in sorted order. A dictionary made of exactly the keys of
        a value and of its attributes is written as one tag with those attributes.
     */
    internal func toXML(key: String?,
                       subKeyName: String?,
                       xsiType: Bool,
                       replaceNillable: Bool,
                       escapingHTML: Bool,
                       attributes: SOAPEngine.Attributes?,
                       cipher: AESCipher?,
                       mimes: inout [MIME]) -> String
    {
        checkXMLName(key)
        var ret: String = SOAPEngine.Constants.Strings.Empty
        
        let keys = self.keys
        if keys.count == 2, keys.contains(SOAPEngine.Constants.Strings.value), keys.contains(SOAPEngine.Constants.Strings.attributes) {
            let value = self[SOAPEngine.Constants.Strings.value]
            let attrs = self[SOAPEngine.Constants.Strings.attributes] as? SOAPEngine.Attributes
            if let v = value, let xml = itemXML(v, key: key, subKeyName: subKeyName, attributes: attrs, xsiType: xsiType,
                                                replaceNillable: replaceNillable, escapingHTML: escapingHTML, cipher: cipher, mimes: &mimes) {
                ret.append(xml)
            }
            else if replaceNillable {
                let xml = SOAPEngine.Constants.XML.elementNillable.format(key, attrs?.stringAttributes)
                ret.append(xml)
            }
        }
        else {
            
            if key != nil {
                // begin parent tag
                let s_attr = attributes?.stringAttributes
                let xml = SOAPEngine.Constants.XML.openElement.format(key, s_attr)
                ret.append(xml)
            }
            
            keys.sorted(by: { "\($0)" < "\($1)" }).forEach {
                if let v = self[$0], let xml = itemXML(v, key: "\($0)", subKeyName: subKeyName, attributes: nil, xsiType: xsiType,
                                                       replaceNillable: replaceNillable, escapingHTML: escapingHTML, cipher: cipher, mimes: &mimes) {
                    ret.append(xml)
                }
                else if replaceNillable {
                    let xml = SOAPEngine.Constants.XML.elementNillable.format($0, nil)
                    ret.append(xml)
                }
            }
            
            if key != nil {
                // end parent tag
                let xml = SOAPEngine.Constants.XML.closeElement.format(key)
                ret.append(xml)
            }
        }
        
        return ret
    }
}

