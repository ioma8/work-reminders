// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "WorkReminders",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(name: "WorkRemindersApp", targets: ["WorkRemindersApp"])
    ],
    targets: [
        .target(
            name: "WorkRemindersCore"
        ),
        .executableTarget(
            name: "WorkRemindersApp",
            dependencies: ["WorkRemindersCore"],
            swiftSettings: [
                .unsafeFlags(["-parse-as-library"])
            ]
        ),
        .testTarget(
            name: "WorkRemindersTests",
            dependencies: ["WorkRemindersCore"]
        )
    ]
)
