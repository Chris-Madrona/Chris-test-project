import SwiftData

/// Adds the starter categories the first time the app runs.
enum CategorySeeder {
    static let starters: [(name: String, symbolName: String, catalog: String?)] = [
        ("Books", "book", nil),
        ("Movies", "film", "tmdb"),
        ("Food", "fork.knife", nil),
        ("Destinations", "airplane", nil),
    ]

    static func seedIfNeeded(in context: ModelContext) throws {
        guard try context.fetchCount(FetchDescriptor<RankCategory>()) == 0 else {
            return try addMissingCatalogs(in: context)
        }
        for (index, starter) in starters.enumerated() {
            context.insert(RankCategory(
                name: starter.name, symbolName: starter.symbolName, position: index, catalog: starter.catalog
            ))
        }
        try context.save()
    }

    /// Categories saved before catalogs existed don't have one yet. Matching by name is safe because
    /// categories can't be renamed. Once they're filled in, this changes nothing.
    private static func addMissingCatalogs(in context: ModelContext) throws {
        for category in try context.fetch(FetchDescriptor<RankCategory>()) where category.catalog == nil {
            guard let catalog = starters.first(where: { $0.name == category.name })?.catalog else { continue }
            category.catalog = catalog
        }
        if context.hasChanges { try context.save() }
    }
}
