import Foundation
import SwiftData

/// An ordered ranking inside a category. Change items only through these methods,
/// which keep positions contiguous from zero.
@Model
final class RankList {
    private(set) var id: UUID
    private(set) var title: String
    private(set) var isMain: Bool
    private(set) var createdAt: Date
    var category: RankCategory?

    @Relationship(deleteRule: .cascade, inverse: \RankItem.list)
    private(set) var items: [RankItem]

    init(title: String, isMain: Bool) {
        self.id = UUID()
        self.title = title
        self.isMain = isMain
        self.createdAt = .now
        self.items = []
    }

    /// SwiftData doesn't preserve relationship order, so always read items through this.
    var rankedItems: [RankItem] {
        items.sorted { $0.position < $1.position }
    }

    /// Ignores the change when the title is blank. The main list can't be renamed.
    func rename(to title: String) {
        guard !isMain, let title = title.nonBlank else { return }
        self.title = title
    }

    /// Adds to the bottom of the ranking. Returns nil when the title is blank.
    @discardableResult
    func addItem(title: String, note: String = "") -> RankItem? {
        guard let title = title.nonBlank else { return nil }
        let item = RankItem(title: title, note: note.nonBlank ?? "", position: items.count)
        items.append(item)
        return item
    }

    /// Adds a catalog result to the bottom of the ranking, linked to its saved entry. Returns nil when
    /// it's already in this list, its title is blank, or this list isn't in a store.
    @discardableResult
    func addItem(from result: CatalogResult) throws -> RankItem? {
        guard let modelContext, result.title.nonBlank != nil, !contains(result) else { return nil }
        let entry = try CatalogEntry.findOrCreate(for: result, in: modelContext)
        let item = addItem(title: result.title)
        item?.entry = entry
        return item
    }

    func contains(_ result: CatalogResult) -> Bool {
        items.contains { $0.entry?.matches(result) == true }
    }

    func moveItems(from source: IndexSet, to destination: Int) {
        var ranked = rankedItems
        let moving = source.map { ranked[$0] }
        let insertion = destination - source.count(where: { $0 < destination })
        for index in source.reversed() { ranked.remove(at: index) }
        ranked.insert(contentsOf: moving, at: insertion)
        renumber(ranked)
    }

    func removeItems(at offsets: IndexSet) {
        var ranked = rankedItems
        let removed = offsets.map { ranked[$0] }
        for index in offsets.reversed() { ranked.remove(at: index) }
        items = ranked
        renumber(ranked)
        for item in removed {
            item.unlinkEntry()
            item.modelContext?.delete(item)
        }
    }

    private func renumber(_ ranked: [RankItem]) {
        for (index, item) in ranked.enumerated() where item.position != index {
            item.position = index
        }
    }
}
