import Foundation
import SwiftData

/// One entry in a ranking. `position` is zero-based and managed by `RankList`.
@Model
final class RankItem {
    private(set) var id: UUID
    private(set) var title: String
    private(set) var note: String
    var position: Int
    var list: RankList?

    /// The saved movie this item stands for, if any. The item keeps its own title either way.
    var entry: CatalogEntry?

    init(title: String, note: String, position: Int) {
        self.id = UUID()
        self.title = title
        self.note = note
        self.position = position
    }

    /// Ignores the change when the title is blank.
    func update(title: String, note: String) {
        guard let title = title.nonBlank else { return }
        self.title = title
        self.note = note.nonBlank ?? ""
    }

    /// Call before deleting the item. Deletes the saved movie too if no other item uses it.
    func unlinkEntry() {
        guard let entry else { return }
        self.entry = nil
        if entry.items.isEmpty { entry.modelContext?.delete(entry) }
    }
}
