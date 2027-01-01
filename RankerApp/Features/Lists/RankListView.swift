import SwiftUI

struct RankListView: View {
    let list: RankList

    @Environment(\.colorScheme) private var colorScheme
    @State private var editor: ItemEditor.Mode?
    @State private var search: MovieSearch?

    var body: some View {
        let ranked = list.rankedItems
        List {
            ForEach(ranked) { item in
                Button {
                    editor = .edit(item)
                } label: {
                    RankItemRow(item: item)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Rank \(item.position + 1), \(item.title)")
                .accessibilityValue(item.note)
                .accessibilityHint("Edits this item")
            }
            .onMove(perform: list.moveItems)
            .onDelete(perform: list.removeItems)
        }
        .overlay {
            if ranked.isEmpty {
                ContentUnavailableView(
                    "Nothing ranked yet",
                    systemImage: "list.number",
                    description: Text("Add your first favorite, then drag to reorder.")
                )
            }
        }
        .navigationTitle(list.title)
        .toolbar {
            if let ranking = SharedRanking(list) {
                ToolbarItem { shareMenu(for: ranking) }
            }
            if !ranked.isEmpty {
                ToolbarItem { EditButton() }
            }
            ToolbarItem(placement: .primaryAction) {
                Button("Add Item", systemImage: "plus", action: addItem)
            }
        }
        .sheet(item: $editor) { mode in
            ItemEditor(list: list, mode: mode)
        }
        .sheet(item: $search) { search in
            MovieSearchView(list: list, search: search)
        }
    }

    /// Opens search for movies, and the form for everything else.
    private func addItem() {
        search = MovieSearch(for: list.category)
        if search == nil { editor = .add() }
    }

    private func shareMenu(for ranking: SharedRanking) -> some View {
        let image = RankingImage(ranking: ranking, colorScheme: colorScheme)
        return Menu("Share", systemImage: "square.and.arrow.up") {
            ShareLink(item: ranking.text) {
                Label("Text", systemImage: "text.alignleft")
            }
            ShareLink(item: image, preview: SharePreview(ranking.title, image: image)) {
                Label("Image", systemImage: "photo")
            }
        }
    }
}

private struct RankItemRow: View {
    let item: RankItem

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Text(item.position + 1, format: .number)
                .font(.headline.monospacedDigit())
                .foregroundStyle(.tint)
                .frame(minWidth: 28, alignment: .trailing)
            VStack(alignment: .leading, spacing: 2) {
                Text(item.title)
                if !item.note.isEmpty {
                    Text(item.note)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer(minLength: 0)
        }
        .contentShape(.rect)
    }
}
