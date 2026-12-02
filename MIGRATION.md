# Migrating from SOAPEngine 1.x to 2.0

SOAPEngine 2.0 is a rewrite in Swift. Most 1.x calls still compile, from Swift and from Objective-C, as deprecated API whose message says what to use instead. Read this page anyway: some behaviour changed, and a few things now differ **without a compiler message**.

## Before you start

- **Minimum versions:** iOS 15, macOS 12, tvOS 15, watchOS 9 (1.x: iOS 12, macOS 10.13, tvOS 12; no watchOS).
- **Install:** Swift package only. Remove the CocoaPods pod or the 1.x framework and add the package in Xcode, with the rule *Exact Version* `2.0.0-beta.1` (see the [wiki](https://github.com/priore/SOAPEngine/wiki/Installation)). It depends on the packages `Fuzi` (a fork) and `HTMLSpecialCharacters`: an app cannot also depend on the original `Fuzi`.
- **License:** Apache 2.0. `licenseKey` is deprecated and does nothing.
- **Removed:** 3DES (use `encryptionPassword`, AES256) and social login (get the token yourself, then use the `.token` authorization). The `Accounts` framework is no longer used. `EncryptedData` for a single parameter is unavailable, because its value was sent in clear: use `encryptionPassword`.

## Check these by hand

They compile or run without errors, but behave differently.

### Swift delegates

A **Swift** delegate written for 1.x must rename one method, otherwise it is never called and nothing tells you:

```swift
// 1.x
func soapEngine(_ soapEngine: SOAPEngine, didBeforeSending request: NSMutableURLRequest) -> NSMutableURLRequest
// 2.0
func soapEngine(_ soapEngine: SOAPEngine, didBeforeSendingURLRequest request: URLRequest) -> URLRequest?
```

- Objective-C delegates keep working as they are.
- In 2.0 closures, delegates and notifications are **all** called; in 1.x a block replaced the delegate, so check that nothing now runs twice.

### Threads

- Callbacks arrive on a secondary thread, on `requestQueue` or `parsingQueue`.
- Move to the main queue before you update the user interface.
- In a Swift 6 project that puts code on the main actor by default, mark your closures `@Sendable`, otherwise Swift reports a data race while the app runs.

### Cancel

- `cancel()` cancels every call in flight: no event of a call arrives, unless it is already being delivered on another thread, which goes on.
- Unlike 1.x, the engine can be used again.
- A `syncRequestURL` that is cancelled throws `NSURLErrorCancelled`.

### Calls of one engine

- A call keeps the settings, parameters, closures and delegate that the engine had when it started: set them before `requestURL`.
- A change made while a call runs, from a callback too, is for the calls that start later.
- `statusCode`, `response`, `mimeParts` and the value getters change when a call ends: while a reply is read, use the arguments of the callbacks (for example the parts that `didMimeParts` gives, not `mimePart(id:)`).
- A sync call no longer replaces `didComplete` and `didFailed`.

### Defaults

| | 1.x | 2.0 |
|---|---|---|
| `requestTimeout` | 20 s | 60 s |
| Sync requests | run loop | block the calling thread: do not call them on the main thread. A request that transfers nothing for longer than `requestTimeout` throws a timeout, as does a sync call made from a callback of the same engine |

`dateFormat` (default `yyyy-MM-dd`, local time zone) and the level of the response dictionary (the elements of the result) are those of 1.x.

## From blocks to async/await (optional)

The 1.x methods with blocks and the delegate keep compiling. To use `await` instead:

| 1.x | 2.0 with `await` |
|-----|------------------|
| `requestURL:soapAction:completeWithDictionary:failWithError:` | `let result = try await soap.asyncRequestURL(url, soapAction: action)`, then `result.dictionary`; the failure is a `catch` |
| `…receivedDataSize:sendedDataSize:` | `for try await event in soap.streamRequestURL(url, soapAction: action)` |
| `…value:forKey:…` | `soap.setParam(value, forKey: key)` before the request |

- A `catch` that reads the domain and code of an `NSError` must read them from `SOAPEngine.RequestError.underlying`: `syncRequestURL` throws that `NSError` as it is.
- These methods are for Swift only.

## What the request contains

- **Escaping:** `&`, `<` and `>` are always escaped, CDATA blocks are kept. Attribute values are always escaped too: a value that you already escape is now escaped twice.
- **Refused requests:** the call fails, and nothing is sent, for:
  - a tag or attribute name that is not a valid XML name
  - a colon in `soapNamespace`
  - a character that XML forbids
  - text that the encoding cannot write
  - a `MIME` attachment unless `enableMTOM` is on with a SOAP version (REST always refuses it)
  - a `MIME` value in the SOAP `header`
  - an image that cannot be converted to PNG
- **Arrays:**
  - without a sub-key, binary data is `<base64Binary>` (1.x: `<string>`) and a boolean is `<boolean>true</boolean>` (1.x: `<double>1</double>`)
  - if your service needs the 1.x XML, set the deprecated `legacyArrayItemNames = true` **before** the parameters
  - arrays, sets and dictionaries inside an array take the `defaultTagName` element, as in 1.x
- **`clearValues()`:**
  - it clears the parameters and attachments of the request
  - `mimeParts` holds those of the last reply until the next one is read
- **Images:** a `UIImage` or `NSImage` is sent as a PNG file, as Base64 text.
  - 1.x sent the raw pixels: a service that was written to read those must now read a PNG
  - for photos, `jpegData` gives a smaller `Data`
- **Types:** with `xsdDataTypes`:
  - a `Double` inside an array is declared `double` (1.x: `float`; the element is still `<float>`)
  - a `Date` is declared `date` when `dateFormat` writes no time (1.x: always `dateTime`)
- **Dates:** written and read with the `en_US_POSIX` locale and the Gregorian calendar.
  - 1.x followed the language and calendar of the device
  - the time zone is still that of the device
- **Order:** dictionary keys, attributes and set items are sent in a stable, sorted order.
- **`soapActionRequest`** stays `nil` unless you set it, and each request sends its own action. 1.x kept the action of the first request.
- **Settings are yours:** a request no longer changes `actionQuotes`, `actionNamespaceSlash`, `restMethod` or `retrievesAttributes`.
- **Namespace slash:** when the reply is an envelope with nothing inside it, whose namespace does not match the request, 2.0 sends the request once more with the other form of `actionNamespaceSlash` (1.x reported an error).
  - a signed or REST request is never sent again
  - set the property to the form your service needs, above all for operations that must not run twice

## Authentication and security

- **Challenges:** user name and password are given only to the host, port and scheme of the request, or to the same host after a redirect from `http` to `https`.
  - a Basic challenge is answered only over `https`
  - this limits the answers to challenges only: the `.basic` authorization still writes its header on every request, `http` addresses included
  - credentials in `URLCredentialStorage` are not used
- **WS-Security user name:** each request has a new nonce and creation time.
  - the `nonce` and `created` properties do not show the values that are sent
  - a value that you set is sent with every request, until you assign a new `AuthorizationType`, and a server may refuse the repetition
- **Digest:**
  - the headers have quoted values; `.digest_RCF2617` follows RFC 2617, `.digest` keeps the older form without quality of protection
  - the method is that of the request unless `method` is set
  - a before-sending hook that changes the request does not rewrite the header
- **Certificates:** use `certificates`.
  - the 1.x `clientCertificate…` properties still work
  - with a pinned certificate the server must show exactly that one, also with `selfSigned = true`, which in 1.x came before the pin
  - if your pin is out of date, the connection is now refused
  - a client certificate never makes a server trusted
- **AES256:** set `encryptionPassword` **before** the parameters.
  - the default format is that of 1.x (ECB); `encryptionMode = .cbc` is stronger but a 1.x peer cannot read it
  - `encryptionType` set to none keeps the password, to turn the encryption on again
  - with a value added before the password, or with `encryptionType` set to AES256 and no password, the request is not sent
- **Logs:** the library prints no requests or replies. To look at them use the before-sending and before-parsing hooks.

## XML signature and encryption

New in 2.0.

- The fault of an HTTP error that cannot be verified is not the message of the error: it is in its `userInfo` under `SOAPEngine.unverifiedFaultStringKey`.
- A request signed with a `.sign` certificate also needs the certificate of the server (`.verification` or `.encryption`), or it is not sent.
- Its reply is accepted only when its signature is valid, and the reply to an encrypted request must be encrypted.
- For such a reply the 1.x delegate receives, as data, the verified `Body` in a new envelope, in UTF-8 whatever the `encoding` is.

See `README.md`.

## Replies and errors

- A SOAP fault is reported with its fault string, also with HTTP status 500.
- A 2xx reply that is not a SOAP message (not XML for REST) is an error. An empty 2xx reply is a success with no result.
- After a failed call, the result of an earlier call is no longer readable.
- `didBeforeParsingResponseData`: a closure that returns `nil` stops the parsing. A delegate that returns `nil` keeps the data; empty data stops the parsing.
- New limits, both for replies and WSDL:
  - an element with more than `maximumAttributes` attributes (default 1000; 0 removes the check, for the reply to a signed request only the limit on the attributes) refuses the reply, as do an internal DTD subset and encodings such as UTF-7 or EBCDIC
  - the check also looks inside comments and CDATA
  - with it the XML declaration must have its standard form, any document type must be a plain one, and an encrypted reply must be UTF-8
  - `maximumReplySize` (default 0, no limit) stops a longer reply
- The closure and the `SOAPEngineProtocol` method for the **sent** size give the bytes sent so far and the bytes to send.
  - 1.x gave the size of the latest piece as first value: an upload progress bar that added the pieces must now use the value as it is
  - **No compiler message tells you.**
  - the deprecated 1.x methods and the notification are unchanged
- The closures for the received size get the total received so far.
  - the `didReceiveDataSize` notification carries, as in 1.x, the size and data of the new part
  - when the total is not known the closures get -1, the notification 0

## Objective-C

- `@import SOAPEngine;`. The 1.x method names and the `SOAP_AUTH_…`, `VERSION_…`, `SOAP_CERTIFICATE_…` and `SOAP_ENCRYPT_…` values are still there.
- The global constants of the notification names and keys (`SOAPEngineDidFinishLoadingNotification`, …) are not provided: use `SOAPEngine.Nofitication` (the spelling is that of the API).

## Not verified yet

- NTLM, WS-Security user name and MTOM, which is new, are tried against WCF services only.
- For tvOS and watchOS only the builds are checked.
