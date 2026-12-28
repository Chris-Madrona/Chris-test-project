import SwiftData

/// Adds the starter categories the first time the app runs.
enum CategorySeeder {
    static let starters: [(name: String, symbolName: String)] = [
        ("Books", "book"),
        ("Movies", "film"),
        ("Food", "fork.knife"),
        ("Destinations", "airplane"),
    ]

    static func seedIfNeeded(in context: ModelContext) throws {
        guard try context.fetchCount(FetchDescriptor<RankCategory>()) == 0 else { return }
        for (index, starter) in starters.enumerated() {
            context.insert(RankCategory(name: starter.name, symbolName: starter.symbolName, position: index))
        }
        try context.save()
    }
}
