# Changelog

## 2.0.0-beta.1, December 2, 2026

SOAPEngine 2.0 is a rewrite in Swift, usable from Swift and Objective-C. Most 1.x calls still compile, as deprecated API whose message says what to use instead. **Coming from 1.x? Read [MIGRATION.md](MIGRATION.md) before you upgrade:** some behaviour changed.

### New
- watchOS support, besides iOS, macOS and tvOS.
- `async`/`await`:
  - `asyncRequestURL` returns the reply
  - `streamRequestURL` gives the progress and then the reply
  - a cancelled `Task` cancels its own request
  - your tests can create the result (`RequestResult`) and the failure (`RequestError`)
  - closures of progress, delegate and notifications keep working
- typed results: `didComplete` and `syncRequestURL` also give your `Decodable` types, `Data` or a JSON `String`.
- Swift structs and enums as parameters, also nested in arrays and dictionaries.
- `SOAPExcludedParamsProtocol` (`SOAPExcludedParamsObjCProtocol` for Objective-C classes): a type given to `setParam` lists the properties that are not sent.
  - without it every stored property is sent, the private ones too
  - a tuple, or an enum with associated values, that holds such a type is not sent
- MTOM/XOP attachments (`enableMTOM`, `mimeParts`, `mimePart(id:)`, `didMimeParts`):
  - a request with a `MIME` attachment is not sent unless `enableMTOM` is on with a SOAP version
  - a request with a `MIME` value in the SOAP `header`, or with a line break or another control character in the headers of a part, is never sent
- a request whose SOAP action or `soapActionRequest` holds a line break, another control character, a double quote or a backslash is not sent.
- with MTOM and SOAP 1.2 the content type and the headers of the root part carry the action that is sent (`soapActionRequest` included).
- REST mode with XML replies (`version = .rest`, `restMethod`).
- WS-Security XML signature and encryption of messages, with certificate types `.sign`, `.encryption`, `.verification` and `.signAndEncryption`.
  - the reply to a signed request is read only after it is verified
- `requiresSignatureConfirmation`: only the reply that confirms the signature of its own request is accepted (WS-Security 1.1).
- `.digest_RCF2617`: Digest authentication as in RFC 2617.
- one engine may run several requests at the same time:
  - `cancel` cancels all of them
  - an event already being delivered on another thread may still arrive
- `maximumReplySize` stops a reply that is too long (off by default).
- optional CBC mode for the AES256 encryption of values (`encryptionMode`).
- `cachePolicy`, `encoding`, and your own queues (`requestQueue`, `parsingQueue`).

### Changed since 1.x
- minimum versions:
  - iOS 15, macOS 12, tvOS 15, watchOS 9
  - Xcode 26 or later (Swift 6.2) is needed
- distributed as a Swift package only:
  - no CocoaPods pod and no prebuilt framework
  - it depends on a fork of `Fuzi` and on `HTMLSpecialCharacters`
  - your app cannot also depend on the original `Fuzi`
- the default `requestTimeout` is 60 seconds (it was 20).
- sync requests block the calling thread instead of running its run loop: **do not call them on the main thread**.
  - a request that transfers nothing for longer than `requestTimeout` throws a timeout error
  - a sync request made from a callback works, and when that callback runs on `requestQueue` or `parsingQueue` it uses neither
  - a cancelled one throws `NSURLErrorCancelled`
  - they do not replace your `didComplete` and `didFailed`
- callbacks arrive on a background thread, on `requestQueue` or `parsingQueue`:
  - move to the main queue before you update the user interface
- a new limit is on by default: a reply or WSDL is refused when:
  - an element has more than `maximumAttributes` attributes (1000)
  - it has an internal DTD subset
  - its encoding is UTF-7, EBCDIC or another one not compatible with ASCII or UTF-16
- the same check:
  - also looks inside comments and CDATA
  - requires a standard XML declaration, a plain document type and, for an encrypted reply, UTF-8
  - 0 removes these checks; for the reply to a signed request it removes only the limit on the attributes
- closures, delegate and notifications are all called: a closure no longer replaces the delegate.
- each request keeps the settings, parameters and closures that the engine had when it started:
  - set them before `requestURL`
  - `statusCode`, `response`, `mimeParts` and the value getters change when a request ends: inside the callbacks that run while a reply is read, use their arguments
- a Swift delegate must rename `soapEngine(_:didBeforeSending:)` to `soapEngine(_:didBeforeSendingURLRequest:)`, or it is not called.
- attribute values are always escaped.
- a request with an invalid XML name or character, a colon in `soapNamespace` or text that the encoding cannot write is not sent, and you get an error.
- without a sub-key, binary data and booleans inside arrays are sent as `base64Binary` and `boolean`.
  - `legacyArrayItemNames` gives the 1.x names: set it before the parameters
- user name and password answer an authentication challenge:
  - only for the host, port and scheme you called (or the same host after a redirect from `http` to `https`)
  - a Basic challenge only over `https`
  - credentials saved in `URLCredentialStorage` are not used
- when you set a `.pinning` certificate:
  - the server must show exactly that one also with `selfSigned` on: in 1.x `selfSigned` came before the pin
  - if your pinned certificate is out of date, the connection is now refused
- every WS-Security request has a new nonce and creation time, which the `nonce` and `created` properties do not show.
  - a value that you set is sent with every request
  - a server may refuse the repetition
- Digest headers have quoted values (`.digest` keeps the older form without quality of protection).
  - they use the method of the request unless you set `method`
  - they are written again for the request that the before-sending hooks leave (not a header that a hook changed)
  - `count` counts the requests of one `nonce`: it restarts with another one, and a request with a generated nonce sends 1
- AES256: set `encryptionPassword` before the parameters.
  - the request is not sent:
    - with a value added before the password
    - with the password or `encryptionMode` changed after a value
    - with a value that cannot be encrypted
    - with the 1.x `encryptionType` set to AES256 and no password
  - the default format is that of 1.x (ECB); a 1.x peer cannot read CBC
- a request no longer changes your settings (`actionQuotes`, `actionNamespaceSlash`, `restMethod`, `retrievesAttributes`).
- each request sends its own SOAPAction: `soapActionRequest` stays `nil` unless you set it.
- the library prints no requests or replies: use the before-sending and before-parsing hooks to see them.
- dictionary keys, attributes and set items are sent in sorted order.
- in REST mode a request with `.basicAuth`, `.wssSecurity`, `.wssSecurityText`, `.paypal`, or `.custom` with a `header`, is not sent: REST has no SOAP header for those credentials.
- the content type of a `MIME` part is guessed from the signature at the start of its data.
- a SOAP fault is reported with its fault string, also with HTTP status 500.
  - its code and the SOAP 1.2 subcodes are in the `userInfo` of the error (`SOAPEngine.faultCodeKey`, `SOAPEngine.faultSubcodesKey`)
  - the message, the code and each subcode are cut to at most 1000 Unicode scalars
- `mimePart(id:)` needs the whole Content-ID, with or without `<>`.
- in an MTOM reply only an element named `Include` stands for a part, every one of them when several are side by side.
- with `retrievesAttributes`, repeated values all have the `value` / `attributes` shape.
- the 1.x single-value getters (`stringValue()` and the others):
  - they read the first value in the order of the reply, those of the SOAP header last
  - with a JSON or XML held in a text, they read the first in alphabetical order
- `clearValues()` clears the parameters and attachments of the request; `mimeParts` keeps those of the last reply.
- a successful reply that is not SOAP (not XML for REST) is an error; an empty one is a success with no result.
- after a failed request the earlier result is no longer readable.
- `didBeforeParsingResponseData`:
  - a closure that returns `nil` stops the parsing
  - a delegate that returns `nil` keeps the data
- upload size: the `didSendDataSize` closure and `SOAPEngineProtocol` method get the bytes sent so far and the bytes to send (1.x: the latest piece and the bytes to send).
  - the deprecated 1.x methods and the notification give the same values as before
- with `xsdDataTypes`:
  - a `Double` inside an array is declared `double` (1.x: `float`; element names do not change)
  - a `Date` is declared `date` when `dateFormat` writes no time
- dates are written and read with the `en_US_POSIX` locale and the Gregorian calendar, whatever the settings of the device; the time zone is still that of the device.
- download size: the closures get the total received so far, and -1 when the total is unknown.
  - the `didReceiveDataSize` notification carries, as before, the size and data of the new part, and 0 when the total is unknown
- when the reply is an envelope with nothing inside it and its namespace does not match the request, the request may be sent once more with the other form of `actionNamespaceSlash` (1.x reported an error).
  - signed and REST requests never are
  - **Set `actionNamespaceSlash` to what your service needs, above all for operations that must not run twice.**
- `licenseKey` is deprecated and does nothing: the library is under the Apache 2.0 license.
- Objective-C: `@import SOAPEngine;`. The 1.x method names and the `SOAP_AUTH_…` values are kept, many of them as deprecated: see [MIGRATION.md](MIGRATION.md).

### Removed
- 3DES encryption: use `encryptionPassword` (AES256).
- social login: get the token yourself and use the `.token` authorization.
- `EncryptedData` for a single parameter is unavailable at compile time, because its value was sent in clear: use `encryptionPassword`.
- the `Accounts` framework is no longer used.
- the global constants of the notification names and keys (`SOAPEngineDidFinishLoadingNotification`, …): use `SOAPEngine.Nofitication`.

### Fixed since 1.x
- after `cancel` the engine can be used again.
- an engine used for several operations no longer sends the `SOAPAction` header of its first request.
- fixed a possible crash when no data reaches the engine, for example when you parse the reply yourself.
- `Content-Length` is the size of the body in bytes.
- images are sent as PNG files: 1.x sent their raw pixels, which a service cannot open as an image.
  - an image that cannot be converted stops the request with an error

### Security
- a redirect that would send the body of a request again (307 and 308, and for REST methods other than POST also 301 and 302):
  - it is followed only to the same host, port and scheme, or from `http` to `https` on the same host
  - to another server it is an error, with the HTTP status of the redirect as its code, because the body may hold passwords and your data
- a redirect that drops the body is still followed to another server:
  - only with the `Accept`, `Accept-Encoding`, `Accept-Language`, `User-Agent` and `MIME-Version` headers
  - not with yours, cookies or `SOAPAction`
- a client certificate is sent with the other certificates of its `.p12`.
  - from macOS 15 (iOS 18, tvOS 18, watchOS 11) reading it asks the system to keep the keychain untouched
  - before that on macOS it may add its private key and certificates to the keychain of the user
- adding a client certificate does not change how the server is checked: it must be trusted, unless `selfSigned` is on without a pinned certificate.
- the `.basic` authorization writes its header on every request, `http` addresses included: the rules on authentication challenges do not limit it. Use `https`.
- signed requests (new in 2.0):
  - they need the certificate of the server (`.verification` or `.encryption`) or are not sent
  - the reply to an encrypted request must be encrypted
  - the fault of an HTTP error that cannot be verified is not the message of the error: it is in `userInfo` under `SOAPEngine.unverifiedFaultStringKey`, cut to at most 1000 Unicode scalars
  - a 1.x delegate receives, as data, the verified `Body` in a new envelope, in UTF-8

### Known limitations
- XML signature and encryption are tested with WCF services and SOAP 1.1 only.
- NTLM, WS-Security user name and MTOM are tried with WCF services only.
- on tvOS and watchOS only the build is verified.
- without `requiresSignatureConfirmation`, an earlier signed reply is accepted while its timestamp is valid.

## 1.45, Sept 26, 2025
- remove bitcode flag
- complete open source code (Apache 2.0 license)

## 1.44, Apr 2, 2020
- increase performance (very faster).
- adoption to use NSURLSession class.
- delegates and notifications moved in the current thread.
- added SOAPEngineXMLDatayKey in Notifications.
- removed SOAPEngineXMLResponseKey key from Notifications.
- removed all obsolete methods and properties.
- fix data load from the WSDL.
- added integrated comments.
- compiled with iOS 13 SDK.

## 1.43, Apr 13, 2019
- little performance increase.
- fix license check when bundle-id is enclosed in quotation marks.

## 1.42, May 23, 2018
- fixes the custom objects serialization

## 1.41, Apr 5, 2018
- implementation for Digest Authentication type on header of requests

## 1.40.5, Aug 29, 2017
- fixes when tags contains both unicode and special accented characters.

## 1.40.4, Aug 2, 2017
- fixes when tags contains html or unicode characters.
- fixes for wrong version number.

## 1.40.3, Jul 28, 2017 (ex 1.4.3)
- fixes crash's when data contains unicode special characters like ZERO WIDTH (eg. //u200C //u200B).

## 1.40.2, Mar 1, 2017 (ex 1.4.2)
- fixes for authorization the p12 certificate types.

## 1.40.1, Feb 27, 2017 (ex 1.4.1)
- added SOAPEngineXMLDatayKey constant that is used in userInfo notifications.
- fixes for the constants declaration.

## 1.40, Feb 23, 2017 (ex 1.4)
- added a new property named "soapActionRequest" to set a different SOAPAction value in the header of the request for the support of the last versions of WCF services.

## 1.31, Nov 15, 2016
- added a new delegate to retrieve original NSData before of the parsing.
- deprecated didBeforeParsingResponseString leading by didBeforeParsingResponseData.

## 1.30.1, Oct 18, 2016
- fixes for running on multi threading tasks.

## 1.30, Oct 14, 2016
- implementation for Certificate Pinning Authentication (.cer or .der)

## 1.29, Sep 19, 2016
- fix properties declarations for Swift 3.
- various optimizations.

## 1.28, Aug 11, 2016
- header property now support NSString and NSDictionary types.
- optimizations for NSDate objects.
- fixes bitcode for AppleTv.

## 1.27, Apr 7, 2016
- added a new property named soapNamespace to able to setting the default name of namespace for the tag Envelope.
- fixes for bitcode generation problems with Xcode 7.3.

## 1.26.3, Mar 30, 2016
- fixes on CDATA elements.

## 1.26.2, Mar 11, 2016
- extended identification numeric basic types in arrays (int8/16/32/64, long32/64)
- optimized memory management.
- improved device detection.

## 1.26, Feb 17, 2016
- uses NSProgress to track the sending and received data progress.
- runs notifications, blocks and delegates in the main thread.
- supports Enterprise license with bundle-id extended style.
- fixes in delegate and block for the wrong totals of data sent.
- fixes crash when not found a value for soapAction attribute on WSDL declaration.
- fixes when forKey in requestURL is nil.
- various optimizations.

## 1.25.2, Feb 1, 2016
- fixes message "containsString unrecognized selector" on the previous versions of iOS 8.0. fixes.

## 1.25.1, Jan 28, 2016
- recompile iOS binary for bitcode support.

## 1.25, Dec 31, 2015
- added a supported version for Apple TV.
- fixes license message on simulator.

## 1.24, Oct 1, 2015
- added new method that return a formatted dictionary for a sub-child with attributes.
- added new property to define attributes for the soap action tag.
- replaced the statement "retain" of the properties in the statement "strong".
- fixes during retrieval of the class name when you pass a user-object.

## 1.23.0, Sep 29, 2015
- supports attributes for child tag.
- fixes for soap message with inside another XML base format.
- optimization performance.

## 1.22.1, Sep 25, 2015
- added method that return a single boolean value (like integerValue etc.)
- fixes for the default tag names for an array parameter.
- fixes for duplicate symbols when a project already use XPathQuery.
- fixes when a WSDL definition not contain location attribute or soapAction attribute.

## 1.22.0, Sep 23, 2015
- added support for text password on WS-Security.
- fixes for soap message with inside another XML message.
- increased the minimum SDK version to iOS 7.1 and Xcode version to 5.1.1.

## 1.21.2, Aug 29, 2015
- fixed wrong compilation of framework.

## 1.21.1, Aug 11, 2015
- fixes for xml injection.
- fixes for “Incorrect NSStringEncoding value detected” message.
- auto detect WSDL call when using requestURL instead of requestWSDL.

## 1.21.0, Jun 2, 2015
- parsing soapAction when contains ‘#’.
- fixes when the xml contains internally JSON.
- extended method setValue with tag attribute definitions.
- support for enterprise licenses, one license for multiple apps.

## 1.20.2, May 22, 2015
- fixes for basic, digest and NTLM authentication.

## 1.20.1, May 18, 2015
- fixes encoding type for response data.

## 1.20.0, May 14, 2015
- extended method setValue to allow to define a custom tag for the elements of an array.

## 1.19.0, May 13, 2015
- added security token in the Authorization header field.
- added recovery token authorization with the current social login settings.
- fixes double slash on namespace of the method.
- requires the Account.framework.

## 1.18.2, May 10, 2015
- fixes podspec

## 1.18.1, Apr 27, 2015
- fixes for retrieve attributes of tags.

## 1.18.0, Apr 26, 2015
- added a new property named xsdDataTypes to able add the attribute xsi:type="xsd:..." in the requests.
- fixes for base64 data.

## 1.17.0, Apr 22, 2015
- added a new property named retrievesAttributes to able retrieve the attributes of tags.
- fixes for retrieve binary data types.
- fixes for base64 data.
 
## 1.16.0, Mar 15, 2015
- added a new property to change the default tag name when using setValue without key value.
- fixes for NSNull value parameters.

## 1.15.0, Feb 26, 2015
- added new delegate, and notification for progress of the request.
- added a new property to enable retrieval http response object.
- added the response object on didReceiveResponseCode notification.
- added synchronous request methods.
- added deprecated attribute for few methods.
- fixes for encoding special chars in the parameters.
- removed the 32-bit-only version of the framework from the SDK distribution.
	(note: the 64-bit framework version is compatible up to, and including, iOS 5.1.1,
	if your project used the 32-bit version of the framework, SOAPEngine.framework, 
	update the project to use the 64-bit version, SOAPEngine64.framework).

## 1.14.0, Feb 20, 2015
- added new delegate, and notification for progress of the response.

## 1.13.1, Feb 5, 2015
- fixes when the response of the method no contains data and ends with />

## 1.13.0, Feb 2, 2015
- added new method to quickly set the login methods.
- added a Swift sample.

## 1.12.0, Jan 22, 2015
- added new properties that returns the current request URL, the current SOAP Action and method name.

## 1.11.3, Jan 20, 2015
- fixes header content-type for SOAP v.1.2.

## 1.11.2, Jan 17, 2015
- fixes of the digest encoding for ws-security.

## 1.11.1, Jan 14, 2015
- added feature when the xml contains internally a JSON analyze this last.
- fixes for license key when contains invalid characters.
- fixes WS-Security UTC datetime.

## 1.11.0, Dec 22, 2014
- added new methods to able to call service with WSDL.
- added a new authorization type for the PAYPAL SOAP API.
- added two new properties to manage authorization to PAYPAL SOAP API.
- added a new property for set the password for client certificate.
- added a new property for set the timeout for all requests.
- added accepted types (text/xml) in the header of the request.
- fixes for authentication method with client certificate.
- minor fixes for recovery of faultcodes data.
- minor fixes for retrieve namespace of the soapAction.

## 1.10.0, Dec 3, 2014
- added a properties to enable retrieval of the contents of the SOAP header in the server response.

## 1.9.1, Nov 10, 2014
- fixes xml parsing error.

## 1.9.0, Nov 4, 2014
- added encryption/decryption content data with 3DES+BASE64.
- parse the response xml that contains one other embedded xml.
- fixes memory leaks.
 
## 1.8.1, Aug 27, 2014
- added a supported version for Mac OS X.

## 1.8.0, Aug 12, 2014
- added dictionary response on delegate, notification and completion block.
- added delegate and notification before parsing response data.
- added encryption/decryption content data with AES256+BASE64.
- added a C# class for encryption/decryption compatible with SOAPEngine.
- fixes BASE64 conversion for NSData and UIImage/UIImageView objects.
- automatic setting of the property named actionNamespaceSlash in the case of a failure of the first request.
- automatic setting of the property named actionQuotes in the case where the soapAction path contains unsupported characters.
- default to YES for the property named escapingHTML.
- requires a license code, as required by the new EULA.

## 1.7.0, Jul 11, 2014
- added a example of VS.NET WebService in C#.
- added the support for sending of UIImage and UIImageView objects.
- added the conversion of special characters in a compatible html format.

## 1.6.0, Apr 12, 2014
- support for WFC services (svc) with basicHttpBinding.

## 1.5.1, Feb 13, 2014
- fixes for premature release of connections in nested blocks.

## 1.5.0, Jan 29, 2014
- added a new method named "cancel" to able cancel all delegates, blocks or notifications.
- fixes for fault codes in client SOAP response.
- added version compiled for arm64 (64-bit, only in purchased version).

## 1.4.0, Jan 9, 2014
- support for NSSet types.
- support for other more primitive types (short, long).
- fixes releases object in ARC projects.

## 1.3.4, Dec 22, 2013
- fixes for HTML special characters.
- fixes for Unicode characters.
- fixes for blocks inside blocks.

## 1.3.3, Dec 18, 2013
- fixes dictionary error in a double sequential call.

## 1.3.2, Dec 10, 2013
- Extended with two new properties to replace the prefix of the user objects.
- Decode Unicode characters in readable strings (\Uxxxx).
- fixes for results in array values.

## 1.3.1, Dec 4, 2013
- Thread Safety
- Support nil/null values replaced with xsi:nil="true"

## 1.3.0, Dec 2, 2013
- Added local notifications.
- fixes last path slash for namespace actions.

## 1.2.2, Nov 8, 2013
- Implementing block programming
- fixes log message for IList (C#) elements

## 1.2.1, Aug 29, 2013
- Added the verification methods for certificate authorization.
- Update WS-Security with encrypted password (digest).
- fixes for parameters with nil values.
- fixes for inherited classes.
- fixes when hostname could not be found.

## 1.2.0, Aug 20, 2013
- Added the verification methods for trusted certificate authorization.

## 1.1.1, Aug 17, 2013
- Property named envelope, allow the define extra attributes for Envelope tag.

## 1.1.0, Jun 25, 2013
- Ability to define a basic or WSS authentication.
- Property named actionQuotes, allow the quotes in the soapAction header.

## 1.0.0, Nov 18, 2012
- First release.


