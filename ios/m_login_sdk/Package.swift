// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "m_login_sdk",
    platforms: [
        .iOS("13.0")
    ],
    products: [
        .library(name: "m-login-sdk", targets: ["m_login_sdk"])
    ],
    dependencies: [
        .package(name: "FlutterFramework", path: "../FlutterFramework")
    ],
    targets: [
        .target(
            name: "m_login_sdk",
            dependencies: [
                .product(name: "FlutterFramework", package: "FlutterFramework")
            ],
            resources: [
                 // If you have other resources that need to be bundled with your plugin, refer to
                 // the following instructions to add them:
                 // https://developer.apple.com/documentation/xcode/bundling-resources-with-a-swift-package
            ]
        )
    ]
)
