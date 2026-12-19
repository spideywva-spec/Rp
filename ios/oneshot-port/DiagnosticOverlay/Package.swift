// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "BRDiagnosticOverlay",
    platforms: [.iOS(.v15)],
    products: [.library(name: "BRDiagnosticOverlay", type: .dynamic, targets: ["BRDiagnosticOverlay"])],
    targets: [.target(name: "BRDiagnosticOverlay")]
)
