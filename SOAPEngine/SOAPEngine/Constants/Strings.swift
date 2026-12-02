//
//  Strings.swift
//  SOAPEngine
//
//  Created by Priore on 24/04/2020.
//  Copyright © 2012-2026 Priore.
//  Licensed under the Apache License 2.0. See LICENSE.md.
//

import Foundation

internal extension SOAPEngine
{
    /// Constants of the library, one group for each file of `Constants/`.
    struct Constants
    {
        /// Tokens, tags, keys and patterns.
        struct Strings
        {
            /// Empty text.
            static let Empty: String = ""
            
            /// Dot: separator of key paths, and the xPath of the current node.
            static let dot: String = "."
            /// Tag of a value without a key, and the default of `defaultTagName`.
            static let defaultTagName: String = "input"
            /// Tag and `xsi:type` of a text.
            static let string: String = "string"
            /// Tag and `xsi:type` of binary data.
            static let base64Binary: String = "base64Binary"
            
            /// Domain of the errors of the library, prefix of its log messages and default User-Agent.
            static let SOAPDomain: String = "SOAPEngine"
            /// Name of the HTTP header, and label in `description`.
            static let SOAPAction: String = "SOAPAction"
            
            /// xPath of the whole message: `Header` and `Body`.
            static let xPath: String = "/*/*"
            /// The elements of the result, the default level of the response as in 1.x.
            static let resultXPath: String = "/*/*/*/*/*"
            
            /// Suffix of the address of a service description.
            static let wsdl: String = "?wsdl"
            /// Name of the HTTP header of the authorization.
            static let authorization: String = "Authorization"
            /// Digest quality of protection `auth`.
            static let auth: String = "auth"
            /// Scheme of **Basic** authentication.
            static let basic: String = "Basic"
            
            /// Attribute of the `Include` tag of MTOM.
            static let href: String = "href"
            /// Key of the type of a MIME part.
            static let type: String = "type"
            /// Key of the transfer encoding of a MIME part.
            static let encoding: String = "encoding"
            /// Key of the disposition of a MIME part.
            static let disposition: String = "disposition"
            /// Key of the attributes of an element in a dictionary.
            static let attributes: String = "attributes"
            /// Key of the value of an element that has attributes.
            static let value: String = "value"
            
            /// Pattern of a CDATA block.
            static let regexCDATA: String = "<!\\[CDATA\\[.*?\\]\\]>"
            /// First characters of an XML name (XML 1.0, fifth edition).
            private static let nameStart: String = "_:A-Za-z\\x{C0}-\\x{D6}\\x{D8}-\\x{F6}\\x{F8}-\\x{2FF}\\x{370}-\\x{37D}\\x{37F}-\\x{1FFF}\\x{200C}\\x{200D}\\x{2070}-\\x{218F}\\x{2C00}-\\x{2FEF}\\x{3001}-\\x{D7FF}\\x{F900}-\\x{FDCF}\\x{FDF0}-\\x{FFFD}\\x{10000}-\\x{EFFFF}"
            /// XML name. `\z`, not `$`: `$` would accept a line terminator at the end.
            static let regexXMLName: String = "\\A[\(nameStart)][\(nameStart).0-9\\x{B7}\\x{300}-\\x{36F}\\x{203F}\\x{2040}\\-]*\\z"
        }
    }
}
