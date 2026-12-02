//
//  AES.swift
//  SOAPEngine
//
//  AES256 of the parameter and response values (`encryptionPassword`).
//
//  Copyright © 2012-2026 Priore.
//  Licensed under the Apache License 2.0. See LICENSE.md.
//

import Foundation
import CommonCrypto
import CryptoKit

@objc public extension SOAPEngine
{
    /**
        Block mode of the AES256 encryption. The key is always the SHA-256 of `encryptionPassword`.

        Example :

            soap.encryptionPassword = "secret"
            soap.encryptionMode = .cbc
     */
    @objc enum EncryptionMode: Int
    {
        /// The format of version 1.x: equal values give equal ciphertexts.
        case ecb
        /// A random IV for every value, sent before the ciphertext: the server must expect it.
        case cbc
    }
}

/// AES256 (PKCS7 padding) of a single value, with the SHA-256 of the password as key.
internal struct AESCipher
{
    /// SHA-256 of the password.
    private let key: Data
    /// Block mode of every value.
    private let mode: SOAPEngine.EncryptionMode
    /// Encoding of the clear text that is not UTF-8.
    private let encoding: String.Encoding

    /// Tells two encryptions apart: the same key and mode give the same value. A hash: no copy of the key is kept.
    var fingerprint: Data { return Data(SHA256.hash(data: self.key + Data([self.mode == .cbc ? 1 : 0]))) }

    /// A cipher with a key already derived.
    init(key: Data, mode: SOAPEngine.EncryptionMode, encoding: String.Encoding = .utf8)
    {
        self.key = key
        self.mode = mode
        self.encoding = encoding
    }

    /// `nil` without a password: the values are sent and read as they are.
    init?(password: String?, mode: SOAPEngine.EncryptionMode, encoding: String.Encoding = .utf8)
    {
        guard let password = password, !password.isEmpty else {
            return nil
        }
        let bytes = Data(password.utf8)
        var digest = [UInt8](repeating: 0, count: Int(CC_SHA256_DIGEST_LENGTH))
        bytes.withUnsafeBytes { _ = CC_SHA256($0.baseAddress, CC_LONG(bytes.count), &digest) }
        self.key = Data(digest)
        self.mode = mode
        self.encoding = encoding
    }

    /// Base64 ciphertext. A failure gives an empty text, never the clear value, and the request being written is not sent.
    func encrypt(_ data: Data) -> String
    {
        var iv = Data()
        if mode == .cbc {
            var random = [UInt8](repeating: 0, count: kCCBlockSizeAES128)
            guard SecRandomCopyBytes(kSecRandomDefault, random.count, &random) == errSecSuccess else {
                return self.failedValue()
            }
            iv = Data(random)
        }
        guard let encrypted = crypt(CCOperation(kCCEncrypt), data, iv: iv) else {
            return self.failedValue()
        }
        return (iv + encrypted).base64EncodedString()
    }

    /// What `encrypt` gives when it fails.
    private func failedValue() -> String
    {
        recordInvalidXML("A value cannot be encrypted: the request was not sent!")
        return ""
    }

    /// Clear text of a base64 ciphertext. As in 1.x, a value that cannot be decrypted gives nothing.
    func decrypt(_ text: String) -> String
    {
        guard var data = Data(base64Encoded: text, options: .ignoreUnknownCharacters) else {
            return ""
        }
        var iv = Data()
        if mode == .cbc {
            iv = Data(data.prefix(kCCBlockSizeAES128))
            data = Data(data.dropFirst(kCCBlockSizeAES128))
        }
        // whole blocks only: `CCCrypt` does not reliably reject the others and may return stray bytes
        guard !data.isEmpty, data.count % kCCBlockSizeAES128 == 0, let clear = crypt(CCOperation(kCCDecrypt), data, iv: iv) else {
            return ""
        }
        // UTF-8 as in 1.x; a server may also encrypt in the encoding of the messages
        return String(data: clear, encoding: .utf8) ?? String(data: clear, encoding: self.encoding) ?? ""
    }

    /// One pass of `CCCrypt`, `nil` when it fails.
    private func crypt(_ operation: CCOperation, _ input: Data, iv: Data) -> Data?
    {
        let options = CCOptions(kCCOptionPKCS7Padding | (mode == .ecb ? kCCOptionECBMode : 0))
        // `map`: `[UInt8](data)` also matches the throwing `Decodable` initializer
        let source = input.map { $0 }, keyBytes = key.map { $0 }, ivBytes = iv.map { $0 }
        var output = [UInt8](repeating: 0, count: source.count + kCCBlockSizeAES128)
        var length = 0
        let status = CCCrypt(operation, CCAlgorithm(kCCAlgorithmAES), options,
                             keyBytes, keyBytes.count,
                             mode == .ecb ? nil : ivBytes,
                             source, source.count,
                             &output, output.count, &length)
        return status == CCCryptorStatus(kCCSuccess) ? Data(output.prefix(length)) : nil
    }
}
