/// What people send when they share a list. Notes are left out, because they may be personal.
nonisolated struct SharedRanking: Equatable {
    /// An image with more items than this would be too tall to read.
    static let imageItemLimit = 25

    let title: String
    /// Item titles from first to last.
    let items: [String]

    /// Returns nil when the list is empty, since there's nothing to share.
    init?(_ list: RankList) {
        let items = list.rankedItems.map { Self.singleLine($0.title) }
        guard !items.isEmpty else { return nil }
        title = Self.singleLine(list.title)
        self.items = items
    }

    /// The list's name, then each item on its own line with its rank.
    var text: String {
        ([title] + items.enumerated().map { "\($0.offset + 1). \($0.element)" }).joined(separator: "\n")
    }

    var imageItems: [String] {
        Array(items.prefix(Self.imageItemLimit))
    }

    /// How many items the image leaves out.
    var imageOverflow: Int {
        items.count - imageItems.count
    }

    /// Pasted titles can contain line breaks, which would look like extra items.
    private static func singleLine(_ text: String) -> String {
        text.split(whereSeparator: \.isNewline).joined(separator: " ")
    }
}
