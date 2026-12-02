//
//  XMLElement.swift
//  SOAPEngine
//
//  Created by Priore on 15/04/2020.
//  Copyright © 2012-2026 Priore.
//  Licensed under the Apache License 2.0. See LICENSE.md.
//

import Foundation
// the packages stay out of the interface of the module
#if compiler(>=6.0)
internal import Fuzi
internal import HTMLSpecialCharacters
#else
@_implementationOnly import Fuzi
@_implementationOnly import HTMLSpecialCharacters
#endif

// Foundation declares the same names on macOS: the ones of the module win over both
/// Document of the Fuzi parser.
internal typealias XMLDocument = Fuzi.XMLDocument
/// Element of the Fuzi parser.
internal typealias XMLElement = Fuzi.XMLElement

internal extension XMLDocument
{
    /// Reads a document from its bytes. `XMLDocument(data:)` of Fuzi uses the pointer after the closure that gives it
    /// has returned: with up to 14 bytes, which a `Data` keeps inside itself, it then reads something else.
    static func read(_ data: Data, maximumAttributes: Int) throws -> XMLDocument
    {
        try XMLLimits.check(data, maximumAttributes: maximumAttributes)

        // an empty buffer has no address to give to the parser, which counts the bytes with an Int32
        if data.isEmpty || data.count > Int(Int32.max) {
            throw XMLError.invalidData
        }
        return try data.withUnsafeBytes { bytes in
            try bytes.withMemoryRebound(to: Int8.self) { try XMLDocument(buffer: $0) }
        }
    }
}

/// What a document must satisfy before libxml2 reads it: it checks the attributes of an element against one another,
/// so its time grows with the square of their number. It does so before anything can be verified.
enum XMLLimits
{
    /// A document type without an internal subset, the only one accepted.
    private static let plainDoctype: NSRegularExpression = {
        let literal = "(\"[^\"<>\\[\\]]*\"|'[^'<>\\[\\]]*')"
        let space = "[ \\t\\r\\n]"
        return try! NSRegularExpression(pattern: "^<!DOCTYPE\(space)+[A-Za-z_:][A-Za-z0-9_.:-]*(\(space)+(SYSTEM|PUBLIC\(space)+\(literal))\(space)+\(literal))?\(space)*>$")
    }()

    /// An XML declaration written as the specification says, the only one accepted: the second group is its encoding.
    private static let plainDeclaration: NSRegularExpression = {
        let space = "[ \\t\\r\\n]"
        let equals = "\(space)*=\(space)*"
        let quoted = { (value: String) in "(?:\"\(value)\"|'\(value)')" }
        return try! NSRegularExpression(pattern: "^<\\?xml\(space)+version\(equals)\(quoted("1\\.[0-9]+"))"
            + "(\(space)+encoding\(equals)(\"[A-Za-z][A-Za-z0-9._-]*\"|'[A-Za-z][A-Za-z0-9._-]*'))?"
            + "(\(space)+standalone\(equals)\(quoted("(?:yes|no)")))?\(space)*\\?>$")
    }()

    /// Encodings whose markup is that of ASCII, by their exact names.
    private static let compatible: Set<String> = {
        var names: Set<String> = ["utf-8", "utf8", "us-ascii", "ascii", "shift_jis", "shift-jis", "euc-jp", "euc-kr", "euc-cn",
                                  "gb2312", "gbk", "gb18030", "big5", "koi8-r", "koi8-u"]
        for number in 1...16 { names.formUnion(["iso-8859-\(number)", "iso8859-\(number)"]) }
        for number in 1...10 { names.insert("latin\(number)") }
        for number in 1250...1258 { names.formUnion(["windows-\(number)", "cp\(number)"]) }
        return names
    }()

    /// The error of a document that is not parsed.
    private static func refusal(_ reason: String) -> NSError
    {
        return NSError(domain: SOAPEngine.Constants.Strings.SOAPDomain, code: NSURLErrorCannotParseResponse,
                       userInfo: [NSLocalizedDescriptionKey: "The XML is refused: \(reason) (see maximumAttributes)."])
    }

    /// One pass over the bytes, whose time grows with their number only. `maximumAttributes` 0 or less checks nothing.
    ///
    /// - Throws: when a start tag has more attributes, namespace declarations included, or when what is checked
    ///   could differ from what is parsed: an internal DTD subset, or an encoding whose markup is not that of ASCII.
    static func check(_ data: Data, maximumAttributes: Int) throws
    {
        if maximumAttributes <= 0 { return }
        let text = try ascii(data)
        try text.withUnsafeBytes { (bytes: UnsafeRawBufferPointer) in
            try scan(bytes, maximumAttributes: maximumAttributes)
        }
    }

    /// As `check`, for text that is parsed inside a document already read. libxml2 then reads it with the encoding of
    /// that document, which must be UTF-8: no encoding is looked for here, and the bytes must be that UTF-8.
    static func checkFragment(_ data: Data, maximumAttributes: Int) throws
    {
        if maximumAttributes <= 0 { return }
        let marks: [[UInt8]] = [[0xEF, 0xBB, 0xBF], [0xFE, 0xFF], [0xFF, 0xFE]]
        if marks.contains(where: { data.starts(with: $0) }) || data.contains(0) || String(data: data, encoding: .utf8) == nil {
            throw refusal("a part of it is not plain UTF-8 text")
        }
        try data.withUnsafeBytes { (bytes: UnsafeRawBufferPointer) in
            try scan(bytes, maximumAttributes: maximumAttributes)
        }
    }

    /// The document with its markup in single ASCII bytes, as libxml2 detects its encoding.
    private static func ascii(_ data: Data) throws -> Data
    {
        let head = Array(data.prefix(4))
        func begins(_ bytes: [UInt8]) -> Bool { return head.starts(with: bytes) }
        // UCS-4, in any order of its bytes, and EBCDIC
        if begins([0, 0, 0, 0x3C]) || begins([0x3C, 0, 0, 0]) || begins([0, 0, 0x3C, 0]) || begins([0, 0x3C, 0, 0])
            || begins([0, 0, 0xFE, 0xFF]) || begins([0xFF, 0xFE, 0, 0]) || begins([0x4C, 0x6F, 0xA7, 0x94]) {
            throw refusal("its encoding is not supported")
        }
        let bigEndian = begins([0xFE, 0xFF]) || begins([0, 0x3C, 0, 0x3F])
        if bigEndian || begins([0xFF, 0xFE]) || begins([0x3C, 0, 0x3F, 0]) {
            let skip = begins([0xFE, 0xFF]) || begins([0xFF, 0xFE]) ? 2 : 0
            guard let string = String(data: data.dropFirst(skip), encoding: bigEndian ? .utf16BigEndian : .utf16LittleEndian) else {
                throw refusal("its UTF-16 text is not valid")
            }
            let converted = Data(string.utf8)
            // another name, the one of the other order of the bytes too, makes libxml2 change its decoder midway
            let order = bigEndian ? "utf-16be" : "utf-16le"
            try checkDeclaration(converted) { $0 == "utf-16" || $0 == "utf16" || $0 == order }
            return converted
        }
        // another encoding that is not seen here
        if head.contains(0) { throw refusal("its encoding is not supported") }
        try checkDeclaration(begins([0xEF, 0xBB, 0xBF]) ? Data(data.dropFirst(3)) : data) { name in
            // libxml2 reports a UTF-16 label on single bytes and keeps reading them as they are: .NET writes it
            name == "utf-16" || name == "utf16" || compatible.contains(name)
        }
        return data
    }

    /// Refuses an XML declaration that is not in the standard form or names an encoding that `accepts` rejects.
    private static func checkDeclaration(_ data: Data, accepts: (String) -> Bool) throws
    {
        // `<?xml-stylesheet` and the like declare nothing
        guard data.starts(with: Data("<?xml".utf8)), data.count > 5,
              [0x20, 0x09, 0x0A, 0x0D].contains(data[data.startIndex + 5]) else { return }
        let start = String(decoding: data.prefix(1024), as: UTF8.self)
        guard let end = start.range(of: "?>") else { throw refusal("its XML declaration does not end") }
        let declaration = String(start[..<end.upperBound])
        guard let match = plainDeclaration.firstMatch(in: declaration, options: [], range: NSRange(declaration.startIndex..., in: declaration)) else {
            throw refusal("its XML declaration is not valid")
        }
        guard let name = Range(match.range(at: 2), in: declaration) else { return }
        if !accepts(declaration[name].dropFirst().dropLast().lowercased()) {
            throw refusal("its declared encoding is not supported")
        }
    }

    /// Walks the bytes once, counting the attributes of each start tag and refusing document types that are not plain.
    private static func scan(_ bytes: UnsafeRawBufferPointer, maximumAttributes: Int) throws
    {
        let less = UInt8(ascii: "<"), more = UInt8(ascii: ">"), equals = UInt8(ascii: "=")
        let double = UInt8(ascii: "\""), single = UInt8(ascii: "'")
        let doctype = Array("<!DOCTYPE".utf8)
        var index = 0
        // nothing is ever skipped: comments, CDATA or a DTD read in another way than the parser's could hide a tag
        while index < bytes.count {
            guard bytes[index] == less, index + 1 < bytes.count else {
                index += 1
                continue
            }
            let next = bytes[index + 1]
            // wherever it is: a subset could declare entities that hold elements, or default attributes
            if next == UInt8(ascii: "!"), bytes[index...].starts(with: doctype) {
                // a plain one ends at the first `>`: each byte is looked at here once at most
                var end = index + 1
                while end < bytes.count, end - index < 1024, bytes[end] != more, bytes[end] != less { end += 1 }
                let text = end < bytes.count && bytes[end] == more
                    ? String(decoding: UnsafeRawBufferPointer(rebasing: bytes[index...end]), as: UTF8.self) : ""
                if plainDoctype.firstMatch(in: text, options: [], range: NSRange(text.startIndex..., in: text)) == nil {
                    throw refusal("it has a document type other than a plain one, such as one with an internal subset")
                }
            }
            index += 1
            // a start tag: not `</`, `<!` or `<?`
            let isName = next >= 0x80 || next == UInt8(ascii: "_") || next == UInt8(ascii: ":")
                || (next | 0x20 >= UInt8(ascii: "a") && next | 0x20 <= UInt8(ascii: "z"))
            if !isName { continue }
            var count = 0, quote: UInt8 = 0, last: UInt8 = 0
            while index < bytes.count {
                let byte = bytes[index]
                // never inside a tag, not even in a value: what follows is checked on its own
                if byte == less { break }
                if quote != 0 {
                    if byte == quote { quote = 0 }
                } else if byte == more {
                    break
                } else if byte == equals {
                    count += 1
                    if count > maximumAttributes {
                        throw refusal("an element has more than \(maximumAttributes) attributes")
                    }
                } else if (byte == double || byte == single) && last == equals {
                    quote = byte
                }
                if byte != 0x20 && byte != 0x09 && byte != 0x0A && byte != 0x0D { last = byte }
                index += 1
            }
        }
    }
}

internal extension XMLElement
{
    /// Decode the XMLElement in to a dictionary with key/value.
    ///
    /// `didReadValue` receives each value that is stored, in document order, without its attributes, and the element
    /// that holds it.
    func toDictionary(retrievesAttributes: Bool, cipher: AESCipher?, parent: inout SOAPEngine.Dictionary?,
                      didReadValue: ((_ value: Any, _ element: XMLElement) -> Void)? = nil, _ includeTag: ((_ id: String) -> SOAPEngine.Dictionary?)? = nil)
    {
        guard var parentDict = parent else {
            return
        }
        // the dictionary and its arrays have one owner here: shared, every sibling would copy them whole
        parent = nil
        defer { parent = parentDict }
        
        // the text of a value: decrypted when `encryptionPassword` is set
        func clear(_ text: String) -> String { return cipher?.decrypt(text) ?? text.unescapeHTML }

        let tagName = empty(self.tag)
        let content = self.stringValue
        var attributes = self.attributes

        // **MTOM**: the part that an `Include` stands for. Its address then leaves the attributes
        func includedPart() -> SOAPEngine.Dictionary?
        {
            guard tagName.equal("include"),
                  let href = self.attr(SOAPEngine.Constants.Strings.href),
                  let part = includeTag?(href.conentType) else {
                return nil
            }
            attributes.removeValue(forKey: SOAPEngine.Constants.Strings.href)
            return part
        }

        // check if an equal key already exists
        if parentDict.keys.contains(tagName)
        {
            var array: SOAPEngine.Array? = nil
            let isString: Bool
            do {
                let elem = parentDict[tagName]
                isString = elem is String
                if let arr = elem as? SOAPEngine.Array {
                    // it's already an array, so I use this
                    array = arr
                }
                else if let dic = elem as? SOAPEngine.Dictionary {
                    // it's a dictionary, so I create an array of dictionary
                    array = [dic]
                }
                else if let str = elem as? String {
                    // it's a string, so I create an array of string
                    array = [str]
                }
            }
            // every branch below puts the array back, after appending to it
            if array != nil {
                parentDict[tagName] = SOAPEngine.Constants.Strings.Empty
            }
            
            // if there are sub elements
            if self.children.count > 0 {
                var parentChild: SOAPEngine.Dictionary? = [:]
                for obj in self.children {
                    // add them to a new dictionary
                    obj.toDictionary(retrievesAttributes: retrievesAttributes, cipher: cipher, parent: &parentChild,
                                     didReadValue: didReadValue, includeTag)
                }
                
                // also recovers the attributes
                if tagName.count > 0, retrievesAttributes {
                    parentChild![SOAPEngine.Constants.Strings.attributes] = attributes
                }
                
                if array != nil {
                    array!.append(parentChild!)
                    // replaces the element with the newly created array
                    // also containing the previous element
                    parentDict[tagName] = array
                }
            }
            else if array != nil, let part = includedPart() {
                if let object = self.valueWithAttributes(attributes, part, retrievesAttributes) {
                    didReadValue?(part, self)
                    // appended in place: a second owner of the array would copy it whole for every sibling
                    array?.append(object)
                    parentDict[tagName] = array
                }
            }
            else if isString {
                if array != nil {
                    // convert any unicode \\Uxxxx and special characters HTML &xxx;
                    let value = clear(content)
                    // adds the result to the array
                    if let object = self.valueWithAttributes(attributes, value, retrievesAttributes) {
                        didReadValue?(value, self)
                        array!.append(object)
                        // replaces the element with the newly created array
                        // also containing the previous element
                        parentDict[tagName] = array
                    }
                }
            }
            else if array != nil {
                if array!.first is String {
                    // convert any unicode \\Uxxxx and special characters HTML &xxx;
                    let value = clear(content)
                    // adds the result to the array
                    if let object = self.valueWithAttributes(attributes, value, retrievesAttributes) {
                        didReadValue?(value, self)
                        array!.append(object)
                        // replaces the element with the newly created array
                        // also containing the previous element
                        parentDict[tagName] = array
                    }
                } else if array!.first is Data {
                    // adds the result to the array
                    let value = cipher?.decrypt(content) ?? content
                    if let object = self.valueWithAttributes(attributes, value, retrievesAttributes) {
                        didReadValue?(value, self)
                        array!.append(object)
                        // replaces the element with the newly created array
                        // also containing the previous element
                        parentDict[tagName] = array
                    }
                }
                else {
                    let value = cipher?.decrypt(content) ?? content
                    if let object = self.valueWithAttributes(attributes, value, retrievesAttributes) {
                        didReadValue?(value, self)
                        // if other, create a dictionary for the single entry
                        // after values with their attributes the next one has the same shape
                        let first = array!.first as? SOAPEngine.Dictionary
                        let isPair = retrievesAttributes && first?.count == 2
                            && first?[SOAPEngine.Constants.Strings.value] != nil && first?[SOAPEngine.Constants.Strings.attributes] != nil
                        array!.append(isPair ? object : [tagName: object])
                        // replaces the element with the newly created array
                        // also containing the previous element
                        parentDict[tagName] = array
                    }
                }
            }
        } else if self.children.count > 0 {
            // the element does not exist, check if there are sub elements
            if self.children.first?.tag == nil {
                let text = self.children.first?.stringValue
                let value = text.map { cipher?.decrypt($0) ?? $0 }
                if let read = value { didReadValue?(read, self) }
                if let object = self.valueWithAttributes(attributes, value, retrievesAttributes) {
                    let dict: SOAPEngine.Dictionary = [tagName: object]
                    parentDict.merge(dict) { (_, new) in new }
                }
            }
            else {
                var parentChild: SOAPEngine.Dictionary? = [:]
                for obj in self.children {
                    obj.toDictionary(retrievesAttributes: retrievesAttributes, cipher: cipher, parent: &parentChild,
                                     didReadValue: didReadValue, includeTag)
                }
                
                if tagName.count > 0 {
                    if retrievesAttributes {
                        var dict: SOAPEngine.Dictionary = [:]
                        dict[SOAPEngine.Constants.Strings.attributes] = attributes
                        dict.merge(parentChild!) { (_, new) in new }
                        parentDict[tagName] = dict
                    }
                    else {
                        // replaces the father with subelements
                        parentDict[tagName] = parentChild!
                    }
                }
            }
        } else {
            // adds as it is
            // convert any unicode \\Uxxxx and special characters HTML &xxx;
            var value: Any? = clear(content)

            if let part = includedPart() {
                value = part
            }
            
            if let read = value { didReadValue?(read, self) }
            
            // adds the result to the dictionary
            if let object = self.valueWithAttributes(attributes, value, retrievesAttributes) {
                parentDict[tagName] = object
            }
        }
    }
    
    /// Whether the element is the **Header** of the message, or is inside it.
    var isInSOAPHeader: Bool
    {
        var current: XMLElement? = self
        while let element = current {
            let up = element.parent
            // a `Header` of the application, deeper in the Body, is not the one of the envelope
            // the envelope is the root: an `Envelope` of the application, deeper down, is not the one of the message
            if element.tag?.lowercased() == "header", up?.tag?.lowercased() == "envelope", up?.parent?.tag == nil {
                return true
            }
            current = up
        }
        return false
    }
    
    /// Decode the value + attributes in to a dictionary with key/value.
    private func valueWithAttributes(_ attributes: SOAPEngine.Attributes?, _ value: Any?, _ retrievesAttributes: Bool) -> Any?
    {
        if retrievesAttributes {
            var dict: SOAPEngine.Dictionary = [:]
            dict[SOAPEngine.Constants.Strings.value] = value
            dict[SOAPEngine.Constants.Strings.attributes] = attributes ?? [:]
            return dict
        }
        
        return value ?? SOAPEngine.Constants.Strings.Empty
    }

}
