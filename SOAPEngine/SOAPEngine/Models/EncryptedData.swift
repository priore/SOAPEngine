//
//  EncryptedData.swift
//  SOAPEngine iOS
//
//  Created by Priore on 07/05/2020.
//  Copyright © 2012-2026 Priore.
//  Licensed under the Apache License 2.0. See LICENSE.md.
//

import Foundation

/// Short name of `SOAPEngine.EncryptedData`. Unavailable.
@available(*, unavailable, message: "Per-parameter encryption is not implemented (the value would be sent in clear): set `encryptionPassword` to encrypt the parameter values (AES256).")
public typealias Encrypted = SOAPEngine.EncryptedData

@objc public extension SOAPEngine
{
    /// Defines a type of data to be encrypted.
    @available(*, unavailable, message: "Per-parameter encryption is not implemented (the value would be sent in clear): set `encryptionPassword` to encrypt the parameter values (AES256).")
    @objc class EncryptedData: NSObject
    {
        /// Types of XML element to be encrypted.
        @objc public enum DataType: Int
        {
            /// Encrypting an XML Element.
            case element
            /// Encrypting XML Element Content (Character Data).
            case content
        }
        
        /// Unique identification to use for XML *DataReference* tag in the header section.
        internal var id: String
        
        /// Type of data to be encrypted.
        @objc public var type: DataType = .element
        
        /**
            Data to encrypt.
         
            Can be any value, simple value, dictionary or a complex object.
         */
        @objc public var value: Any?
        
        
        /// Creates an empty object with a new `id`.
        @objc public override init() {
            self.id = String.uuid
        }
        
        /// Initizlize a new encrypted data object with values.
        @objc public convenience init(value: Any?) {
            self.init()
            
            self.value = value
        }

    }
}
