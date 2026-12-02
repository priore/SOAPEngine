//
//  SOAPContinuation.swift
//  SOAPEngine
//
//  Created by Priore on 30/11/2026.
//  Copyright © 2012-2026 Priore.
//  Licensed under the Apache License 2.0. See LICENSE.md.
//

import Foundation

/// Resumes the continuation of an async call once. A cancellation may arrive while the reply is being delivered:
/// both end the call, and a second resume would stop the application.
/// `@unchecked`: the only state is read and written under the lock.
internal class SOAPContinuation: @unchecked Sendable
{
    /// Guards `continuation`.
    private let lock: NSLock = NSLock()
    /// The continuation not resumed yet.
    private var continuation: CheckedContinuation<SOAPEngine.RequestResult, Error>?

    /// Called before anything that can end the call.
    func wait(_ continuation: CheckedContinuation<SOAPEngine.RequestResult, Error>)
    {
        self.lock.lock()
        defer { self.lock.unlock() }
        self.continuation = continuation
    }

    /// Resumes the continuation, if still there.
    func resume(with result: Result<SOAPEngine.RequestResult, Error>)
    {
        self.take()?.resume(with: result)
    }

    /// Takes the continuation, so that no one else resumes it.
    private func take() -> CheckedContinuation<SOAPEngine.RequestResult, Error>?
    {
        self.lock.lock()
        defer { self.lock.unlock() }
        let ret = self.continuation
        self.continuation = nil
        return ret
    }
}
