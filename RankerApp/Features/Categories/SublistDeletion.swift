/// The question to ask before deleting a sublist that has items. It copies its text up front,
/// because the alert is still on screen for a moment after the sublist is gone.
struct SublistDeletion {
    let list: RankList
    let title: String
    let message: String

    /// Returns nil when the sublist is empty, since there's nothing to lose.
    init?(_ list: RankList) {
        let count = list.items.count
        guard count > 0 else { return nil }
        self.list = list
        title = "Delete “\(list.title)”?"
        message = "\(count) \(count == 1 ? "item" : "items") will be deleted with it. You can’t undo this."
    }
}
