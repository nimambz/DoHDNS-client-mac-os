// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "DoHDNS",
    platforms: [
        .macOS(.v12)
    ],
    products: [
        .executable(
            name: "DoHDNS",
            targets: ["DoHDNS"]
        ),
    ],
    dependencies: [],
    targets: [
        .executableTarget(
            name: "DoHDNS",
            dependencies: [],
            path: ".",
            exclude: [
                "README.md",
                "INSTALL.md",
                "QUICKSTART.md",
                "SETUP_XCODE.md",
                "Makefile",
                "build.sh",
                "create_app.sh",
                "Info.plist",
                ".gitignore"
            ],
            sources: [
                "DohDNSApp.swift",
                "ContentView.swift",
                "DNSManager.swift",
                "DoHClient.swift",
                "DoHProxyServer.swift",
                "DoHProxyError.swift"
            ]
        ),
    ]
)


