// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Widgets",
    platforms: [.iOS(.v17)],
    products: [
        .library(name: "WeightGymWidget", targets: ["WeightGymWidget"]),
    ],
    targets: [
        .target(name: "WeightGymWidget", path: "weight-gym/Sources"),
        .testTarget(name: "WeightGymWidgetTests", dependencies: ["WeightGymWidget"],
                    path: "weight-gym/Tests"),
    ]
)
