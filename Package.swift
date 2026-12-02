// swift-tools-version:6.2
import PackageDescription

let package = Package(
    name: "SOAPEngine",
    platforms: [
        .iOS(.v15),
        .macOS(.v12),
        .tvOS(.v15),
        .watchOS(.v9)
    ],
    products: [
        .library(name: "SOAPEngine", targets: ["SOAPEngine"])
    ],
    dependencies: [
        // fork of cezheng/Fuzi 3.1.3: element attributes read without quadratic lookups
        .package(url: "https://github.com/priore/Fuzi.git", exact: "3.1.5"),
        .package(url: "https://github.com/sonsongithub/HTMLSpecialCharacters.git", from: "1.4.0")
    ],
    targets: [
        .target(
            name: "SOAPEngine",
            dependencies: ["Fuzi", "HTMLSpecialCharacters"],
            path: "SOAPEngine/SOAPEngine",
            exclude: ["Info.plist", "SOAPEngine.h"],
            linkerSettings: [
                .linkedLibrary("xml2"),
                .linkedFramework("Security")
            ]
        )
    ],
    // the library is written in the Swift 5 language mode; the applications that use it choose their own
    swiftLanguageModes: [.v5]
)
