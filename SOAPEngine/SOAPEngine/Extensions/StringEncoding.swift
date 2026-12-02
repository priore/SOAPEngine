//
//  StringEncoding.swift
//  SOAPEngine
//
//  Created by Priore on 25/04/2020.
//  Copyright © 2012-2026 Priore.
//  Licensed under the Apache License 2.0. See LICENSE.md.
//

import Foundation

internal extension String.Encoding
{
    /// Name of the encoding as written in XML and in HTTP headers; `utf-8` for the others.
    var stringValue: String
    {
        switch self {
            case .isoLatin1:
                return "iso-8859-1"
            case .utf16:
                return "utf-16"
            case .utf16BigEndian:
                return "utf-16be"
            case .utf16LittleEndian:
                return "utf-16le"
            case .utf32:
                return "utf-32"
            case .utf32BigEndian:
                return "utf-32be"
            case .utf32LittleEndian:
                return "utf-32le"
            default:
                return "utf-8"
        }
    }
}
