//
//  DateFormatter.swift
//  SOAPEngine
//
//  Created by Priore on 07/04/2018.
//  Copyright © 2012-2026 Priore.
//  Licensed under the Apache License 2.0. See LICENSE.md.
//

import Foundation

internal extension DateFormatter
{
    /// Thread-Safe DateFormatter.
    static var dateFormatter: DateFormatter
    {
        let dict = Thread.current.threadDictionary
        var formatter = dict["SOAPDateFormatter"] as? DateFormatter
        if formatter == nil {
            formatter = DateFormatter()
            dict["SOAPDateFormatter"] = formatter
        }
        
        return formatter!
    }
    
    /// Sets the shared formatter for XML dates: the same text whatever the language and the calendar of the device.
    @discardableResult
    static func prepare(format: String) -> DateFormatter
    {
        let formatter = DateFormatter.dateFormatter
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.dateFormat = format
        return formatter
    }
    
    /// *date* when the format writes no time, else *dateTime*. Quoted text holds no field.
    var xsiType: String
    {
        let fields = self.dateFormat.replacingOccurrences(of: "'[^']*'", with: "", options: .regularExpression)
        return fields.contains(where: { "HhKkmsSAaBbj".contains($0) }) ? "dateTime" : "date"
    }
}
