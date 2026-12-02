//
//  UIImage.swift
//  SOAPEngine
//
//  Created by Priore on 11/04/2020.
//  Copyright © 2012-2026 Priore.
//  Licensed under the Apache License 2.0. See LICENSE.md.
//

#if os(iOS) || os(tvOS) || os(watchOS)

import  UIKit
import Foundation

internal extension UIImage {
    
    /// The image as a PNG file.
    var data: Data? {
        return self.pngData()
    }
        
}

#elseif os(OSX)

import AppKit

internal extension NSImage {
    
    /// The image as a PNG file.
    var data: Data? {
        guard let tiff = self.tiffRepresentation, let bitmap = NSBitmapImageRep(data: tiff) else {
            return nil
        }
        
        return bitmap.representation(using: .png, properties: [:])
    }
        
}

#endif
