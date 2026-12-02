//
//  Array.swift
//  SOAPEngine
//
//  Created by Priore on 15/04/2020.
//  Copyright © 2012-2026 Priore.
//  Licensed under the Apache License 2.0. See LICENSE.md.
//

import Foundation

internal extension Array
{
    /// Return XML from array content.
    func toXML(key: String?,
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

        if key != nil {
            // begin parent tag
            let s_attr = attributes?.stringAttributes
            let xml = SOAPEngine.Constants.XML.openElement.format(key, s_attr)
            ret.append(xml)
        }
        
        self.forEach {
            if let xml = arrayItemXML($0, subKeyName: subKeyName, xsiType: xsiType, cipher: cipher, write: { value, name in
                itemXML(value, key: name, subKeyName: nil, attributes: nil, xsiType: xsiType, replaceNillable: replaceNillable,
                        escapingHTML: escapingHTML, cipher: cipher, mimes: &mimes)
            }) {
                ret.append(xml)
            }
        }
        
        if key != nil {
            // end parent tag
            let xml = SOAPEngine.Constants.XML.closeElement.format(key)
            ret.append(xml)
        }

        return ret
    }
}

internal extension Array where Element == String
{
    /// Return content value from a string like _key=value_.
    func contentTypeValue(key: String) -> String?
    {
        let content = self.first(where: { $0.lowercased().hasPrefix(key) })
        return content?
            .components(separatedBy: "=")
            .dropFirst()
            .joined(separator: "=")
            .replacingOccurrences(of: "\"", with: SOAPEngine.Constants.Strings.Empty)
    }
}
