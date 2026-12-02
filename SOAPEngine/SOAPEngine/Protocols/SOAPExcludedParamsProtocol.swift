//
//  SOAPExcludedParamsProtocol.swift
//  SOAPEngine
//
//  Created by Priore on 30/11/2026.
//  Copyright © 2012-2026 Priore.
//  Licensed under the Apache License 2.0. See LICENSE.md.
//

import Foundation

/**
    Adopted by a class or struct given to `setParam`, to leave some of its properties out of the request.

    Without it every stored property is sent, the private ones too. It is read on each object, also when it is nested
    in another one. A tuple, or an `enum` with associated values, is sent as its description, which shows every property:
    when it holds a type with this protocol, or its Objective-C form, the request is not sent.
    An Objective-C class sends its declared properties only.

    Example :

        struct Login: SOAPExcludedParamsProtocol {
            var user = "anna"
            private var sessionToken = "..."
            var excludedParams: [String] { ["sessionToken"] }
        }
 */
public protocol SOAPExcludedParamsProtocol
{
    /// Names of the stored properties that are not sent. A wrapped property is named as it is declared, without `_`.
    var excludedParams: [String] { get }
}
