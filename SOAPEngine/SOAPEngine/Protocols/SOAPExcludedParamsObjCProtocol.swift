//
//  SOAPExcludedParamsObjCProtocol.swift
//  SOAPEngine
//
//  Created by Priore on 30/11/2026.
//  Copyright © 2012-2026 Priore.
//  Licensed under the Apache License 2.0. See LICENSE.md.
//

import Foundation

/**
    The Objective-C form of `SOAPExcludedParamsProtocol`, for Objective-C classes.

    Example :

        @interface Login : NSObject <SOAPExcludedParamsObjCProtocol>
        @property (copy) NSString *user;
        @property (copy) NSString *sessionToken;
        @end

        @implementation Login
        - (NSArray<NSString *> *)excludedParams { return @[@"sessionToken"]; }
        @end
 */
@objc public protocol SOAPExcludedParamsObjCProtocol
{
    /// Names of the properties that are not sent.
    @objc var excludedParams: [String] { get }
}
