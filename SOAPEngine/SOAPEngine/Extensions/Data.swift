//
//  Data.swift
//  SOAPEngine
//
//  Created by Priore on 07/04/2018.
//  Copyright © 2012-2026 Priore.
//  Licensed under the Apache License 2.0. See LICENSE.md.
//

import Foundation
import CryptoKit
import CommonCrypto

/// The bytes of `text`, one for each character (Latin-1).
private func bytes(_ text: String) -> [UInt8]
{
    return text.unicodeScalars.map { UInt8(truncatingIfNeeded: $0.value) }
}

/// Content types by the bytes that the data must hold, each at its position. The first one that matches wins, so a more
/// specific signature comes before a shorter one.
private let dataSignatures: [(parts: [(offset: Int, bytes: [UInt8])], type: String)] = {
    /// One text, at `offset` bytes from the start.
    func one(_ text: String, _ type: String, at offset: Int = 0) -> ([(offset: Int, bytes: [UInt8])], String)
    {
        return ([(offset, bytes(text))], type)
    }
    /// A container: its own name first, what it holds at byte 8.
    func two(_ container: String, _ content: String, _ type: String) -> ([(offset: Int, bytes: [UInt8])], String)
    {
        return ([(0, bytes(container)), (8, bytes(content))], type)
    }
    return [
        one("\u{89}PNG", "image/png"),
        one("\u{FF}\u{D8}\u{FF}", "image/jpeg"),
        one("GIF87a", "image/gif"),
        one("GIF89a", "image/gif"),
        one("II*\u{0}", "image/tiff"),
        one("MM\u{0}*", "image/tiff"),
        one("8BPS", "image/vnd.adobe.photoshop"),
        two("RIFF", "WEBP", "image/webp"),
        two("RIFF", "WAVE", "audio/x-wav"),
        two("RIFF", "AVI ", "video/x-msvideo"),
        two("FORM", "AIFF", "audio/x-aiff"),
        one("MThd", "audio/midi"),
        one("%PDF-", "application/pdf"),
        one("{\\rtf1", "application/rtf"),
        one("<?xml", "application/xml"),
        one("{\"", "application/json"),
        one("7z\u{BC}\u{AF}\u{27}\u{1C}", "application/x-7z-compressed"),
        one("Rar!", "application/x-rar-compressed"),
        one("PK\u{3}\u{4}", "application/zip"),
        one("BZh", "application/x-bzip2"),
        one("MSCF", "application/vnd.ms-cab-compressed"),
        one("ITSF", "application/vnd.ms-htmlhelp"),
        one("!<arch>", "application/x-debian-package"),
        one("ustar", "application/x-tar", at: 257),
        one("\u{CA}\u{FE}\u{BA}\u{BE}", "application/java-vm"),
        one("CWS", "application/x-shockwave-flash"),
        one("FWS", "application/x-shockwave-flash"),
        one("wOFF", "application/x-font-woff"),
        one("wOF2", "application/x-font-woff"),
        one("Received:", "message/rfc822"),
        one("MZ", "application/x-msdownload"),
        one("BM", "image/bmp")
    ]
}()

internal extension Decodable
{
    /// Decodes the object from JSON data.
    init(_ data: Data) throws {
        self = try JSONDecoder().decode(Self.self, from: data)
    }
}

internal extension Data
{
    // MARK: - Properties
    
    /// Return a BASE64 encoded string.
    var base64: String
    {
        return self.base64EncodedString(options: Data.Base64EncodingOptions(rawValue: 0))
    }
    
    /// Return a HEX encoded string.
    var hex: String
    {
        return self.map { String(format: "%02hhx", $0) }.joined()
    }
    
    /// Return MD5 hash.
    var md5: Data
    {
        let digest = Insecure.MD5.hash(data: self)
        return Data(digest)
    }

    /// Return SHA1 hash.
    var sha1: Data
    {
        let digest = Insecure.SHA1.hash(data: self)
        return Data(digest)
    }

    /// Returns the content type of the data.
    var contentType: String {
        let found = dataSignatures.first { signature in
            signature.parts.allSatisfy { self.dropFirst($0.offset).starts(with: $0.bytes) }
        }
        return found?.type ?? SOAPEngine.Constants.MTOM.octetStream
    }

    // MARK: - Functions

    /// Return string.
    func string(encoding: String.Encoding) -> String?
    {
        return String(data: self, encoding: encoding)
    }
    
    /// Split data in to array.
    func split(separator: Data?) -> [Data]
    {
        var ret: [Data] = []
        
        if let data = separator {
            var searchRange = 0..<self.count
            
            // find start of occurrence
            while
                let startRange = self.range(of: data, options: [], in: searchRange),
                startRange.upperBound < self.count,
                let endRange = self.range(of: data, options: [], in: startRange.upperBound..<self.count)
            {
                let subdata = self.subdata(in: startRange.upperBound..<endRange.lowerBound)
                ret.append(subdata)
                
                searchRange = endRange.lowerBound..<self.count
            }
        }
        
        return ret
    }
    
    /// Split data in to array.
    func split(separator: String, encoding: String.Encoding) -> [Data]
    {
        let data = separator.data(using: encoding)
        return split(separator: data)
    }
    
    /// Appends the specific string to then current data.
    /// - Throws: when the encoding cannot write the string: a request without that text must not be sent.
    mutating func append(string: String, encoding: String.Encoding) throws
    {
        guard let data = string.data(using: encoding) else {
            throw NSError(domain: SOAPEngine.Constants.Strings.SOAPDomain, code: NSURLErrorCannotDecodeRawData,
                          userInfo: [NSLocalizedDescriptionKey: "The request cannot be written with this encoding!"])
        }
        self.append(data)
    }
    
    /// Decode data in to a codable model.
    func toObject<T>() throws -> T?
    {
        let decode = T.self as? Decodable.Type
        assert(decode != nil, "Requires that '\(T.self)' conform to 'Decodable'.")
        return try decode?.init(self) as? T
    }
}
