// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "ZHHRadioButton",
    platforms: [
        .iOS(.v15)
    ],
    products: [
        .library(name: "ZHHRadioButton", targets: ["ZHHRadioButton"])
    ],
    targets: [
        .target(
            name: "ZHHRadioButton",
            path: "ZHHRadioButton",
            sources: ["Classes"],
            resources: [.copy("PrivacyInfo.xcprivacy")]
        )
    ]
)
