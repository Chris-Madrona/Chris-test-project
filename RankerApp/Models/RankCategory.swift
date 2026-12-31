import Foundation
import SwiftData

/// A top-level topic, such as Books. It always has exactly one main list, created with it.
/// (Named `RankCategory` because `Category` clashes with an Objective-C runtime type.)
@Model
final class RankCategory {
    private(set) var id: UUID
    var name: String
    var symbolName: String
    var position: Int

    /// Where this category's real items come from, such as `tmdb`. Nil when items are only typed in.
    var catalog: String?

    @Relationship(deleteRule: .cascade, inverse: \RankList.category)
    private(set) var lists: [RankList]

    init(name: String, symbolName: String, position: Int, catalog: String? = nil) {
        self.id = UUID()
        self.name = name
        self.symbolName = symbolName
        self.position = position
        self.catalog = catalog
        self.lists = [RankList(title: "All \(name)", isMain: true)]
    }

    var mainList: RankList? {
        lists.first(where: \.isMain)
    }

    var sublists: [RankList] {
        lists.filter { !$0.isMain }.sorted { $0.createdAt < $1.createdAt }
    }

    /// Returns nil when the title is blank.
    @discardableResult
    func addSublist(title: String) -> RankList? {
        guard let title = title.nonBlank else { return nil }
        let list = RankList(title: title, isMain: false)
        lists.append(list)
        return list
    }

    /// The main list can't be removed.
    func removeSublist(_ list: RankList) {
        guard !list.isMain, lists.contains(where: { $0.id == list.id }) else { return }
        lists.removeAll { $0.id == list.id }
        for item in list.items { item.unlinkEntry() }
        list.modelContext?.delete(list)
    }
}
