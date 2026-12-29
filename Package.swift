// swift-tools-version: 6.2
// Lets `swift test` run the unit tests on a Mac without a simulator, which is much faster.
// RankerApp.xcodeproj builds the app itself. Files that import SwiftUI are left out here, because
// they use iOS-only features, so keep logic that needs unit tests in files that don't import it.
import Foundation
import PackageDescription

let source = URL(filePath: #filePath).deletingLastPathComponent().appending(path: "RankerApp").path
let viewFiles = (FileManager.default.enumerator(atPath: source)?.compactMap { $0 as? String } ?? []).filter { path in
    guard path.hasSuffix(".swift"), let text = try? String(contentsOfFile: "\(source)/\(path)", encoding: .utf8) else {
        return false
    }
    return text.split(separator: "\n").contains("import SwiftUI")
}

let package = Package(
    name: "RankerApp",
    platforms: [.macOS(.v26)],
    targets: [
        .target(
            name: "RankerApp",
            path: "RankerApp",
            exclude: ["Assets.xcassets"] + viewFiles.sorted(),
            swiftSettings: [.defaultIsolation(MainActor.self)]
        ),
        .testTarget(name: "RankerAppTests", dependencies: ["RankerApp"], path: "RankerAppTests"),
    ]
)
