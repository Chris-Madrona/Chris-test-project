import Foundation
import SwiftData

/// Creates the SwiftData container. UI tests use their own on-disk file, so they can
/// check that data survives a relaunch without touching real data.
enum AppStore {
    enum Mode: Equatable {
        case standard
        case inMemory
        case uiTest(reset: Bool)

        static var current: Mode {
            let arguments = ProcessInfo.processInfo.arguments
            guard arguments.contains("--ui-testing") else { return .standard }
            return .uiTest(reset: arguments.contains("--reset-store"))
        }
    }

    static let schema = Schema([RankCategory.self, RankList.self, RankItem.self, CatalogEntry.self])

    static func makeContainer(for mode: Mode) throws -> ModelContainer {
        let configuration: ModelConfiguration
        switch mode {
        case .standard:
            configuration = ModelConfiguration(schema: schema)
        case .inMemory:
            configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        case .uiTest(let reset):
            let folder = URL.temporaryDirectory.appending(path: "UITestStore", directoryHint: .isDirectory)
            if reset, FileManager.default.fileExists(atPath: folder.path) {
                try FileManager.default.removeItem(at: folder)
            }
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            configuration = ModelConfiguration(schema: schema, url: folder.appending(path: "ranker.store"))
        }
        return try ModelContainer(for: schema, configurations: configuration)
    }
}
