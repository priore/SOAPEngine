//
//  Deprecated.swift
//  SOAPEngine
//
//  Created by Priore on 15/04/2020.
//  Copyright © 2012-2026 Priore.
//  Licensed under the Apache License 2.0. See LICENSE.md.
//
//  declarations for migration support from 1.43 to 2.0

#if os(iOS) || os(tvOS) || os(watchOS)
import UIKit
#endif

import Foundation

// MARK: - Typedef

/// Block type of version 1.x. Use `SOAPEngine.didSendDataSize`.
@available(*, deprecated, renamed: "SOAPEngine.didSendDataSize")
public typealias SOAPEngineSendDataSizeBlock = (Int, Int) -> Void
/// Block type of version 1.x. Use `SOAPEngine.didReceiveDataSize`.
@available(*, deprecated, renamed: "SOAPEngine.didReceiveDataSize")
public typealias SOAPEngineReceiveDataSizeBlock = (Int, Int64) -> Void
/// Block type of version 1.x. Use `SOAPEngine.didComplete`.
@available(*, deprecated, renamed: "SOAPEngine.didComplete")
public typealias SOAPEngineCompleteBlock = (Int, String?) -> Void
/// Block type of version 1.x. Use `SOAPEngine.didComplete`.
@available(*, deprecated, renamed: "SOAPEngine.didComplete")
public typealias SOAPEngineCompleteBlockWithDictionary = (Int, NSDictionary) -> Void
/// Block type of version 1.x. Use `SOAPEngine.didFailed`.
@available(*, deprecated, renamed: "SOAPEngine.didFailed")
public typealias SOAPEngineFailBlock = (Error?) -> Void
/// Block type of version 1.x. Use `SOAPEngine.didReceivedProgress`.
@available(*, deprecated, renamed: "SOAPEngine.didReceivedProgress")
public typealias SOAPEngineReceivedProgressBlock = (Progress) -> Void
/// Block type of version 1.x. Use `SOAPEngine.didSendedProgress`.
@available(*, deprecated, renamed: "SOAPEngine.didSendedProgress")
public typealias SOAPEngineSendedProgressBlock = (Progress) -> Void

// MARK: - Notifications
// Names and userInfo keys of 1.x. The string values are the same, so observers keep working.
// Swift 1.x code used `Notification.Name.SOAPEngineDid…` (the name imported from the Objective-C constant).

public extension Notification.Name
{
    /// Notification name of version 1.x. Use `SOAPEngine.Nofitication.didBeforeSendingURLRequest`.
    @available(*, deprecated, renamed: "SOAPEngine.Nofitication.didBeforeSendingURLRequest")
    static let SOAPEngineDidBeforeSendingURLRequest = SOAPEngine.Nofitication.didBeforeSendingURLRequest
    /// Notification name of version 1.x. Use `SOAPEngine.Nofitication.didSendDataSize`.
    @available(*, deprecated, renamed: "SOAPEngine.Nofitication.didSendDataSize")
    static let SOAPEngineDidSendDataSize = SOAPEngine.Nofitication.didSendDataSize
    /// Notification name of version 1.x. Use `SOAPEngine.Nofitication.didReceiveResponseCode`.
    @available(*, deprecated, renamed: "SOAPEngine.Nofitication.didReceiveResponseCode")
    static let SOAPEngineDidReceiveResponseCode = SOAPEngine.Nofitication.didReceiveResponseCode
    /// Notification name of version 1.x. Use `SOAPEngine.Nofitication.didReceiveDataSize`.
    @available(*, deprecated, renamed: "SOAPEngine.Nofitication.didReceiveDataSize")
    static let SOAPEngineDidReceiveDataSize = SOAPEngine.Nofitication.didReceiveDataSize
    /// Notification name of version 1.x. Use `SOAPEngine.Nofitication.didFinishLoading`.
    @available(*, deprecated, renamed: "SOAPEngine.Nofitication.didFinishLoading")
    static let SOAPEngineDidFinishLoading = SOAPEngine.Nofitication.didFinishLoading
    /// Notification name of version 1.x. Use `SOAPEngine.Nofitication.didBeforeParsingResponseData`.
    @available(*, deprecated, renamed: "SOAPEngine.Nofitication.didBeforeParsingResponseData")
    static let SOAPEngineDidBeforeParsingResponseString = SOAPEngine.Nofitication.didBeforeParsingResponseData
    /// Notification name of version 1.x. Use `SOAPEngine.Nofitication.didFailWithError`.
    @available(*, deprecated, renamed: "SOAPEngine.Nofitication.didFailWithError")
    static let SOAPEngineDidFailWithError = SOAPEngine.Nofitication.didFailWithError
}

/// `userInfo` key of version 1.x. Use `SOAPEngine.Nofitication.Key.statusCode`.
@available(*, deprecated, renamed: "SOAPEngine.Nofitication.Key.statusCode")
public let SOAPEngineStatusCodeKey = SOAPEngine.Nofitication.Key.statusCode
/// `userInfo` key of version 1.x. Use `SOAPEngine.Nofitication.Key.dictionary`.
@available(*, deprecated, renamed: "SOAPEngine.Nofitication.Key.dictionary")
public let SOAPEngineXMLDictionaryKey = SOAPEngine.Nofitication.Key.dictionary
/// `userInfo` key of version 1.x. Use `SOAPEngine.Nofitication.Key.data`.
@available(*, deprecated, renamed: "SOAPEngine.Nofitication.Key.data")
public let SOAPEngineXMLDatayKey = SOAPEngine.Nofitication.Key.data
/// `userInfo` key of version 1.x. Use `SOAPEngine.Nofitication.Key.request`.
@available(*, deprecated, renamed: "SOAPEngine.Nofitication.Key.request")
public let SOAPEngineURLRequestKey = SOAPEngine.Nofitication.Key.request
/// `userInfo` key of version 1.x. Use `SOAPEngine.Nofitication.Key.response`.
@available(*, deprecated, renamed: "SOAPEngine.Nofitication.Key.response")
public let SOAPEngineURLResponseKey = SOAPEngine.Nofitication.Key.response
/// `userInfo` key of version 1.x. Use `SOAPEngine.Nofitication.Key.error`.
@available(*, deprecated, renamed: "SOAPEngine.Nofitication.Key.error")
public let SOAPEngineErrorKey = SOAPEngine.Nofitication.Key.error
/// `userInfo` key of version 1.x. Use `SOAPEngine.Nofitication.Key.size`.
@available(*, deprecated, renamed: "SOAPEngine.Nofitication.Key.size")
public let SOAPEngineDataSizeKey = SOAPEngine.Nofitication.Key.size
/// `userInfo` key of version 1.x. Use `SOAPEngine.Nofitication.Key.totalSize`.
@available(*, deprecated, renamed: "SOAPEngine.Nofitication.Key.totalSize")
public let SOAPEngineTotalDataSizeKey = SOAPEngine.Nofitication.Key.totalSize
/// Unavailable: use the `data` or `dictionary` keys of `SOAPEngine.Nofitication.Key`.
@available(*, unavailable, message: "The XML string is no longer provided, use the data or dictionary keys.")
public let SOAPEngineXMLResponseKey = "xml"

// MARK: - Delegates

/**
    Delegate of version 1.x.

    It extends `SOAPEngineProtocol`, so an object that adopts it can be assigned to `SOAPEngine.delegate`.
    The engine calls these methods, with the same Objective-C selectors of 1.x, when the object implements them.
    As in 2.0, closures and delegates are all called (in 1.x a block replaced the delegate).
    The 1.x selectors `soapEngine:didBeforeSendingURLRequest:` and `soapEngine:didBeforeParsingResponseData:`
    are unchanged and are declared in `SOAPEngineProtocol`. An Objective-C delegate keeps working; a Swift delegate
    written for 1.x must rename `soapEngine(_:didBeforeSending:)` to `soapEngine(_:didBeforeSendingURLRequest:)`
    (Swift cannot declare two requirements with the same selector).
 */
@objc public protocol SOAPEngineDelegate: SOAPEngineProtocol
{
    /**
        Version 1.x: The reply was read. New code uses `didCompletedWithDictionary` of `SOAPEngineProtocol`.

        - Parameters:
            - soapEngine: the engine of the call.
            - dict: the result as a dictionary.
            - data: the data of the reply as received, for a signed request only the verified `Body`.
     */
    @objc(soapEngine:didFinishLoadingWithDictionary:data:)
    optional func soapEngine(_ soapEngine: SOAPEngine, didFinishLoadingWith dict: [AnyHashable : Any]?, data: Data?)
    /**
        Version 1.x: The call failed. New code uses `didFailed` of `SOAPEngineProtocol`.

        - Parameters:
            - soapEngine: the engine of the call.
            - error: the failure.
     */
    @objc(soapEngine:didFailWithError:)
    optional func soapEngine(_ soapEngine: SOAPEngine, didFailWithError error: Error?)
    /**
        Version 1.x: The reply started. New code uses `didReceiveResponse` of `SOAPEngineProtocol`.

        - Parameters:
            - soapEngine: the engine of the call.
            - statusCode: HTTP status code.
        - Returns: `false` to stop the transfer. Not called when `didResponseCode` or `didReceiveResponse` answers.
     */
    @objc(soapEngine:didReceiveResponseCode:)
    optional func soapEngine(_ soapEngine: SOAPEngine, didReceiveResponseCode statusCode: Int) -> Bool
    /**
        Version 1.x: Download progress. New code uses `didReceiveDataSize` of `SOAPEngineProtocol`.

        - Parameters:
            - soapEngine: the engine of the call.
            - current: bytes received so far.
            - total: bytes expected.
     */
    @objc(soapEngine:didReceiveDataSize:total:)
    optional func soapEngine(_ soapEngine: SOAPEngine, didReceiveDataSize current: UInt, total: Int64)
    /**
        Version 1.x: Upload progress. New code uses `didSendDataSize` of `SOAPEngineProtocol`.

        - Parameters:
            - soapEngine: the engine of the call.
            - current: bytes of the piece just sent.
            - total: bytes to send.
     */
    @objc(soapEngine:didSendDataSize:total:)
    optional func soapEngine(_ soapEngine: SOAPEngine, didSendDataSize current: UInt, total: UInt)
}

// MARK: - enums

/// Enumerations of version 1.x, with the same Objective-C constant names.
@available(*, deprecated, renamed: "SOAPEngine.Version")
@objc public enum SOAPVersion : Int
{
    /// Use `.version_1_1`.
    @objc(VERSION_1_1) case VERSION_1_1
    /// Use `.version_1_2`.
    @objc(VERSION_1_2) case VERSION_1_2
    /// Use `.version_wcf_1_1`.
    @objc(VERSION_WCF_1_1) case VERSION_WCF_1_1
}

/// Enumeration of version 1.x. Use `SOAPEngine.Authorization`.
@available(*, deprecated, renamed: "SOAPEngine.Authorization")
@objc public enum SOAPAuthorization : Int
{
    /// Use `.none`.
    @objc(SOAP_AUTH_NONE) case SOAP_AUTH_NONE
    /// Use `.basic`.
    @objc(SOAP_AUTH_BASIC) case SOAP_AUTH_BASIC
    /// Use `.basicAuth`.
    @objc(SOAP_AUTH_BASICAUTH) case SOAP_AUTH_BASICAUTH
    /// Use `.digest`.
    @objc(SOAP_AUTH_DIGEST) case SOAP_AUTH_DIGEST
    /// Use `.wssSecurity`.
    @objc(SOAP_AUTH_WSSECURITY) case SOAP_AUTH_WSSECURITY
    /// Use `.wssSecurityText`.
    @objc(SOAP_AUTH_WSSECURITY_TEXT) case SOAP_AUTH_WSSECURITY_TEXT
    /// Use `.custom`.
    @objc(SOAP_AUTH_CUSTOM) case SOAP_AUTH_CUSTOM
    /// Use `.paypal`.
    @objc(SOAP_AUTH_PAYPAL) case SOAP_AUTH_PAYPAL
    /// Use `.token`.
    @objc(SOAP_AUTH_TOKEN) case SOAP_AUTH_TOKEN
    /// Unavailable: use `.token`.
    @available(*, unavailable, message: "Social login is no longer supported, use Facebook SDK (or similar) and set `authorization.token` with `.token`.")
    @objc(SOAP_AUTH_SOCIAL) case SOAP_AUTH_SOCIAL
}

/// Enumeration of version 1.x. Use `SOAPEngine.CertificateType`.
@available(*, deprecated, renamed: "SOAPEngine.CertificateType")
@objc public enum SOAPCertificate : Int
{
    /// Use `.default`.
    @objc(SOAP_CERTIFICATE_DEFAULT) case SOAP_CERTIFICATE_DEFAULT
    /// Use `.pinning`.
    @objc(SOAP_CERTIFICATE_PINNING) case SOAP_CERTIFICATE_PINNING
}

/// Switch of the AES256 encryption of version 1.x. Set `encryptionPassword` instead.
@available(*, deprecated, message: "The `SOAPEnryption` has been removed, just set `encryptionPassword` property to activate the AES256 encoding.")
@objc public enum SOAPEnryption : Int
{
    /// No encryption.
    @objc(SOAP_ENCRYPT_NONE) case SOAP_ENCRYPT_NONE
    /// AES256: set `encryptionPassword`.
    @objc(SOAP_ENCRYPT_AES256) case SOAP_ENCRYPT_AES256
    /// Unavailable: 3DES is not supported.
    @available(*, unavailable, message: "The 3DES is no longer supported, set `encryptionPassword` to use AES256.")
    @objc(SOAP_ENCRYPT_3DES) case SOAP_ENCRYPT_3DES
}

// MARK: - Version 1.x enumerations to the new ones

internal extension SOAPEngine.Authorization
{
    /// The 1.x constants have different raw values (2.0 added `digest_RCF2617`), they are mapped by meaning.
    @available(*, deprecated)
    init(legacy: SOAPAuthorization)
    {
        switch legacy {
        case .SOAP_AUTH_NONE:            self = .none
        case .SOAP_AUTH_BASIC:           self = .basic
        case .SOAP_AUTH_BASICAUTH:       self = .basicAuth
        case .SOAP_AUTH_DIGEST:          self = .digest
        case .SOAP_AUTH_WSSECURITY:      self = .wssSecurity
        case .SOAP_AUTH_WSSECURITY_TEXT: self = .wssSecurityText
        case .SOAP_AUTH_CUSTOM:          self = .custom
        case .SOAP_AUTH_PAYPAL:          self = .paypal
        case .SOAP_AUTH_TOKEN: self = .token
        default: self = .none  // SOAP_AUTH_SOCIAL is unavailable
        }
    }
}

// MARK: - Version 1.x names of the new enumerations (Swift)

@available(*, deprecated)
public extension SOAPEngine.Version
{
    /// Name of version 1.x. Use `.version_1_1`.
    @available(*, deprecated, renamed: "version_1_1")
    static var VERSION_1_1: SOAPEngine.Version { .version_1_1 }
    /// Name of version 1.x. Use `.version_1_2`.
    @available(*, deprecated, renamed: "version_1_2")
    static var VERSION_1_2: SOAPEngine.Version { .version_1_2 }
    /// Name of version 1.x. Use `.version_wcf_1_1`.
    @available(*, deprecated, renamed: "version_wcf_1_1")
    static var VERSION_WCF_1_1: SOAPEngine.Version { .version_wcf_1_1 }
}

// MARK: - SOAPEngine class

@objc public extension SOAPEngine
{
    // MARK: - Get Values functions

    /**
        Version 1.x: the first value of the latest reply, as `Int`, `0` when it is not an integer.
        New code reads the result given by `didComplete` or by the other result APIs.

        Example :

            let n = soap.integerValue()

        - Returns: The value.
     */
    @available(*, deprecated)
    @objc func integerValue() -> Int
    {
        return Int(empty(self.stringValue())) ?? 0
    }

    /**
        Version 1.x: the first value of the latest reply, as `Float`, `0` when it is not a number.
        New code reads the result given by `didComplete` or by the other result APIs.

        Example :

            let n = soap.floatValue()

        - Returns: The value.
     */
    @available(*, deprecated)
    @objc func floatValue() -> Float
    {
        return Float(empty(self.stringValue())) ?? 0
    }

    /**
        Version 1.x: the first value of the latest reply, as `Double`, `0` when it is not a number.
        New code reads the result given by `didComplete` or by the other result APIs.

        Example :

            let n = soap.doubleValue()

        - Returns: The value.
     */
    @available(*, deprecated)
    @objc func doubleValue() -> Double
    {
        return Double(empty(self.stringValue())) ?? 0
    }
    
    /**
        Version 1.x: the first value of the latest reply, as `Bool`, `true` only for the text `true`.
        New code reads the result given by `didComplete` or by the other result APIs.

        Example :

            let b = soap.booleanValue()

        - Returns: The value.
     */
    @available(*, deprecated)
    @objc func booleanValue() -> Bool
    {
        return Bool(empty(self.stringValue())) ?? false
    }
    
    /// First value of the response, as the 1.x getters did: the first leaf of the body, whatever the shape (`xPath`) of the dictionary.
    private var firstValue: Any?
    {
        // the one that was written first; without it, as for a JSON, the dictionary is walked
        var current: Any? = self.firstValueSource
        while true {
            if let dict = current as? SOAPEngine.Dictionary {
                // `Body` before `Header`; with attributes the value is under `value`
                current = dict.key("body")?.value ?? dict.key(SOAPEngine.Constants.Strings.value)?.value ?? dict.sorted { $0.key < $1.key }.first?.value
            }
            else if let array = current as? SOAPEngine.Array {
                current = array.first
            }
            else {
                return current
            }
        }
    }
    
    /**
        Version 1.x: the first value of the latest reply, as text, `nil` when it is not a text.
        New code reads the result given by `didComplete` or by the other result APIs.

        Example :

            let s = soap.stringValue()

        - Returns: The value.
     */
    @available(*, deprecated)
    @objc func stringValue() -> String?
    {
        return self.firstValue as? String
    }
    
    /**
        Version 1.x: the first value of the latest reply, as the bytes of the text with `encoding`; without a text, the whole result as JSON.
        New code reads the result given by `didComplete` or by the other result APIs.

        Example :

            let d = soap.dataValue()

        - Returns: The value.
     */
    @available(*, deprecated)
    @objc func dataValue() -> Data?
    {
        return self.stringValue()?.data(using: self.encoding) ?? self.dictResponse?.data
    }
    
    /**
        Version 1.x: the first value of the latest reply, as a date read with `dateFormat`, `nil` when it does not match.
        New code reads the result given by `didComplete` or by the other result APIs.

        Example :

            let date = soap.dateValue()

        - Returns: The value.
     */
    @available(*, deprecated)
    @objc func dateValue() -> Date?
    {
        let formatter = DateFormatter.prepare(format: self.dateFormat)
        return formatter.date(from: empty(self.stringValue()))
    }
    
    /**
        Version 1.x: the first value of the latest reply, as `NSNumber` of `doubleValue()`.
        New code reads the result given by `didComplete` or by the other result APIs.

        Example :

            let n = soap.numberValue()

        - Returns: The value.
     */
    @available(*, deprecated)
    @objc func numberValue() -> NSNumber?
    {
        return NSNumber(value: self.doubleValue())
    }
    
    /// Version 1.x: `true` when the latest reply has no value.
    @available(*, deprecated)
    @objc func isNull() -> Bool
    {
        return self.firstValue == nil
    }
    
    /// Version 1.x: the dictionary of the latest reply. New code uses `didComplete`.
    @available(*, deprecated)
    @objc func dictionaryValue() -> SOAPEngine.Dictionary?
    {
        return self.dictResponse
    }
    
    /// Version 1.x: the values of the dictionary of the latest reply, in no particular order.
    @available(*, deprecated)
    @objc func arrayValue() -> SOAPEngine.Array?
    {
        return self.dictResponse?.array
    }
    
    /// Unavailable.
    @available(*, unavailable)
    @objc func values(to: Any) -> Any?
    {
        return nil
    }
    
    /// Version 1.x: the value of a key path of the latest reply, for example `"User.Name"`. It overrides key-value coding.
    @available(*, deprecated)
    @objc override func value(forKey key: String) -> Any?
    {
        return self.dictResponse?.keyPath(key)
    }
    
    // MARK: - Set Values Functions
    
    /**
        Version 1.x: adds a parameter. Use `setParam(_:forKey:)`.

        Example :

            soap.setParam(10, forKey: "quantity")

        - Parameters:
            - value: the `Int` value.
            - key: XML tag.
     */
    @available(*, deprecated, renamed: "setParam")
    @objc func setIntegerValue(_ value: Int, forKey key: String)
    {
        self.setParam(value, forKey: key)
    }

    /**
        Version 1.x: adds a parameter. Use `setParam(_:forKey:)`.

        Example :

            soap.setParam(10, forKey: "quantity")

        - Parameters:
            - value: the `Float` value.
            - key: XML tag.
     */
    @available(*, deprecated, renamed: "setParam")
    @objc func setFloatValue(_ value: Float, forKey key: String)
    {
        self.setParam(value, forKey: key)
    }

    /**
        Version 1.x: adds a parameter. Use `setParam(_:forKey:)`.

        Example :

            soap.setParam(10, forKey: "quantity")

        - Parameters:
            - value: the `Double` value.
            - key: XML tag.
     */
    @available(*, deprecated, renamed: "setParam")
    @objc func setDoubleValue(_ value: Double, forKey key: String)
    {
        self.setParam(value, forKey: key)
    }
    
    /**
        Version 1.x: adds a parameter. Use `setParam(_:forKey:)`.

        Example :

            soap.setParam(10, forKey: "quantity")

        - Parameters:
            - value: the `Int64` value.
            - key: XML tag.
     */
    @available(*, deprecated, renamed: "setParam")
    @objc func setLongValue(_ value: Int64, forKey key: String)
    {
        self.setParam(value, forKey: key)
    }
    
    #if os(iOS) || os(tvOS) || os(watchOS)

    /**
        Version 1.x form of `setParam`.

        Example :

            soap.setParam(image, forKey: "photo") // image: your UIImage

        - Parameters:
            - image: the image.
            - key: XML tag.
     */
    @available(*, deprecated, renamed: "setParam")
    @objc(setImage:forKey:)
    func setImage(_ image: UIImage?, forKey key: String?)
    {
        self.setParam(image, forKey: key)
    }

    /**
        Version 1.x form of `setParam`.

        Example :

            soap.setParam(image, forKey: "photo") // image: your UIImage

        - Parameters:
            - image: the image.
            - key: XML tag.
            - attributes: attributes of the tag.
     */
    @available(*, deprecated, renamed: "setParam")
    @objc(setImage:forKey:attributes:)
    func setImage(_ image: UIImage?, forKey key: String?, attributes: NSDictionary?)
    {
        self.setParam(image, forKey: key, attributes: attributes as? SOAPEngine.Attributes)
    }
    
    #endif
    
    // The 1.x selectors are declared one by one (no default arguments), because Swift does not export
    // default arguments to Objective-C.

    /**
        Version 1.x form of `setParam`.

        Example :

            soap.setParam("Anna")

        - Parameters:
            - value: value of the parameter.
     */
    @available(*, deprecated, renamed: "setParam")
    @objc(setValue:)
    func setValue(_ value: Any?)
    {
        self.setParam(value)
    }

    /// Overrides the key-value coding method, as version 1.x did: the value is added to the request parameters.
    /// Use `setParam(_:forKey:)`.
    @available(*, deprecated, renamed: "setParam")
    @objc override func setValue(_ value: Any?, forKey key: String?)
    {
        self.setParam(value, forKey: key)
    }

    /**
        Version 1.x form of `setParam`.

        Example :

            soap.setParam("Anna", forKey: "name")

        - Parameters:
            - value: value of the parameter.
            - key: XML tag.
            - attributes: attributes of the tag.
     */
    @available(*, deprecated, renamed: "setParam")
    @objc(setValue:forKey:attributes:)
    func setValue(_ value: Any?, forKey key: String?, attributes: NSDictionary?)
    {
        self.setParam(value, forKey: key, attributes: attributes as? SOAPEngine.Attributes)
    }

    /**
        Version 1.x form of `setParam`.

        Example :

            soap.setParam("Anna", forKey: "name")

        - Parameters:
            - value: value of the parameter.
            - key: XML tag.
            - subKeyName: XML tag of the items.
     */
    @available(*, deprecated, renamed: "setParam")
    @objc(setValue:forKey:subKeyName:)
    func setValue(_ value: Any?, forKey key: String?, subKeyName: String?)
    {
        self.setParam(value, forKey: key, subKeyName: subKeyName)
    }
    
    /**
        Version 1.x form of `setParam`.

        Example :

            soap.setParam("Anna", forKey: "name")

        - Parameters:
            - value: value of the parameter.
            - key: XML tag.
            - subKeyName: XML tag of the items.
            - attributes: attributes of the tag.
     */
    @available(*, deprecated, renamed: "setParam")
    @objc(setValue:forKey:subKeyName:attributes:)
    func setValue(_ value: Any?, forKey key: String?, subKeyName: String?, attributes: NSDictionary?)
    {
        self.setParam(value, forKey: key, subKeyName: subKeyName, attributes: attributes as? SOAPEngine.Attributes)
    }
    
    /// Version 1.x. Use `SOAPEngine.Dictionary(forKey:value:attributes:)`.
    @available(*, deprecated, renamed: "SOAPEngine.Dictionary(forKey:value:attributes:)")
    @objc func dictionary(forKey key: String, value: Any?, attributes: SOAPEngine.Attributes?) -> SOAPEngine.Dictionary
    {
        return SOAPEngine.Dictionary(forKey: key, value: value, attributes: attributes)
    }

    // MARK - Functions
    
    /// Version 1.x. Use `SOAPEngine.share`.
    @available(*, deprecated, renamed: "share")
    @objc static func sharedInstance() -> SOAPEngine { return self.share }

    /// Version 1.x: a new engine. Use `SOAPEngine()`.
    @available(*, deprecated)
    @objc static func manager() -> SOAPEngine { return SOAPEngine() }
    
    /// Version 1.x: it always returns `nil`. Decode the reply with a `Decodable` type.
    @available(*, deprecated, renamed: "toObject")
    @objc func valuesToObject(_ object: Any?) -> Any? { nil }

    // MARK: - Login
    
    /**
        Version 1.x: sets **Basic** authentication.

        Example :

            soap.authorization = SOAPEngine.AuthorizationType(username: "user", password: "secret")

        - Parameters:
            - username: user name.
            - password: password.
        - Returns: Current instance of object.
     */
    @available(*, deprecated, renamed: "SOAPEngine.AuthorizationType(username:password:authorization:)", message: "Use self.authorization = SOAPEngine.AuthorizationType(...)")
    @discardableResult
    @objc(login:password:)
    func login(_ username: String, password: String) -> Self
    {
        self.authorization = SOAPEngine.AuthorizationType(username: username, password: password, authorization: .basic)
        return self
    }

    /**
        Version 1.x: sets **Digest** authentication.

        Example :

            soap.authorization = SOAPEngine.AuthorizationType(username: "user", password: "secret", realm: "example.com")

        - Parameters:
            - username: user name.
            - password: password.
            - realm: Digest realm.
        - Returns: Current instance of object.
     */
    @available(*, deprecated, renamed: "SOAPEngine.AuthorizationType(username:password:realm:)", message: "Use self.authorization = SOAPEngine.AuthorizationType(...)")
    @discardableResult
    @objc(login:password:realm:)
    func login(_ username: String, password: String, realm: String?) -> Self
    {
        self.authorization = SOAPEngine.AuthorizationType(username: username, password: password, realm: realm)
        return self
    }
    
    /**
        Version 1.x: sets the chosen authorization, with the 1.x enumeration.

        Example :

            soap.authorization = SOAPEngine.AuthorizationType(username: "user", password: "secret", authorization: .wssSecurity)

        - Parameters:
            - username: user name.
            - password: password.
            - authorization: authorization type.
        - Returns: Current instance of object.
     */
    @available(*, deprecated, renamed: "SOAPEngine.AuthorizationType(username:password:authorization:)", message: "Use self.authorization = SOAPEngine.AuthorizationType(...)")
    @discardableResult
    @objc(login:password:authorization:)
    func login(_ username: String, password: String, authorization: SOAPAuthorization) -> Self
    {
        self.authorization = SOAPEngine.AuthorizationType(username: username, password: password, authorization: SOAPEngine.Authorization(legacy: authorization))
        return self
    }

    /**
        Version 1.x form that takes the new enumeration (Swift only).

        - Parameters:
            - username: user name.
            - password: password.
            - authorization: authorization type.
        - Returns: Current instance of object.
     */
    @available(*, deprecated, renamed: "SOAPEngine.AuthorizationType(username:password:authorization:)", message: "Use self.authorization = SOAPEngine.AuthorizationType(...)")
    @discardableResult
    @nonobjc
    func login(_ username: String, password: String, authorization: SOAPEngine.Authorization) -> Self
    {
        self.authorization = SOAPEngine.AuthorizationType(username: username, password: password, authorization: authorization)
        return self
    }
    
    /**
        Version 1.x: sets **PayPal** authentication.

        Example :

            soap.authorization = SOAPEngine.AuthorizationType(username: "user", password: "secret", email: "seller@example.com", signature: "sig")

        - Parameters:
            - username: user name.
            - password: password.
            - email: account e-mail.
            - signature: API signature.
        - Returns: Current instance of object.
     */
    @available(*, deprecated, renamed: "SOAPEngine.AuthorizationType(username:password:email:signature:)", message: "Use self.authorization = SOAPEngine.AuthorizationType(...)")
    @discardableResult
    @objc(login:password:email:signature:)
    func login(_ username: String, password: String, email: String, signature: String?) -> Self
    {
        self.authorization = SOAPEngine.AuthorizationType(username: username, password: password, email: email, signature: signature)
        return self
    }
    
    // MARK: - Request URL
    
    /**
        Version 1.x form (Objective-C selector `requestURL:soapAction:value:`). Use `setParam`, `didComplete`, `didFailed` and `requestURL(_:soapAction:)`.

        - Parameters:
            - asmxURL: String or URL of the service.
            - soapAction: SOAPAction name.
            - value: value of a parameter, added before sending.
     */
    @available(*, deprecated)
    @objc(requestURL:soapAction:value:)
    func requestURL(_ asmxURL: Any!, soapAction: String!, value: Any!)
    {
        self.setParam(value)
        self.requestURL(asmxURL, soapAction: soapAction)
    }

    /**
        Version 1.x form (Objective-C selector `requestURL:soapAction:value:forKey:`). Use `setParam`, `didComplete`, `didFailed` and `requestURL(_:soapAction:)`.

        - Parameters:
            - asmxURL: String or URL of the service.
            - soapAction: SOAPAction name.
            - value: value of a parameter, added before sending.
            - forKey: XML tag of the parameter.
     */
    @available(*, deprecated)
    @objc(requestURL:soapAction:value:forKey:)
    func requestURL(_ asmxURL: Any!, soapAction: String!, value: Any!, forKey: String!)
    {
        self.setParam(value, forKey: forKey)
        self.requestURL(asmxURL, soapAction: soapAction)
    }
    
    /**
        Version 1.x form (Objective-C selector `requestURL:soapAction:complete:failWithError:`). Use `setParam`, `didComplete`, `didFailed` and `requestURL(_:soapAction:)`.

        - Parameters:
            - asmxURL: String or URL of the service.
            - soapAction: SOAPAction name.
            - complete: receives status code and result as JSON text.
            - failWithError: receives the error.
     */
    @available(*, deprecated)
    @objc(requestURL:soapAction:complete:failWithError:)
    func requestURL(_ asmxURL: Any!,
                    soapAction: String!,
                    complete: ((Int, String?) -> Void)!,
                    failWithError: ((Error?) -> Void)!)
    {
        self.didComplete({ (value: String?, statusCode) in
            complete?(statusCode, value)
        })
        .didFailed({ (_, error) in
            failWithError?(error)
        })
        .requestURL(asmxURL, soapAction: soapAction)
    }

    /**
        Version 1.x form (Objective-C selector `requestURL:soapAction:value:complete:failWithError:`). Use `setParam`, `didComplete`, `didFailed` and `requestURL(_:soapAction:)`.

        - Parameters:
            - asmxURL: String or URL of the service.
            - soapAction: SOAPAction name.
            - value: value of a parameter, added before sending.
            - complete: receives status code and result as JSON text.
            - failWithError: receives the error.
     */
    @available(*, deprecated)
    @objc(requestURL:soapAction:value:complete:failWithError:)
    func requestURL(_ asmxURL: Any!,
                    soapAction: String!,
                    value: Any!,
                    complete: ((Int, String?) -> Void)!,
                    failWithError: ((Error?) -> Void)!)
    {
        self.setParam(value)
        self.requestURL(asmxURL, soapAction: soapAction, complete: complete, failWithError: failWithError)
    }
    
    /**
        Version 1.x form (Objective-C selector `requestURL:soapAction:value:forKey:complete:failWithError:`). Use `setParam`, `didComplete`, `didFailed` and `requestURL(_:soapAction:)`.

        - Parameters:
            - asmxURL: String or URL of the service.
            - soapAction: SOAPAction name.
            - value: value of a parameter, added before sending.
            - forKey: XML tag of the parameter.
            - complete: receives status code and result as JSON text.
            - failWithError: receives the error.
     */
    @available(*, deprecated)
    @objc(requestURL:soapAction:value:forKey:complete:failWithError:)
    func requestURL(_ asmxURL: Any!,
                    soapAction: String!,
                    value: Any!,
                    forKey: String!,
                    complete: ((Int, String?) -> Void)!,
                    failWithError: ((Error?) -> Void)!)
    {
        self.setParam(value, forKey: forKey)
        self.requestURL(asmxURL, soapAction: soapAction, complete: complete, failWithError: failWithError)
    }
    
    /**
        Version 1.x form (Objective-C selector `requestURL:soapAction:value:forKey:complete:failWithError:receivedDataSize:`). Use `setParam`, `didComplete`, `didFailed` and `requestURL(_:soapAction:)`.

        - Parameters:
            - asmxURL: String or URL of the service.
            - soapAction: SOAPAction name.
            - value: value of a parameter, added before sending.
            - forKey: XML tag of the parameter.
            - complete: receives status code and result as JSON text.
            - failWithError: receives the error.
            - receivedDataSize: bytes received so far and bytes expected.
     */
    @available(*, deprecated)
    @objc(requestURL:soapAction:value:forKey:complete:failWithError:receivedDataSize:)
    func requestURL(_ asmxURL: Any!,
                    soapAction: String!,
                    value: Any!,
                    forKey: String!,
                    complete: ((Int, String?) -> Void)!,
                    failWithError: ((Error?) -> Void)!,
                    receivedDataSize: ((UInt, Int64) -> Void)!)
    {
        self.setParam(value, forKey: forKey)
        self.didReceiveDataSize({ (cur, tot) in
            receivedDataSize?(UInt(clamping: cur), tot)
        })
        self.requestURL(asmxURL, soapAction: soapAction, complete: complete, failWithError: failWithError)
    }

    /**
        Version 1.x form (Objective-C selector `requestURL:soapAction:value:forKey:complete:failWithError:receivedDataSize:sendedDataSize:`). Use `setParam`, `didComplete`, `didFailed` and `requestURL(_:soapAction:)`.

        - Parameters:
            - asmxURL: String or URL of the service.
            - soapAction: SOAPAction name.
            - value: value of a parameter, added before sending.
            - forKey: XML tag of the parameter.
            - complete: receives status code and result as JSON text.
            - failWithError: receives the error.
            - receivedDataSize: bytes received so far and bytes expected.
            - sendedDataSize: bytes of the piece just sent and bytes to send.
     */
    @available(*, deprecated)
    @objc(requestURL:soapAction:value:forKey:complete:failWithError:receivedDataSize:sendedDataSize:)
    func requestURL(_ asmxURL: Any!,
                    soapAction: String!,
                    value: Any!,
                    forKey: String!,
                    complete: ((Int, String?) -> Void)!,
                    failWithError: ((Error?) -> Void)!,
                    receivedDataSize: ((UInt, Int64) -> Void)!,
                    sendedDataSize: ((UInt, UInt) -> Void)!)
    {
        self.setParam(value, forKey: forKey)
        self.didReceiveDataSize({ (cur, tot) in
            receivedDataSize?(UInt(clamping: cur), tot)
        })
        self.replaceSendBlock { (piece, total) in
            sendedDataSize?(UInt(clamping: piece), UInt(clamping: total))
        }
        
        self.requestURL(asmxURL, soapAction: soapAction, complete: complete, failWithError: failWithError)
    }

    /**
        Version 1.x form (Objective-C selector `requestURL:soapAction:value:forKey:complete:failWithError:receivedProgress:sendedProgress:`). Use `setParam`, `didComplete`, `didFailed` and `requestURL(_:soapAction:)`.

        - Parameters:
            - asmxURL: String or URL of the service.
            - soapAction: SOAPAction name.
            - value: value of a parameter, added before sending.
            - forKey: XML tag of the parameter.
            - complete: receives status code and result as JSON text.
            - failWithError: receives the error.
            - receivedProgress: download progress.
            - sendedProgress: upload progress.
     */
    @available(*, deprecated)
    @objc(requestURL:soapAction:value:forKey:complete:failWithError:receivedProgress:sendedProgress:)
    func requestURL(_ asmxURL: Any!,
                    soapAction: String!,
                    value: Any!,
                    forKey: String!,
                    complete: ((Int, String?) -> Void)!,
                    failWithError: ((Error?) -> Void)!,
                    receivedProgress: ((Progress?) -> Void)!,
                    sendedProgress: ((Progress?) -> Void)!)
    {
        self.setParam(value, forKey: forKey)
        self.didReceivedProgress({ (progress) in
            receivedProgress?(progress)
        })
        .didSendedProgress({ (progress) in
            sendedProgress?(progress)
        })
        
        self.requestURL(asmxURL, soapAction: soapAction, complete: complete, failWithError: failWithError)
    }
    
    // MARK: Request URL with Dictionary

    /**
        Version 1.x form (Objective-C selector `requestURL:soapAction:completeWithDictionary:failWithError:`). Use `setParam`, `didComplete`, `didFailed` and `requestURL(_:soapAction:)`.

        - Parameters:
            - asmxURL: String or URL of the service.
            - soapAction: SOAPAction name.
            - completeWithDictionary: receives status code and result as a dictionary.
            - failWithError: receives the error.
     */
    @available(*, deprecated)
    @objc(requestURL:soapAction:completeWithDictionary:failWithError:)
    func requestURL(_ asmxURL: Any!,
                    soapAction: String!,
                    completeWithDictionary: ((Int, [AnyHashable : Any]?) -> Void)!,
                    failWithError: ((Error?) -> Void)!)
    {
        self.didComplete({ (dict: SOAPEngine.Dictionary?, statusCode) in
            completeWithDictionary?(statusCode, dict)
        })
        .didFailed({ (_, error) in
            failWithError?(error)
        })
        .requestURL(asmxURL, soapAction: soapAction)
    }

    /**
        Version 1.x form (Objective-C selector `requestURL:soapAction:value:completeWithDictionary:failWithError:`). Use `setParam`, `didComplete`, `didFailed` and `requestURL(_:soapAction:)`.

        - Parameters:
            - asmxURL: String or URL of the service.
            - soapAction: SOAPAction name.
            - value: value of a parameter, added before sending.
            - completeWithDictionary: receives status code and result as a dictionary.
            - failWithError: receives the error.
     */
    @available(*, deprecated)
    @objc(requestURL:soapAction:value:completeWithDictionary:failWithError:)
    func requestURL(_ asmxURL: Any!,
                    soapAction: String!,
                    value: Any!,
                    completeWithDictionary: ((Int, [AnyHashable : Any]?) -> Void)!,
                    failWithError: ((Error?) -> Void)!)
    {
        self.setParam(value)
        self.requestURL(asmxURL, soapAction: soapAction, completeWithDictionary: completeWithDictionary, failWithError: failWithError)
    }
    
    /**
        Version 1.x form (Objective-C selector `requestURL:soapAction:value:forKey:completeWithDictionary:failWithError:`). Use `setParam`, `didComplete`, `didFailed` and `requestURL(_:soapAction:)`.

        - Parameters:
            - asmxURL: String or URL of the service.
            - soapAction: SOAPAction name.
            - value: value of a parameter, added before sending.
            - forKey: XML tag of the parameter.
            - completeWithDictionary: receives status code and result as a dictionary.
            - failWithError: receives the error.
     */
    @available(*, deprecated)
    @objc(requestURL:soapAction:value:forKey:completeWithDictionary:failWithError:)
    func requestURL(_ asmxURL: Any!,
                    soapAction: String!,
                    value: Any!,
                    forKey: String!,
                    completeWithDictionary: ((Int, [AnyHashable : Any]?) -> Void)!,
                    failWithError: ((Error?) -> Void)!)
    {
        self.setParam(value, forKey: forKey)
        self.requestURL(asmxURL, soapAction: soapAction, completeWithDictionary: completeWithDictionary, failWithError: failWithError)
    }

    /**
        Version 1.x form (Objective-C selector `requestURL:soapAction:value:forKey:completeWithDictionary:failWithError:receivedDataSize:`). Use `setParam`, `didComplete`, `didFailed` and `requestURL(_:soapAction:)`.

        - Parameters:
            - asmxURL: String or URL of the service.
            - soapAction: SOAPAction name.
            - value: value of a parameter, added before sending.
            - forKey: XML tag of the parameter.
            - completeWithDictionary: receives status code and result as a dictionary.
            - failWithError: receives the error.
            - receivedDataSize: bytes received so far and bytes expected.
     */
    @available(*, deprecated)
    @objc(requestURL:soapAction:value:forKey:completeWithDictionary:failWithError:receivedDataSize:)
    func requestURL(_ asmxURL: Any!,
                    soapAction: String!,
                    value: Any!,
                    forKey: String!,
                    completeWithDictionary: ((Int, [AnyHashable : Any]?) -> Void)!,
                    failWithError: ((Error?) -> Void)!,
                    receivedDataSize: ((UInt, Int64) -> Void)!)
    {
        self.setParam(value, forKey: forKey)
        self.didReceiveDataSize({ (cur, tot) in
            receivedDataSize?(UInt(clamping: cur), tot)
        })
        self.requestURL(asmxURL, soapAction: soapAction, completeWithDictionary: completeWithDictionary, failWithError: failWithError)
    }

    /**
        Version 1.x form (Objective-C selector `requestURL:soapAction:value:forKey:completeWithDictionary:failWithError:receivedProgress:`). Use `setParam`, `didComplete`, `didFailed` and `requestURL(_:soapAction:)`.

        - Parameters:
            - asmxURL: String or URL of the service.
            - soapAction: SOAPAction name.
            - value: value of a parameter, added before sending.
            - forKey: XML tag of the parameter.
            - completeWithDictionary: receives status code and result as a dictionary.
            - failWithError: receives the error.
            - receivedProgress: download progress.
     */
    @available(*, deprecated)
    @objc(requestURL:soapAction:value:forKey:completeWithDictionary:failWithError:receivedProgress:)
    func requestURL(_ asmxURL: Any!,
                    soapAction: String!,
                    value: Any!,
                    forKey: String!,
                    completeWithDictionary: ((Int, [AnyHashable : Any]?) -> Void)!,
                    failWithError: ((Error?) -> Void)!,
                    receivedProgress: ((Progress?) -> Void)!)
    {
        self.setParam(value, forKey: forKey)
        self.didReceivedProgress({ (progress) in
            receivedProgress?(progress)
        })
        self.requestURL(asmxURL, soapAction: soapAction, completeWithDictionary: completeWithDictionary, failWithError: failWithError)
    }
    
    /**
        Version 1.x form (Objective-C selector `requestURL:soapAction:value:forKey:completeWithDictionary:failWithError:receivedDataSize:sendedDataSize:`). Use `setParam`, `didComplete`, `didFailed` and `requestURL(_:soapAction:)`.

        - Parameters:
            - asmxURL: String or URL of the service.
            - soapAction: SOAPAction name.
            - value: value of a parameter, added before sending.
            - forKey: XML tag of the parameter.
            - completeWithDictionary: receives status code and result as a dictionary.
            - failWithError: receives the error.
            - receivedDataSize: bytes received so far and bytes expected.
            - sendedDataSize: bytes of the piece just sent and bytes to send.
     */
    @available(*, deprecated)
    @objc(requestURL:soapAction:value:forKey:completeWithDictionary:failWithError:receivedDataSize:sendedDataSize:)
    func requestURL(_ asmxURL: Any!,
                    soapAction: String!,
                    value: Any!,
                    forKey: String!,
                    completeWithDictionary: ((Int, [AnyHashable : Any]?) -> Void)!,
                    failWithError: ((Error?) -> Void)!,
                    receivedDataSize: ((UInt, Int64) -> Void)!,
                    sendedDataSize: ((UInt, UInt) -> Void)!)
    {
        self.setParam(value, forKey: forKey)
        self.didReceiveDataSize({ (cur, tot) in
            receivedDataSize?(UInt(clamping: cur), tot)
        })
        self.replaceSendBlock { (piece, total) in
            sendedDataSize?(UInt(clamping: piece), UInt(clamping: total))
        }
        
        self.requestURL(asmxURL, soapAction: soapAction, completeWithDictionary: completeWithDictionary, failWithError: failWithError)
    }

    /**
        Version 1.x form (Objective-C selector `requestURL:soapAction:value:forKey:completeWithDictionary:failWithError:receivedProgress:sendedProgress:`). Use `setParam`, `didComplete`, `didFailed` and `requestURL(_:soapAction:)`.

        - Parameters:
            - asmxURL: String or URL of the service.
            - soapAction: SOAPAction name.
            - value: value of a parameter, added before sending.
            - forKey: XML tag of the parameter.
            - completeWithDictionary: receives status code and result as a dictionary.
            - failWithError: receives the error.
            - receivedProgress: download progress.
            - sendedProgress: upload progress.
     */
    @available(*, deprecated)
    @objc(requestURL:soapAction:value:forKey:completeWithDictionary:failWithError:receivedProgress:sendedProgress:)
    func requestURL(_ asmxURL: Any!,
                    soapAction: String!,
                    value: Any!,
                    forKey: String!,
                    completeWithDictionary: ((Int, [AnyHashable : Any]?) -> Void)!,
                    failWithError: ((Error?) -> Void)!,
                    receivedProgress: ((Progress?) -> Void)!,
                    sendedProgress: ((Progress?) -> Void)!)
    {
        self.setParam(value, forKey: forKey)
        self.didReceivedProgress({ (progress) in
            receivedProgress?(progress)
        })
        .didSendedProgress({ (progress) in
            sendedProgress?(progress)
        })
        
        self.requestURL(asmxURL, soapAction: soapAction, completeWithDictionary: completeWithDictionary, failWithError: failWithError)
    }
    
    // MARK: - Request URL Sync
    
    /**
        Version 1.x form (Objective-C selector `syncRequestURL:soapAction:error:`). Use `setParam` and the generic `syncRequestURL`.

        - Parameters:
            - asmxURL: String or URL of the service.
            - soapAction: SOAPAction name.
        - Returns: The result as a dictionary, empty when there is none.
        - Throws: The failure of the call.
     */
    @available(*, deprecated)
    @objc(syncRequestURL:soapAction:error:)
    func syncRequestURL(_ asmxURL: Any!, soapAction: String!) throws -> [AnyHashable: Any]
    {
        let result: SOAPEngine.Dictionary? = try self.syncRequestURL(asmxURL as Any, soapAction: soapAction ?? "")
        return result ?? [:]
    }
    
    /**
        Version 1.x form (Objective-C selector `syncRequestURL:soapAction:value:error:`). Use `setParam` and the generic `syncRequestURL`.

        - Parameters:
            - asmxURL: String or URL of the service.
            - soapAction: SOAPAction name.
            - value: value of a parameter, added before sending.
        - Returns: The result as a dictionary, empty when there is none.
        - Throws: The failure of the call.
     */
    @available(*, deprecated)
    @objc(syncRequestURL:soapAction:value:error:)
    func syncRequestURL(_ asmxURL: Any!, soapAction: String!, value: Any!) throws -> [AnyHashable: Any]
    {
        self.setParam(value)
        return try self.syncRequestURL(asmxURL, soapAction: soapAction ?? "")
    }
    
    /**
        Version 1.x form (Objective-C selector `syncRequestURL:soapAction:value:forKey:error:`). Use `setParam` and the generic `syncRequestURL`.

        - Parameters:
            - asmxURL: String or URL of the service.
            - soapAction: SOAPAction name.
            - value: value of a parameter, added before sending.
            - forKey: XML tag of the parameter.
        - Returns: The result as a dictionary, empty when there is none.
        - Throws: The failure of the call.
     */
    @available(*, deprecated)
    @objc(syncRequestURL:soapAction:value:forKey:error:)
    func syncRequestURL(_ asmxURL: Any!, soapAction: String!, value: Any!, forKey: String!) throws -> [AnyHashable: Any]
    {
        self.setParam(value, forKey: forKey)
        return try self.syncRequestURL(asmxURL, soapAction: soapAction ?? "")
    }
    
    // MARK: - Request WSDL
    
    /**
        Version 1.x form (Objective-C selector `requestWSDL:operation:`). Use `requestURL(_:soapAction:)` with the WSDL address and the operation name as `soapAction`.

        - Parameters:
            - wsdlURL: String or URL of the WSDL.
            - operation: operation name.
     */
    @available(*, deprecated, message: "Use requestURL(_:soapAction:) with the WSDL url.")
    @objc(requestWSDL:operation:)
    func requestWSDL(_ wsdlURL: Any!, operation: String!)
    {
        self.startWSDL(wsdlURL as Any, operation: operation ?? "")
    }
    
    /**
        Version 1.x form (Objective-C selector `requestWSDL:operation:completeWithDictionary:failWithError:`). Use `requestURL(_:soapAction:)` with the WSDL address and the operation name as `soapAction`.

        - Parameters:
            - wsdlURL: String or URL of the WSDL.
            - operation: operation name.
            - completeWithDictionary: receives status code and result as a dictionary.
            - failWithError: receives the error.
     */
    @available(*, deprecated)
    @objc(requestWSDL:operation:completeWithDictionary:failWithError:)
    func requestWSDL(_ wsdlURL: Any!,
                     operation: String!,
                     completeWithDictionary: ((Int, [AnyHashable : Any]?) -> Void)!,
                     failWithError: ((Error?) -> Void)!)
    {
        self.didComplete({ (dict: SOAPEngine.Dictionary?, statusCode) in
            completeWithDictionary?(statusCode, dict)
        })
        .didFailed({ (_, error) in
            failWithError?(error)
        })
        .startWSDL(wsdlURL as Any, operation: operation ?? "")
    }

    /**
        Version 1.x form (Objective-C selector `requestWSDL:operation:value:completeWithDictionary:failWithError:`). Use `requestURL(_:soapAction:)` with the WSDL address and the operation name as `soapAction`.

        - Parameters:
            - wsdlURL: String or URL of the WSDL.
            - operation: operation name.
            - value: value of a parameter, added before sending.
            - completeWithDictionary: receives status code and result as a dictionary.
            - failWithError: receives the error.
     */
    @available(*, deprecated)
    @objc(requestWSDL:operation:value:completeWithDictionary:failWithError:)
    func requestWSDL(_ wsdlURL: Any!,
                     operation: String!,
                     value: Any!,
                     completeWithDictionary: ((Int, [AnyHashable : Any]?) -> Void)!,
                     failWithError: ((Error?) -> Void)!)
    {
        self.setParam(value)
        self.requestWSDL(wsdlURL, operation: operation, completeWithDictionary: completeWithDictionary, failWithError: failWithError)
    }

    /**
        Version 1.x form (Objective-C selector `requestWSDL:operation:value:forKey:completeWithDictionary:failWithError:`). Use `requestURL(_:soapAction:)` with the WSDL address and the operation name as `soapAction`.

        - Parameters:
            - wsdlURL: String or URL of the WSDL.
            - operation: operation name.
            - value: value of a parameter, added before sending.
            - forKey: XML tag of the parameter.
            - completeWithDictionary: receives status code and result as a dictionary.
            - failWithError: receives the error.
     */
    @available(*, deprecated)
    @objc(requestWSDL:operation:value:forKey:completeWithDictionary:failWithError:)
    func requestWSDL(_ wsdlURL: Any!,
                     operation: String!,
                     value: Any!,
                     forKey: String!,
                     completeWithDictionary: ((Int, [AnyHashable : Any]?) -> Void)!,
                     failWithError: ((Error?) -> Void)!)
    {
        self.setParam(value, forKey: forKey)
        self.requestWSDL(wsdlURL, operation: operation, completeWithDictionary: completeWithDictionary, failWithError: failWithError)
    }

    // MARK: - Properties forwarded to the 2.0 objects

    /// Version 1.x property, forwarded to `authorization.type`.
    @available(*, deprecated, renamed: "authorization.type")
    @objc var authorizationMethod: SOAPAuthorization
    {
        get {
            switch self.authorization.type {
            case .none:                 return .SOAP_AUTH_NONE
            case .basic:                return .SOAP_AUTH_BASIC
            case .basicAuth:            return .SOAP_AUTH_BASICAUTH
            case .digest, .digest_RCF2617: return .SOAP_AUTH_DIGEST
            case .wssSecurity:          return .SOAP_AUTH_WSSECURITY
            case .wssSecurityText:      return .SOAP_AUTH_WSSECURITY_TEXT
            case .custom:               return .SOAP_AUTH_CUSTOM
            case .paypal:               return .SOAP_AUTH_PAYPAL
            default:                    return .SOAP_AUTH_TOKEN
            }
        }
        set {
            self.authorization.type = SOAPEngine.Authorization(legacy: newValue)
        }
    }

    /// Version 1.x property, forwarded to `authorization.username`.
    @available(*, deprecated, renamed: "authorization.username")
    @objc var username: String?
    {
        get { return self.authorization.username }
        set { self.authorization.username = newValue }
    }

    /// Version 1.x property, forwarded to `authorization.password`.
    @available(*, deprecated, renamed: "authorization.password")
    @objc var password: String?
    {
        get { return self.authorization.password }
        set { self.authorization.password = newValue }
    }

    /// Version 1.x property, forwarded to `authorization.realm`.
    @available(*, deprecated, renamed: "authorization.realm")
    @objc var realm: String?
    {
        get { return self.authorization.realm }
        set { self.authorization.realm = newValue }
    }

    /// Version 1.x property, forwarded to `authorization.email`.
    @available(*, deprecated, renamed: "authorization.email")
    @objc var email: String?
    {
        get { return self.authorization.email }
        set { self.authorization.email = newValue }
    }

    /// Version 1.x property, forwarded to `authorization.signature`.
    @available(*, deprecated, renamed: "authorization.signature")
    @objc var signature: String?
    {
        get { return self.authorization.signature }
        set { self.authorization.signature = newValue }
    }

    /// Version 1.x property, forwarded to `authorization.token`.
    @available(*, deprecated, renamed: "authorization.token")
    @objc var token: String?
    {
        get { return self.authorization.token }
        set { self.authorization.token = newValue }
    }

    /// The certificate used for the server communication: the first of type `default` or `pinning`.
    private var legacyCertificate: SOAPEngine.Certificate?
    {
        return self.certificates.first(where: { $0.type == .default || $0.type == .pinning })
    }

    /// Same as `legacyCertificate`, the certificate is created when missing.
    private func legacyCertificate(creating value: Any?) -> SOAPEngine.Certificate?
    {
        if let certificate = self.legacyCertificate {
            return certificate
        }
        
        // nothing to forward and no certificate to change
        if value == nil {
            return nil
        }
        
        let certificate = SOAPEngine.Certificate()
        self.certificates.append(certificate)
        return certificate
    }

    /// Version 1.x: file of the first certificate of type `.default` or `.pinning`. Use `certificates`.
    @available(*, deprecated, renamed: "certificates")
    @objc var clientCertificateName: String?
    {
        get { return self.legacyCertificate?.fileName }
        set { self.legacyCertificate(creating: newValue)?.fileName = newValue }
    }

    /// Name of `clientCertificateName` in version 1.x (typo). Use `certificates`.
    @available(*, deprecated, renamed: "certificates")
    @objc var clientCerficateName: String?
    {
        get { return self.clientCertificateName }
        set { self.clientCertificateName = newValue }
    }

    /// Version 1.x: password of that certificate. Use `certificates`.
    @available(*, deprecated, renamed: "certificates")
    @objc var clientCertificatePassword: String?
    {
        get { return self.legacyCertificate?.password }
        set { self.legacyCertificate(creating: newValue)?.password = newValue }
    }

    /// Version 1.x: type of that certificate, default or pinning. Use `certificates`.
    @available(*, deprecated, renamed: "certificates")
    @objc var clientCertificateMode: SOAPCertificate
    {
        get {
            return self.legacyCertificate?.type == .pinning ? .SOAP_CERTIFICATE_PINNING : .SOAP_CERTIFICATE_DEFAULT
        }
        set {
            // the default mode needs no certificate
            self.legacyCertificate(creating: newValue == .SOAP_CERTIFICATE_PINNING ? newValue : nil)?.type = newValue == .SOAP_CERTIFICATE_PINNING ? .pinning : .default
        }
    }

    /// 1.x switch of the AES256 encryption: in 2.0 it is active when `encryptionPassword` is set.
    @available(*, deprecated, message: "Just set the `encryptionPassword` property to activate the AES256 encoding.")
    @objc var encryptionType: SOAPEnryption
    {
        get {
            let isOn = self.legacyEncryption ?? (empty(self.encryptionPassword).count > 0)
            return isOn ? .SOAP_ENCRYPT_AES256 : .SOAP_ENCRYPT_NONE
        }
        set {
            self.legacyEncryption = newValue != .SOAP_ENCRYPT_NONE
        }
    }

    /// `true` names two items of arrays as 1.x did, when there is no sub-key: binary data is a `string` instead of
    /// `base64Binary`, and a boolean is the `double` 1 or 0 instead of `boolean` `true` or `false`.
    ///
    /// - Note: Sets this property before using _setParam_ method.
    @available(*, deprecated, message: "Only for services that need the XML of 1.x: ask for `base64Binary` and `boolean` items.")
    @objc var legacyArrayItemNames: Bool
    {
        get { return self.usesLegacyArrayItemNames }
        set { self.usesLegacyArrayItemNames = newValue }
    }
}
