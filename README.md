<p align="center">
  <img src="soapengine.png" alt="SOAPEngine" width="50%">
</p><br/>

[![Release](https://img.shields.io/badge/release-2.0.0--beta.1-blue.svg)](https://github.com/priore/SOAPEngine/releases)
[![Swift Package Manager](https://img.shields.io/badge/Swift%20Package%20Manager-compatible-brightgreen.svg)](#install)
[![Swift](https://img.shields.io/badge/Swift-6.2-orange.svg)](#install)
[![Language](https://img.shields.io/badge/languages-Swift%20%7C%20ObjC-red.svg)]()
[![Platform](https://img.shields.io/badge/platforms-iOS%2015%20%7C%20macOS%2012%20%7C%20tvOS%2015%20%7C%20watchOS%209-red.svg)](#requirements)
[![License](https://img.shields.io/github/license/priore/SOAPEngine.svg)](LICENSE.md)
[![Stars](https://img.shields.io/github/stars/priore/SOAPEngine.svg)](https://github.com/priore/SOAPEngine)
[![Forks](https://img.shields.io/github/forks/priore/SOAPEngine.svg)](https://github.com/priore/SOAPEngine/forks)
[![Last commit](https://img.shields.io/github/last-commit/priore/SOAPEngine.svg)](https://github.com/priore/SOAPEngine/commits/beta/2.0)
[![Issues](https://img.shields.io/github/issues/priore/SOAPEngine.svg)](https://github.com/priore/SOAPEngine/issues)

SOAPEngine is a generic [SOAP](http://www.wikipedia.org/wiki/SOAP) client library, written in Swift and usable from Swift and Objective-C, to call web services from iOS, macOS, tvOS and watchOS apps.

> **SOAPEngine 2.0 is a beta** (`2.0.0-beta.1`). XML signature and encryption have been checked with WCF services and SOAP 1.1 only. For tvOS and watchOS only the builds are checked. The previous version, 1.x, is on the [`1.x` branch](https://github.com/priore/SOAPEngine/tree/1.x).

**Documentation:** [wiki](https://github.com/priore/SOAPEngine/wiki) · [migrating from 1.x](MIGRATION.md) · [changelog](CHANGELOG.md)

## Features

* SOAP 1.1 and 1.2, [WCF](http://www.wikipedia.org/wiki/Windows_Communication_Foundation) `basicHttpBinding`, ASMX services, WSDL, REST (XML) mode, MTOM/XOP.
* Arrays, dictionaries, sets, user-defined objects, Swift structs and enums, also nested.
* Results as dictionary, `Data`, JSON `String` or `Decodable` types.
* Basic, Digest, NTLM, WS-Security user name, Bearer token, PayPal and custom header authentication; client certificates and certificate pinning.
* WS-Security XML signature and encryption (RSA-OAEP, AES-256-CBC, RSA-SHA256), verified against WCF.
* AES256 of parameter and reply values.
* Delegate, closures and notifications; `async`/`await`, asynchronous and synchronous requests.

## Requirements

iOS 15, macOS 12, tvOS 15, watchOS 9 or later. The library links `libxml2` and `Security`. For tvOS and watchOS only the builds are verified.

## Install

SOAPEngine is distributed as a Swift package. In Xcode:

1. Choose *File > Add Package Dependencies*.
2. Enter `https://github.com/priore/SOAPEngine`.
3. Choose the dependency rule *Exact Version*.
4. Enter `2.0.0-beta.1`.

In a `Package.swift`:

```swift
.package(url: "https://github.com/priore/SOAPEngine.git", exact: "2.0.0-beta.1")
```

* It needs Xcode 26 or later (Swift 6.2).
* It is built and tested with Xcode 27.2; older versions have not been tried.

**CocoaPods:** 2.0 is installed with Swift Package Manager only. Nothing changes for the 1.x versions already on CocoaPods.

It depends on two packages under the MIT license, resolved automatically:

* [Fuzi](https://github.com/cezheng/Fuzi) by Ce Zheng, from the fork [priore/Fuzi](https://github.com/priore/Fuzi): 3.1.3 plus faster reading of element attributes. The fork keeps the name `Fuzi`: an app cannot also depend on the original, directly or through another package.
* [HTMLSpecialCharacters](https://github.com/sonsongithub/HTMLSpecialCharacters) by sonson.

## How to use

```swift
import SOAPEngine

let soap = SOAPEngine()

soap.setParam("Genesis", forKey: "BookName")
soap.setParam(1, forKey: "chapter")

soap.didComplete { @Sendable (result: SOAPEngine.Dictionary?, statusCode) in
    print(result as Any)
}

soap.didFailed { @Sendable statusCode, error in
    print(error as Any)
}

soap.requestURL("https://www.example.com/service.asmx",
                soapAction: "http://www.example.com/GetVerses")
```

* Callbacks arrive on a secondary thread (`requestQueue` / `parsingQueue`): move to the main queue before updating the user interface.
* Keep `@Sendable` on the closures: in a Swift 6 project that puts code on the main actor by default, without it Swift reports a data race while the app runs.

`didComplete` also decodes into your own `Decodable` types. `syncRequestURL(_:soapAction:)` is the blocking form: do not call it on the main thread.

The reply dictionary holds the elements of the result. Set `soap.xPath = "/*/*"` to get the whole message (`Header` and `Body`).

A delegate adopts `SOAPEngineProtocol`; notifications are listed in `SOAPEngine.Nofitication`. When a reply does not match its request, the request is sent once more with the other form of `actionNamespaceSlash`.

One engine may run several calls at the same time:

* A call keeps the settings, parameters, closures and delegate that the engine had when it started: a later change is for the calls that start later (set closures before `requestURL`).
* Certificates and authorization are copied too.
* Other objects that you give, such as those inside `header`, are not copied:
  * do not change them while a call runs
  * do not change the engine on one thread while another starts a call
* `statusCode`, `response`, `mimeParts` and the value getters, such as `stringValue()`, show the latest call that ended.
* `soapAction`, `methodName` and `currentRequestURL` show the latest request prepared.
* With calls that overlap, use what the callbacks give you.
* `cancel()` cancels every call in flight, from any thread; events already being delivered on another thread go on.

### async/await

```swift
soap.setParam("Genesis", forKey: "BookName")

let result = try await soap.asyncRequestURL("https://www.example.com/service.asmx",
                                            soapAction: "http://www.example.com/GetVerses")
print(result.dictionary as Any)      // or: let verses: Verses = try result.decode()
```

* `streamRequestURL` gives the progress too, with `for try await`.
* A cancelled `Task` cancels its own request.
* Delegate, notifications and progress closures keep working; `didComplete` and `didFailed` are not called for these requests.
* See the [wiki](https://github.com/priore/SOAPEngine/wiki/Using-SOAPEngine-with-SwiftUI-and-Async-Await).

### Authentication

```swift
soap.authorization.type = .basicAuth   // .basic, .digest, .wssSecurity, .token, .custom, ...
soap.authorization.username = "my-username"
soap.authorization.password = "my-password"
```

A server can make an application spend memory and time:

* `maximumReplySize` stops a reply, once decompressed, as soon as it is longer (default 0, no limit: set it above your largest attachment).
* `maximumAttributes` (default 1000) refuses, before parsing it, XML with an element that has more attributes: the parser of the system takes a time that grows with their square.
* With it also refused are:
  * a document type other than a plain one (an internal DTD subset, even written inside a comment or CDATA)
  * encodings not compatible with ASCII or UTF-16
  * decrypted parts that are not UTF-8
* 0 removes these checks (for the reply to a signed request, only the limit on the attributes).

When the server asks for authentication (Basic, Digest, NTLM):

* User name and password are given only to the host, port and scheme of the request, or to the same host after a redirect from `http` to `https`.
* Such a question for Basic is answered only over `https`; with `selfSigned = true` the certificate is not checked, so any server can receive the password.
* Digest and NTLM are answered over `http` too, where an attacker on the network can capture the answer and attack it offline or relay it: use `https`.
* The `.basic` type is different: it writes its header on every request, whatever the address.
* Credentials saved in `URLCredentialStorage` are not used.

What has been verified:

* Basic and Digest are verified against Apache.
* NTLM, WS-Security user name and MTOM/XOP are verified against WCF services.
* Of the WS-Security user name, WCF takes only the password in clear (`.wssSecurityText`); the digest form (`.wssSecurity`) is checked against an implementation of the OASIS profile.

`enableMTOM` does not change the namespace of the operation: for a WCF service whose actions end with the contract and the operation, set `version = .version_wcf_1_1` (SOAP 1.1), as without MTOM.

`.digest` and `.digest_RCF2617` also write the header before the server asks:

* Set `realm` and `nonce` (and, for `.digest_RCF2617`, `opaque`) with the values of the server, otherwise the server refuses the first request and its question is then answered.
* The header uses the method of the request unless you set `method`; a `didBeforeSendingURLRequest` hook that changes method, address or body does not rewrite it.
* `.digest_RCF2617` counts its requests in `count`.
* `md5-sess` and `auth-int` have not been tried on a server.

`nonce`, `created` and `method` that you do not set:

* They are chosen for each request, and the properties do not show what is sent.
* A value that you set is sent with every request, until you assign a new `AuthorizationType`.

### Server and client certificates

```swift
soap.certificates = [
    // the certificate of the server (DER)
    SOAPEngine.Certificate(fileName: serverCerPath, type: .pinning),
    // the identity of the client
    SOAPEngine.Certificate(fileName: clientP12Path, password: password, type: .default)
]
```

* A file name is looked for in the main bundle; a path works too (use a full one).
* A `.default` certificate without a `password` uses that of `authorization`.
* With a `.pinning` certificate the server must show exactly that certificate (only the first `.pinning` one counts, and a renewed server certificate needs a new file).
* The system must trust it as well, unless `selfSigned = true`: then only the pin counts, and neither the host name nor the dates are checked, which is the way to pin a self-signed server.
* `selfSigned = true` without a pin accepts any server: use it for tests only.
* Pinning does nothing for an `http` address.
* The `.default` identity is sent when a server asks for a client certificate, the server a redirect leads to included.

### XML signature and encryption

```swift
soap.certificates = [
    SOAPEngine.Certificate(fileName: clientP12Path, password: password, type: .sign),
    // the server certificate; use .verification to check the reply and not encrypt the request
    SOAPEngine.Certificate(fileName: serverCerPath, type: .encryption)
]
```

* A signed request needs the server certificate, and its reply is accepted only if the signature is valid.
* The before-parsing hooks and the notifications of the received data get the reply **before it is verified**.
* Do not send again by itself, in a loop, a signed request whose reply cannot be verified.
* For a service that you do not trust set `maximumReplySize` too.
* Such a reply could still be one that the server sent earlier, within the time of its timestamp: for a service that sends the `SignatureConfirmation` of WS-Security 1.1 (WCF with `RequireSignatureConfirmation`), set `requiresSignatureConfirmation = true`, and only a reply that confirms the signature of its own request is read.
* A single `.signAndEncryption` certificate does everything alone.

### AES256 of values

```swift
// set it before the parameters, or the request is not sent
soap.encryptionPassword = "my-password"
```

* The default block mode is ECB, the format of version 1.x: equal values give equal ciphertexts.
* `encryptionMode = .cbc` uses a random IV.
* Neither mode protects integrity. Use TLS in any case.

### Parameters with attributes

```swift
soap.setParam(["name": "Genesis",
               "chapter": SOAPEngine.ValueAttributes(value: 1, attributes: ["order": "asc"])],
              forKey: "Book",
              attributes: ["rack": "2"])
```

Attribute values are escaped. A tag or attribute name that is not a valid XML name stops the request with an error.

## Migrating from 1.x

* The 1.x methods, properties, delegates and notification names are still declared, as deprecated or unavailable API with a message.
* 3DES and social login are not available.
* The license key is not needed any more.

Some behaviour changed without a compiler message, for example a Swift delegate has one method to rename: read [MIGRATION.md](MIGRATION.md) before you update.

## Cleartext HTTP

App Transport Security blocks `http://` addresses: see the Apple documentation of `NSAppTransportSecurity` if your service has no TLS.

## License

Copyright © 2012-2026 Priore. SOAPEngine is released under the Apache License 2.0: see [LICENSE.md](LICENSE.md).

## Support Development
If this project has been helpful to you, please consider making a small donation. Your support is crucial for funding new features, covering hosting costs, or simply buying me a coffee! Every contribution, big or small, is highly appreciated.

Scan the code below with your cryptocurrency wallet or copy the address.

|Donate with BTC (Bitcoin)
|:------------:|
|![BTC QR code](docs/priore_btc_segwit_safepay.jpg)
|`BTC Address (SegWit) : bc1q6mxjea7xfjprl70k80jt8gyqxjvp5j6pa9yzxs`

This address can only accept BTC (Bitcoin). To avoid losing assets, do NOT send other currencies to this address.
