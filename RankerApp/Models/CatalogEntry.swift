import Foundation
import SwiftData

/// One saved movie, shared by every item that links to it. It's identified by `source` and
/// `sourceID`, such as `tmdb` and `155`, never by title. `RankList` creates and deletes entries.
@Model
final class CatalogEntry {
    private(set) var id: UUID
    private(set) var source: String
    private(set) var sourceID: String
    private(set) var title: String
    private(set) var year: Int?
    private(set) var summary: String?
    private(set) var coverPath: String?
    private(set) var fetchedAt: Date

    // Search results don't include these.
    private(set) var genres: [String]?
    private(set) var runtimeMinutes: Int?
    private(set) var director: String?

    @Relationship(deleteRule: .nullify, inverse: \RankItem.entry)
    private(set) var items: [RankItem]

    init(_ result: CatalogResult) {
        self.id = UUID()
        self.source = result.source
        self.sourceID = result.sourceID
        self.title = result.title
        self.year = result.year
        self.summary = result.summary
        self.coverPath = result.coverPath
        self.fetchedAt = .now
        self.items = []
    }

    func matches(_ result: CatalogResult) -> Bool {
        source == result.source && sourceID == result.sourceID
    }

    /// Returns the saved entry for a result, or saves a new one.
    static func findOrCreate(for result: CatalogResult, in context: ModelContext) throws -> CatalogEntry {
        let source = result.source
        let sourceID = result.sourceID
        let descriptor = FetchDescriptor<CatalogEntry>(
            predicate: #Predicate { $0.source == source && $0.sourceID == sourceID }
        )
        if let saved = try context.fetch(descriptor).first { return saved }
        let entry = CatalogEntry(result)
        context.insert(entry)
        return entry
    }
}
