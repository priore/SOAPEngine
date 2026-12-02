//
//  String.swift
//  SOAPEngine
//
//  Created by Priore on 07/04/2018.
//  Copyright © 2012-2026 Priore.
//  Licensed under the Apache License 2.0. See LICENSE.md.
//

import Foundation
import CommonCrypto

internal extension String
{
    // MARK: - Static
    
    /// Return a new GUID without '-'.
    static var uuid: String
    {
        return UUID().uuidString.replacingOccurrences(of: "-", with: SOAPEngine.Constants.Strings.Empty).lowercased()
    }
    
    // MARK: - Properties
    
    /// Returns the URL object from currente string.
    var url: URL?
    {
        return URL(fileURLWithPath: self)
    }
           
    /// The address without its last component, for example the namespace of a **SOAPAction**.
    var httpPath: String
    {
        return NSString(string: self).deletingLastPathComponent.replacingOccurrences(of: ":/", with: "://")
    }
    
    /// Base64 of the UTF-8 text.
    var toBase64: String
    {
        guard let data = self.data(using: .utf8, allowLossyConversion: true) else {
            return SOAPEngine.Constants.Strings.Empty
        }
        
        return data.base64
    }
    
    /// SHA-1 of the UTF-8 text.
    var sha1: Data
    {
        guard let data = self.data(using: .utf8, allowLossyConversion: true) else {
            return Data()
        }
        
        return data.sha1
    }

    /// MD5 of the UTF-8 text.
    var md5: Data
    {
        guard let data = self.data(using: .utf8, allowLossyConversion: true) else {
            return Data()
        }
        
        return data.md5
    }
    
    /// Encoding named by the XML declaration inside the text, `.ascii` when none is recognized.
    var utfType: String.Encoding
    {
        let regEx = try? NSRegularExpression(pattern: "<\\?\\s?xml(.*?)\\?>", options: .caseInsensitive)
        if let match = regEx?.firstMatch(in: self, options: [], range: NSRange(location: 0, length: self.count)) {
            if match.range.location != NSNotFound {
                switch self[match.range] {
                    case let s where s.contains(string: "utf-8"):
                        return .utf8
                    case let s where s.contains(string: "iso-8859-1"):
                        return .isoLatin1
                    case let s where s.contains(string: "unicode-1-1"):
                        return .utf16
                    case let s where s.contains(string: "iso-10646-ucs-2"):
                        return .utf16
                    case let s where s.contains(string: "utf-16"):
                        return .utf16
                    case let s where s.contains(string: "utf-16be"):
                        return .utf16BigEndian
                    case let s where s.contains(string: "utf-16le"):
                        return .utf16LittleEndian
                    case let s where s.contains(string: "utf-32"):
                        return .utf32
                    case let s where s.contains(string: "utf-32be"):
                        return .utf32BigEndian
                    case let s where s.contains(string: "utf-32le"):
                        return .utf32LittleEndian
                    default:
                        break
                }
            }
        }
        
        return String.Encoding.ascii
    }
    
    /// The text after the first `:`, trimmed; for example the id of a `cid:` address.
    var conentType: String
    {
        return self.components(separatedBy: ":").dropFirst().joined(separator: ":").trimmingCharacters(in: CharacterSet.whitespaces)
    }
    
    // MARK: - Functions
    
    /// `true` when this text is `string`, ignoring case and accents.
    /// An empty or `nil` `string` gives `false`.
    func equal(_ string: String?) -> Bool
    {
        let other = empty(string)
        return !other.isEmpty && self.compare(other, options: [.literal, .caseInsensitive, .diacriticInsensitive]) == .orderedSame
    }
    
    /// `true` when the text contains `string`, ignoring case and accents.
    func contains(string: String?) -> Bool
    {
        return range(of: empty(string), options: [.literal, .caseInsensitive, .diacriticInsensitive]) != nil
    }
    
    /// Whether the text holds a line break or another control character, which no header may hold.
    var hasControlCharacter: Bool {
        return self.unicodeScalars.contains { $0.value < 0x20 || $0.value == 0x7F }
    }
    
    /// A **Content-ID** without the `<` and `>` around it, if it has them.
    var bareContentID: String {
        guard self.hasPrefix("<"), self.hasSuffix(">") else { return self }
        return String(self.dropFirst().dropLast())
    }
    
    /// replace occurrences of %0, %1, %2 etc with values.
    func format(_ args: Any?...) -> String
    {
        // one pass over the template: the inserted values are never scanned for placeholders
        var result = ""
        var rest = Substring(self)
        while let percent = rest.firstIndex(of: "%") {
            result += rest[..<percent]
            let next = rest.index(after: percent)
            if next < rest.endIndex, rest[next].isASCII, let index = rest[next].wholeNumberValue, args.indices.contains(index) {
                result += "\(empty(args[index]))"
                rest = rest[rest.index(after: next)...]
            } else {
                result += "%"
                rest = rest[next...]
            }
        }
        
        return result + rest
    }
    
    /// Escapes markup (`&` first) and carriage returns. Characters that XML forbids are not handled here:
    /// `checkXMLText` stops the request.
    func escapingXML(quotes: Bool = false) -> String
    {
        var ret = self.replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
            // a bare CR is turned into LF by the XML parser of the server; `.literal` also finds it inside CR LF
            .replacingOccurrences(of: "\r", with: "&#13;", options: .literal)
        if quotes {
            ret = ret.replacingOccurrences(of: "\"", with: "&quot;").replacingOccurrences(of: "'", with: "&apos;")
        }
        return ret
    }
    
    /// Appends an element with its attributes; nothing without a name. The value is written as given, not escaped.
    mutating func appendParam(name: String?, value: Any?, attributes: SOAPEngine.Attributes?)
    {
        guard let n = name else {
            return
        }
        
        let s_attr = attributes?.stringAttributes
        let xml = SOAPEngine.Constants.XML.elementWithAttributes.format(n, s_attr, value)
        self.append(xml)
    }

}

/// `value` when it is a text that is not blank, otherwise an empty text. Any value that is not a `String` gives an empty text.
internal func empty(_ value: Any? = nil) -> String
{
    if value == nil || value is NSNull {
        return SOAPEngine.Constants.Strings.Empty
    }

    guard let str = value as? String else {
        return SOAPEngine.Constants.Strings.Empty
    }
    
    if str.trimmingCharacters(in: .whitespacesAndNewlines).count == 0 {
        return SOAPEngine.Constants.Strings.Empty
    }
        
    return str
}

internal extension String
{
    /// Text of a range given by `NSRegularExpression`, in UTF-16 units.
    subscript(nsrange: NSRange) -> String
    {
        let start = utf16.index(utf16.startIndex, offsetBy: nsrange.location)
        let end = utf16.index(start, offsetBy: nsrange.length)
        return String(utf16[start..<end])!
    }
}
