// swift-tools-version: 6.0

import PackageDescription

// The Smoke reports context: the UI smoke test's published results, as the
// app's "Smoke tests" screen reads them (spec 14). A run per pull request,
// its scenarios and their recordings, and the index of runs. It holds none
// of her data and depends on no other context. Foundation only, Swift 6
// language mode. See docs/architecture.md.
let package = Package(
    name: "TippySmokeReports",
    platforms: [
        .iOS(.v17),
        .macOS(.v13),
    ],
    products: [
        .library(name: "TippySmokeReports", targets: ["TippySmokeReports"]),
    ],
    targets: [
        .target(name: "TippySmokeReports"),
        .testTarget(name: "TippySmokeReportsTests", dependencies: ["TippySmokeReports"]),
    ],
    swiftLanguageModes: [.v6]
)
