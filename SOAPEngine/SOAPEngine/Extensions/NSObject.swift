//
//  NSObject.swift
//  SOAPEngine
//
//  Created by Priore on 15/04/2020.
//  Copyright © 2012-2026 Priore.
//  Licensed under the Apache License 2.0. See LICENSE.md.
//

#if os(iOS) || os(tvOS) || os(watchOS)
import UIKit
#elseif os(OSX)
import AppKit
#endif

import Foundation

internal extension NSObject
{
    /// Return XML from a generic object type.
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
        var attr = attributes ?? (xsiType ? SOAPEngine.Attributes() : nil)
        
        if self is NSNull {
            // NSNull
            let xml = SOAPEngine.Constants.XML.elementNillable.format(key, attr?.stringAttributes)
            ret.append(xml)
        }
        else if let pair = self as? SOAPEngine.ValueAttributes {
            // a value with the attributes of its element
            if let value = pair.value,
               let xml = itemXML(value, key: key, subKeyName: subKeyName, attributes: pair.attributes ?? attributes, xsiType: xsiType,
                                 replaceNillable: replaceNillable, escapingHTML: escapingHTML, cipher: cipher, mimes: &mimes) {
                ret.append(xml)
            }
            else if replaceNillable {
                ret.append(SOAPEngine.Constants.XML.elementNillable.format(key, pair.attributes?.stringAttributes))
            }
        }
        else if let value = self as? String, let cipher = cipher {
            // encrypted String: base64 needs no escaping
            if xsiType { attr?[SOAPEngine.Constants.XML.xsiType] = SOAPEngine.Constants.Strings.string }
            ret.appendParam(name: key ?? SOAPEngine.Constants.Strings.string, value: cipher.encrypt(Data(value.utf8)), attributes: attr)
        }
        else if var value = self as? String {
            // String
            value = escapingOutsideCDATA(value, quotes: escapingHTML)
            
            if xsiType { attr?[SOAPEngine.Constants.XML.xsiType] = SOAPEngine.Constants.Strings.string }
            ret.appendParam(name: key ?? SOAPEngine.Constants.Strings.string, value: value, attributes: attr)
        }
        else if let data = self as? Data {
            // Data
            if xsiType { attr?[SOAPEngine.Constants.XML.xsiType] = SOAPEngine.Constants.Strings.base64Binary }
            ret.appendParam(name: key ?? SOAPEngine.Constants.Strings.base64Binary, value: cipher?.encrypt(data) ?? data.base64, attributes: attr)
        }
        else if let date = self as? Date {
            // Date
            if xsiType { attr?[SOAPEngine.Constants.XML.xsiType] = DateFormatter.dateFormatter.xsiType }
            let date_string = DateFormatter.dateFormatter.string(from: date)
            ret.appendParam(name: key ?? "dateTime", value: encoded(date_string, cipher), attributes: attr)
        }
        else if let num = self as? NSNumber {
            // NSNumber
            switch CFNumberGetType(num) {
            case .charType:
                if xsiType { attr?[SOAPEngine.Constants.XML.xsiType] = "boolean" }
                ret.appendParam(name: key ?? "boolean", value: cipher?.encrypt(Data(num.stringValue.utf8)) ?? "\(num.boolValue)", attributes: attr)
                break
            case .intType, .sInt8Type, .sInt16Type, .sInt32Type, .sInt64Type, .nsIntegerType, .cfIndexType:
                if xsiType { attr?[SOAPEngine.Constants.XML.xsiType] = "int" }
                ret.appendParam(name: key ?? "int", value: encoded(num.stringValue, cipher), attributes: attr)
                break
            case .shortType:
                if xsiType { attr?[SOAPEngine.Constants.XML.xsiType] = "short" }
                ret.appendParam(name: key ?? "short", value: encoded(num.stringValue, cipher), attributes: attr)
                break
            case .longType, .longLongType:
                if xsiType { attr?[SOAPEngine.Constants.XML.xsiType] = "long" }
                ret.appendParam(name: key ?? "long", value: encoded(num.stringValue, cipher), attributes: attr)
                break
            case .floatType, .float32Type, .float64Type, .cgFloatType:
                let single = [.floatType, .float32Type].contains(CFNumberGetType(num))
                if xsiType { attr?[SOAPEngine.Constants.XML.xsiType] = single ? "float" : "double" }
                ret.appendParam(name: key ?? "float", value: encoded(decimalText(num), cipher), attributes: attr)
                break
            case .doubleType:
                if xsiType { attr?[SOAPEngine.Constants.XML.xsiType] = "double" }
                ret.appendParam(name: key ?? "double", value: encoded(decimalText(num), cipher), attributes: attr)
                break
            @unknown default:
                break
            }
        }
        else if let dict = self as? SOAPEngine.Dictionary {
            // Dictionary
            let xml = dict.toXML(key: key,
                                 subKeyName: subKeyName,
                                 xsiType: xsiType,
                                 replaceNillable: replaceNillable,
                                 escapingHTML: escapingHTML,
                                 attributes: attr,
                                 cipher: cipher,
                                 mimes: &mimes)
            ret.append(xml)
        }
        else if let array = self as? SOAPEngine.Array {
            // Array
            let xml = array.toXML(key: key,
                                  subKeyName: subKeyName,
                                  xsiType: xsiType,
                                  replaceNillable: replaceNillable,
                                  escapingHTML: escapingHTML,
                                  attributes: attr,
                                  cipher: cipher,
                                  mimes: &mimes)
            ret.append(xml)
        }
        else if let set = self as? NSSet {
            // NSSet
            let xml = sortedSetItems(set.allObjects).toXML(key: key,
                                           subKeyName: subKeyName,
                                           xsiType: xsiType,
                                           replaceNillable: replaceNillable,
                                           escapingHTML: escapingHTML,
                                           attributes: attr,
                                           cipher: cipher,
                                           mimes: &mimes)
            ret.append(xml)
        }
        else if let mime = self as? MIME {
            // MIME (MTOM)
            mimes.append(mime)
            ret.appendParam(name: key ?? "data", value: mime.xmlInclude, attributes: attr)
        }
        /*
        else if let element = self as? SOAPEngine.EncryptedData, let value = element.value as? NSObject {
            // EncryptedData
            
            // convert value in to XML
            let xml = value.toXML(key: key,
                                  subKeyName: subKeyName,
                                  xsiType: xsiType,
                                  replaceNillable: replaceNillable,
                                  escapingHTML: escapingHTML,
                                  attributes: attr,
                                  cipher: cipher,
                                  mimes: &mimes)
            // encrypt xml
            // generate encrypted-data element
            //
            // TODO: ...
            //
        }
        */
        else {
            #if os(iOS) || os(tvOS) || os(watchOS)
            if let image = self as? UIImage {
                // UIImage
                ret.appendImage(image.data, name: key, xsiType: xsiType, attributes: attr, cipher: cipher)
            }
            else if let image = viewImage(self) {
                // UIImageView
                let xml = image.toXML(key: key,
                                      subKeyName: subKeyName,
                                      xsiType: xsiType,
                                      replaceNillable: replaceNillable,
                                      escapingHTML: escapingHTML,
                                      attributes: attr,
                                      cipher: cipher,
                                      mimes: &mimes)
                ret.append(xml)
            }
            else {
                ret.append(objectToXML(key: key, subKeyName: subKeyName, xsiType: xsiType, replaceNillable: replaceNillable,
                                       escapingHTML: escapingHTML, attributes: attr, cipher: cipher, mimes: &mimes))
            }
            #elseif os(OSX)
            // OS-X
            if let image = self as? NSImage {
                ret.appendImage(image.data, name: key, xsiType: xsiType, attributes: attr, cipher: cipher)
            }
            else {
                ret.append(objectToXML(key: key, subKeyName: subKeyName, xsiType: xsiType, replaceNillable: replaceNillable,
                                       escapingHTML: escapingHTML, attributes: attr, cipher: cipher, mimes: &mimes))
            }
            #endif
        }
        
        return ret
    }
    
    /// Return XML from a user-defined object: one tag per property, in declaration order (superclass first).
    /// The properties come from `Mirror`, or from the Objective-C runtime for classes without Swift storage.
    /// Never `JSONSerialization`: it raises an Objective-C exception on any object it does not know.
    private func objectToXML(key: String?,
                             subKeyName: String?,
                             xsiType: Bool,
                             replaceNillable: Bool,
                             escapingHTML: Bool,
                             attributes: SOAPEngine.Attributes?,
                             cipher: AESCipher?,
                             mimes: inout [MIME]) -> String
    {
        return guardingCycles(self) {
            let name = key ?? classTagName(self)
            var ret = SOAPEngine.Constants.XML.openElement.format(name, attributes?.stringAttributes)
            for (label, value) in sentProperties(self, objectProperties(self)) {
                ret.append(anyToXML(value, key: label, subKeyName: subKeyName, xsiType: xsiType, replaceNillable: replaceNillable,
                                    escapingHTML: escapingHTML, cipher: cipher, mimes: &mimes))
            }
            ret.append(SOAPEngine.Constants.XML.closeElement.format(name))
            return ret
        }
    }
}

private extension String
{
    /// Element of an image, already converted to PNG. An image without it would be sent empty: the request is not sent.
    mutating func appendImage(_ png: Data?, name: String?, xsiType: Bool, attributes: SOAPEngine.Attributes?, cipher: AESCipher?)
    {
        var attr = attributes
        if xsiType { attr?[SOAPEngine.Constants.XML.xsiType] = SOAPEngine.Constants.Strings.base64Binary }
        if png == nil {
            recordInvalidXML("An image cannot be converted to PNG: the request was not sent!")
        }
        self.appendParam(name: name ?? SOAPEngine.Constants.Strings.base64Binary,
                         value: png.map { cipher?.encrypt($0) ?? $0.base64 } ?? SOAPEngine.Constants.Strings.Empty,
                         attributes: attr)
    }
}

#if os(iOS) || os(tvOS) || os(watchOS)
/// Image shown by a `UIImageView`. The class does not exist on watchOS.
private func viewImage(_ object: NSObject) -> UIImage?
{
    #if os(watchOS)
    return nil
    #else
    return (object as? UIImageView)?.image
    #endif
}
#endif

/// Thread key of the names of the array items of the engine that is serializing, as `(defaultTag, legacy)`.
private let arrayItemNamesThreadKey = "SOAPEngine.arrayItemNames"

/// Runs `body`, a serialization on this thread, naming the items of arrays as asked. What was set before is put
/// back, so that a serialization made inside another one does not change the names of the outer one.
internal func withArrayItemNames<T>(defaultTag: String, legacy: Bool, _ body: () -> T) -> T
{
    let previous = Thread.current.threadDictionary[arrayItemNamesThreadKey]
    Thread.current.threadDictionary[arrayItemNamesThreadKey] = (defaultTag, legacy)
    defer { Thread.current.threadDictionary[arrayItemNamesThreadKey] = previous }
    return body()
}

/// XML of an item of an array or set. Without a sub-key a value is named after its type, and an array, set or
/// dictionary takes the default tag name, as in 1.x: without it their content would join that of the parent.
internal func arrayItemXML(_ item: Any,
                           subKeyName: String?,
                           xsiType: Bool,
                           cipher: AESCipher?,
                           write: (_ value: Any, _ key: String?) -> String?) -> String?
{
    let names = Thread.current.threadDictionary[arrayItemNamesThreadKey] as? (String, Bool)
    var key = subKeyName
    var mirror = Mirror(reflecting: item)
    var value = item
    while mirror.displayStyle == .optional, let wrapped = mirror.children.first?.value {
        value = wrapped
        mirror = Mirror(reflecting: wrapped)
    }

    // 1.x wrote a boolean as the `double` 1 or 0, and binary data as a `string`
    if names?.1 == true {
        if let number = value as? NSNumber, type(of: value) is NSObject.Type || value is Bool,
           CFGetTypeID(number) == CFBooleanGetTypeID() {
            let name = key ?? "double"
            checkXMLName(name)
            var ret: String = SOAPEngine.Constants.Strings.Empty
            ret.appendParam(name: name, value: encoded(number.boolValue ? "1" : "0", cipher),
                            attributes: xsiType ? [SOAPEngine.Constants.XML.xsiType: "double"] : nil)
            return ret
        }
        if value is Data {
            key = key ?? SOAPEngine.Constants.Strings.string
        }
    }

    let isContainer = value is NSDictionary || value is NSArray || value is NSSet
        || [.collection, .dictionary, .set].contains(mirror.displayStyle)
    if key == nil, isContainer, !(value is Data) {
        key = names?.0 ?? SOAPEngine.Constants.Strings.defaultTagName
    }

    // as it came, optional or not: each caller has its own way to write a missing value
    return write(item, key)
}

/// XML of an item of a dictionary or array, without bridging Swift values to Foundation: once in an `NSArray` or
/// `NSDictionary` a Swift struct is an opaque box that cannot be opened again. Nil when the value cannot be serialized.
internal func itemXML(_ value: Any,
                      key: String?,
                      subKeyName: String?,
                      attributes: SOAPEngine.Attributes?,
                      xsiType: Bool,
                      replaceNillable: Bool,
                      escapingHTML: Bool,
                      cipher: AESCipher?,
                      mimes: inout [MIME]) -> String?
{
    let isLeaf = value is String || value is NSNumber || value is Date || value is Data
    if !isLeaf, !(type(of: value) is NSObject.Type) {
        let attr = attributes ?? (xsiType ? SOAPEngine.Attributes() : nil)
        let mirror = Mirror(reflecting: value)
        switch mirror.displayStyle {
        case .dictionary:
            if let dict = value as? SOAPEngine.Dictionary {
                return dict.toXML(key: key, subKeyName: subKeyName, xsiType: xsiType, replaceNillable: replaceNillable,
                                  escapingHTML: escapingHTML, attributes: attr, cipher: cipher, mimes: &mimes)
            }
        case .collection, .set:
            return items(of: mirror).toXML(key: key, subKeyName: subKeyName, xsiType: xsiType, replaceNillable: replaceNillable,
                                                          escapingHTML: escapingHTML, attributes: attr, cipher: cipher, mimes: &mimes)
        case .optional:
            if let wrapped = mirror.children.first?.value {
                return itemXML(wrapped, key: key, subKeyName: subKeyName, attributes: attributes, xsiType: xsiType,
                               replaceNillable: replaceNillable, escapingHTML: escapingHTML, cipher: cipher, mimes: &mimes)
            }
        case .struct, .enum, .class:
            return anyToXML(value, key: key, subKeyName: subKeyName, attributes: attributes, xsiType: xsiType,
                            replaceNillable: replaceNillable, escapingHTML: escapingHTML, cipher: cipher, mimes: &mimes)
        default:
            break
        }
    }
    return (value as? NSObject)?.toXML(key: key, subKeyName: subKeyName, xsiType: xsiType, replaceNillable: replaceNillable,
                                       escapingHTML: escapingHTML, attributes: attributes, cipher: cipher, mimes: &mimes)
}

/// XML knows only the upper case `CDATA`; a block may hold several lines.
private let regexCDATA = try? NSRegularExpression(pattern: SOAPEngine.Constants.Strings.regexCDATA, options: .dotMatchesLineSeparators)

/// `text` escaped for XML, with its CDATA blocks left as they are.
private func escapingOutsideCDATA(_ text: String, quotes: Bool) -> String
{
    checkXMLText(text)
    // `&`, `<` and `>` always: unescaped they make the XML invalid; quotes too when escapingHTML is on
    guard let regEx = regexCDATA else {
        return text.escapingXML(quotes: quotes)
    }
    
    let source = text as NSString
    var ret: String = SOAPEngine.Constants.Strings.Empty
    var start: Int = 0
    for match in regEx.matches(in: text, options: [], range: NSRange(location: 0, length: source.length)) {
        let before = NSRange(location: start, length: match.range.location - start)
        ret += source.substring(with: before).escapingXML(quotes: quotes) + source.substring(with: match.range)
        start = NSMaxRange(match.range)
    }
    
    return ret + source.substring(from: start).escapingXML(quotes: quotes)
}

/// Text of a floating point number, with the XML Schema spelling of the values that are not finite.
private func decimalText(_ number: NSNumber) -> String
{
    let value = number.doubleValue
    if value.isNaN { return "NaN" }
    if value.isInfinite { return value > 0 ? "INF" : "-INF" }
    return number.stringValue
}

/// Items of a Swift array or set, a set in a stable order.
private func items(of mirror: Mirror) -> [Any]
{
    let values = mirror.children.map { $0.value }
    return mirror.displayStyle == .set ? sortedSetItems(values) : values
}

/// The order of a set changes from run to run: numbers are sent in numeric order, anything else in the order
/// of the XML of each item (a class instance has no stable description).
private func sortedSetItems(_ values: [Any]) -> [Any]
{
    if let numbers = values as? [NSNumber] {
        return numbers.sorted { $0.compare($1) == .orderedAscending }
    }
    var mimes: [MIME] = []
    let keyed = values.map { value in
        (item: value, xml: itemXML(value, key: nil, subKeyName: nil, attributes: nil, xsiType: false, replaceNillable: false,
                                   escapingHTML: false, cipher: nil, mimes: &mimes) ?? "")
    }
    return keyed.sorted { $0.xml < $1.xml }.map { $0.item }
}

/// Thread key of the reason why the first invalid name or text found while serializing stops the request.
private let invalidXMLThreadKey = "SOAPEngine.invalidXML"

/// Records `name` when it is not an XML name: written as it is, it breaks the request or adds elements to it.
internal func checkXMLName(_ name: String?)
{
    guard let name = name, name.range(of: SOAPEngine.Constants.Strings.regexXMLName, options: .regularExpression) == nil else { return }
    recordInvalidXML("\"\(name)\" is not a valid XML name: the request was not sent!")
}

/// Records `text` when it holds a character that no XML document may hold, not even as a reference.
internal func checkXMLText(_ text: String)
{
    let forbidden = text.unicodeScalars.contains {
        ($0.value < 0x20 && $0 != "\t" && $0 != "\n" && $0 != "\r") || $0.value == 0xFFFE || $0.value == 0xFFFF
    }
    // the value is not part of the message: it could be a secret
    if forbidden { recordInvalidXML("A value holds a character that XML does not allow: the request was not sent!") }
}

/// Keeps the first reason, on this thread, why the request must not be sent.
internal func recordInvalidXML(_ reason: String)
{
    if Thread.current.threadDictionary[invalidXMLThreadKey] == nil {
        Thread.current.threadDictionary[invalidXMLThreadKey] = reason
    }
}

/// The reason recorded on this thread, if any, which is then forgotten.
internal func takeInvalidXML() -> String?
{
    defer { Thread.current.threadDictionary[invalidXMLThreadKey] = nil }
    return Thread.current.threadDictionary[invalidXMLThreadKey] as? String
}

/// Text of a leaf value as it is sent: encrypted when `encryptionPassword` is set.
private func encoded(_ text: String, _ cipher: AESCipher?) -> String
{
    return cipher?.encrypt(Data(text.utf8)) ?? text
}

/// Tag name for an unkeyed value: its type name without module and generic arguments.
private func typeTagName(_ value: Any) -> String
{
    let full = String(describing: type(of: value))
    return full.components(separatedBy: "<").first?.components(separatedBy: ".").last ?? full
}

/// Thread key of the class name prefix of the engine that is serializing, as `(prefix, replacement)`.
internal let classPrefixThreadKey = "SOAPEngine.classPrefix"

/// Tag name of a user-defined type: its type name, with the 1.x `prefixObjectName` replacement.
private func classTagName(_ value: Any) -> String
{
    let name = typeTagName(value)
    guard let (prefix, replacement) = Thread.current.threadDictionary[classPrefixThreadKey] as? (String, String),
          name.hasPrefix(prefix) else {
        return name
    }
    return replacement + name.dropFirst(prefix.count)
}

/// Runs `body` unless `object` is already being serialized higher up (a back-reference such as `parent`): the cycle is cut there.
private func guardingCycles(_ object: AnyObject, _ body: () -> String) -> String
{
    let key = "SOAPEngine.serializing"
    var stack = Thread.current.threadDictionary[key] as? [ObjectIdentifier] ?? []
    let id = ObjectIdentifier(object)
    if stack.contains(id) { return SOAPEngine.Constants.Strings.Empty }
    stack.append(id)
    Thread.current.threadDictionary[key] = stack
    defer {
        stack.removeLast()
        Thread.current.threadDictionary[key] = stack
    }
    return body()
}

/// The properties of `object` that are sent. Applied after `objectProperties`, so that a value left without properties is
/// still written as an element: a Swift value without any would be written as its description, which holds them all.
private func sentProperties(_ object: Any, _ properties: [(String, Any)]) -> [(String, Any)]
{
    let swiftList = (object as? SOAPExcludedParamsProtocol)?.excludedParams
    var objcList: [String]?
    if let source = object as AnyObject as? NSObject, source is SOAPExcludedParamsObjCProtocol {
        // read as it is: Objective-C does not enforce the declared type, and Swift traps on another one
        // without the getter, which the compiler does not require, KVC raises an exception
        guard source.responds(to: NSSelectorFromString("excludedParams")),
              let list = source.value(forKey: "excludedParams") as? NSArray, let names = list as? [String] else {
            recordInvalidXML("excludedParams is not an array of strings: the request was not sent!")
            return []
        }
        objcList = names
    }
    if swiftList == nil, objcList == nil { return properties }
    // a property wrapper stores `name` as `_name`; the list itself, when stored, is not data either
    let excluded = Set((swiftList ?? []) + (objcList ?? []) + ["excludedParams"])
    return properties.filter { label, _ in
        !excluded.contains(label) && !(label.hasPrefix("_") && excluded.contains(String(label.dropFirst())))
    }
}

/// Properties of an object or of a Swift value, in declaration order, superclass first.
private func objectProperties(_ object: Any) -> [(String, Any)]
{
    var mirrors: [Mirror] = []
    var current: Mirror? = Mirror(reflecting: object)
    while let mirror = current {
        mirrors.insert(mirror, at: 0)
        current = mirror.superclassMirror
    }
    var props: [(String, Any)] = []
    for mirror in mirrors where mirror.displayStyle != .tuple {
        for child in mirror.children {
            // skip tuple elements and the compiler storage of lazy properties (`$__lazy_storage_$_x`)
            if let label = child.label, !label.hasPrefix("$"), !String(describing: type(of: child.value)).contains("->") {
                props.append((label, child.value))
            }
        }
    }
    
    // Objective-C class without Swift storage: ask the runtime for its declared properties
    if props.isEmpty, let obj = object as? NSObject {
        var cls: AnyClass? = type(of: obj)
        var chain: [AnyClass] = []
        // only the app's own classes: Foundation / UIKit getters (superview, delegate, ...) would walk the whole UI
        while let c = cls, c != NSObject.self {
            let image = class_getImageName(c).map { String(cString: $0) } ?? ""
            // from the first system class up there is nothing of the app: keep what its own subclasses declare
            if image.contains("/System/Library/") || image.contains("/usr/lib/") { break }
            chain.insert(c, at: 0)
            cls = class_getSuperclass(c)
        }
        for c in chain {
            var count: UInt32 = 0
            guard let list = class_copyPropertyList(c, &count) else { continue }
            defer { free(list) }
            for i in 0..<Int(count) {
                let name = String(cString: property_getName(list[i]))
                // KVC raises an Objective-C exception for pointers, selectors and C strings: only objects and numbers
                let encoding = property_copyAttributeValue(list[i], "T").map { String(cString: $0) } ?? ""
                if let first = encoding.first, "@cCsSiIlLqQfdB".contains(first), obj.responds(to: NSSelectorFromString(name)) {
                    props.append((name, obj.value(forKey: name) as Any))
                }
            }
        }
    }
    return props
}

/// The description of `value`, which shows every property of what it holds. Empty, and the request is not sent, when
/// that would show the properties of a type that excludes some.
private func describing(_ value: Any) -> String
{
    guard holdsExcludingType(value) else { return "\(value)" }
    recordInvalidXML("A value with excluded properties cannot be sent as its description: the request was not sent!")
    return ""
}

/// Whether `value` holds, at any depth, a type with excluded properties. `value` itself counts only when it holds
/// something: an `enum` case with nothing in it is only its name.
private func holdsExcludingType(_ value: Any) -> Bool
{
    var pending: [(value: Any, isRoot: Bool)] = [(value, true)]
    var seen: Set<ObjectIdentifier> = []
    while let (item, isRoot) = pending.popLast() {
        let mirror = Mirror(reflecting: item)
        if mirror.displayStyle == .class, !seen.insert(ObjectIdentifier(item as AnyObject)).inserted { continue }
        let excludes = item is SOAPExcludedParamsProtocol || item as AnyObject is SOAPExcludedParamsObjCProtocol
        if excludes, !isRoot || !mirror.children.isEmpty { return true }
        pending.append(contentsOf: mirror.children.map { ($0.value, false) })
    }
    return false
}

/// XML of any Swift value: leaf and Foundation types go to `NSObject.toXML`, collections and
/// structs are walked with `Mirror`, because a Swift value cast to `NSObject` is only an opaque box.
internal func anyToXML(_ value: Any,
                      key: String?,
                      subKeyName: String?,
                      attributes: SOAPEngine.Attributes? = nil,
                      xsiType: Bool,
                      replaceNillable: Bool,
                      escapingHTML: Bool,
                      cipher: AESCipher?,
                      mimes: inout [MIME]) -> String
{
    checkXMLName(key)
    let mirror = Mirror(reflecting: value)
    
    func nested(_ v: Any, _ k: String?, _ sub: String?, _ m: inout [MIME], attributes: SOAPEngine.Attributes? = nil) -> String {
        return anyToXML(v, key: k, subKeyName: sub, attributes: attributes, xsiType: xsiType, replaceNillable: replaceNillable,
                        escapingHTML: escapingHTML, cipher: cipher, mimes: &m)
    }
    
    switch mirror.displayStyle {
    case .optional:
        if let wrapped = mirror.children.first?.value {
            return nested(wrapped, key, subKeyName, &mimes, attributes: attributes)
        }
        return replaceNillable ? SOAPEngine.Constants.XML.elementNillable.format(key ?? "item", nil) : SOAPEngine.Constants.Strings.Empty
    case .collection, .set:
        // the item tag: the sub-key, else the type name of the item
        let name = key ?? typeTagName(value)
        var ret = SOAPEngine.Constants.XML.openElement.format(name, attributes?.stringAttributes)
        for item in items(of: mirror) {
            ret.append(arrayItemXML(item, subKeyName: subKeyName, xsiType: xsiType, cipher: cipher,
                                    write: { nested($0, $1, nil, &mimes) }) ?? "")
        }
        return ret + SOAPEngine.Constants.XML.closeElement.format(name)
    case .dictionary:
        // the `value` / `attributes` pair describes one element, not two children
        if let dict = value as? SOAPEngine.Dictionary, dict.count == 2,
           dict.keys.contains(SOAPEngine.Constants.Strings.value), dict.keys.contains(SOAPEngine.Constants.Strings.attributes) {
            return dict.toXML(key: key, subKeyName: subKeyName, xsiType: xsiType, replaceNillable: replaceNillable,
                              escapingHTML: escapingHTML, attributes: attributes, cipher: cipher, mimes: &mimes)
        }
        let name = key ?? typeTagName(value)
        var ret = SOAPEngine.Constants.XML.openElement.format(name, attributes?.stringAttributes)
        // sorted: the order of a Swift dictionary changes from run to run
        let pairs = mirror.children.map { Mirror(reflecting: $0.value).children.map { $0.value } }.filter { $0.count == 2 }
        for kv in pairs.sorted(by: { "\($0[0])" < "\($1[0])" }) { ret.append(nested(kv[1], "\(kv[0])", nil, &mimes)) }
        return ret + SOAPEngine.Constants.XML.closeElement.format(name)
    case .enum:
        if let raw = value as? any RawRepresentable { return nested(raw.rawValue, key, nil, &mimes, attributes: attributes) }
        return nested(describing(value), key, nil, &mimes, attributes: attributes)
    default:
        break
    }
    
    // String, numbers, Date, Data and real NSObject instances (NSNull, MIME, images, user classes): `NSObject.toXML`.
    // Any other Swift value cast to NSObject is only an opaque box, so it is walked with Mirror below.
    let isLeaf = value is String || value is NSNumber || value is Date || value is Data
    if isLeaf || type(of: value) is NSObject.Type, let object = value as? NSObject {
        return object.toXML(key: key, subKeyName: subKeyName, xsiType: xsiType, replaceNillable: replaceNillable,
                            escapingHTML: escapingHTML, attributes: attributes, cipher: cipher, mimes: &mimes)
    }
    
    // Swift struct (or class that is not an NSObject)
    func walk() -> String {
        // value types of the system (URL, UUID, Decimal, Character, CGPoint...) are opaque: their description is the value
        let module = String(reflecting: type(of: value)).components(separatedBy: ".").first ?? ""
        let props = objectProperties(value)
        // the description of a type with excluded properties could show them: it is never written
        let isOpaque = props.isEmpty && !(value is SOAPExcludedParamsProtocol)
        if mirror.displayStyle != .class, isOpaque || ["Swift", "Foundation", "CoreGraphics", "__C"].contains(module) {
            return nested(describing(value), key, nil, &mimes, attributes: attributes)
        }
        let name = key ?? classTagName(value)
        var ret = SOAPEngine.Constants.XML.openElement.format(name, attributes?.stringAttributes)
        for (label, v) in sentProperties(value, props) { ret.append(nested(v, label, subKeyName, &mimes)) }
        return ret + SOAPEngine.Constants.XML.closeElement.format(name)
    }
    if mirror.displayStyle == .class { return guardingCycles(value as AnyObject, walk) }
    return walk()
}
