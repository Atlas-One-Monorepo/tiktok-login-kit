// swift-tools-version: 5.9

import PackageDescription

let package = Package(
    name: "tiktok_login_ios",
    platforms: [.iOS("13.0")],
    products: [
        .library(name: "tiktok-login-ios", targets: ["tiktok_login_ios"])
    ],
    dependencies: [
        .package(name: "FlutterFramework", path: "../FlutterFramework"),
        .package(
            url: "https://github.com/tiktok/tiktok-opensdk-ios.git",
            exact: "2.5.0"
        ),
    ],
    targets: [
        .target(
            name: "tiktok_login_ios",
            dependencies: [
                .product(name: "FlutterFramework", package: "FlutterFramework"),
                .product(name: "TikTokOpenAuthSDK", package: "tiktok-opensdk-ios"),
                .product(name: "TikTokOpenSDKCore", package: "tiktok-opensdk-ios"),
            ],
            resources: [.process("PrivacyInfo.xcprivacy")]
        ),
        .testTarget(
            name: "tiktok_login_iosTests",
            dependencies: ["tiktok_login_ios"]
        ),
    ]
)
