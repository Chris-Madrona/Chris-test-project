import SwiftUI

/// Finds movies and adds them to a list. It stays open so people can add several.
struct MovieSearchView: View {
    let list: RankList
    @Bindable var search: MovieSearch

    @Environment(\.dismiss) private var dismiss
    /// Starting as true opens the keyboard with the screen.
    @State private var isSearchActive = true
    @State private var editor: ItemEditor.Mode?
    @State private var couldNotAdd = false

    var body: some View {
        NavigationStack {
            List {
                // First, so that results and the keyboard never hide it.
                Button(addYourselfTitle, systemImage: "square.and.pencil") {
                    editor = .add(title: search.text.nonBlank ?? "")
                }
                Section {
                    outcome
                } header: {
                    HStack {
                        Text("Movies")
                        Spacer()
                        if search.isSearching { ProgressView().controlSize(.small) }
                    }
                }
            }
            .listStyle(.plain)
            .navigationTitle("Add Movies")
            .navigationBarTitleDisplayMode(.inline)
            .searchable(
                text: $search.text, isPresented: $isSearchActive,
                placement: .navigationBarDrawer(displayMode: .always), prompt: "Movie title"
            )
            // Keeps Done on screen while searching.
            .searchPresentationToolbarBehavior(.avoidHidingContent)
            .autocorrectionDisabled()
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .sheet(item: $editor) { mode in
                ItemEditor(list: list, mode: mode)
            }
            .alert("Couldn’t add the movie", isPresented: $couldNotAdd) {} message: {
                Text("Please try again.")
            }
        }
    }

    private var addYourselfTitle: String {
        if let text = search.text.nonBlank { "Add “\(text)” yourself" } else { "Add one yourself" }
    }

    @ViewBuilder private var outcome: some View {
        switch search.outcome {
        case .nothingYet:
            if !search.isSearching {
                Text("Type at least \(MovieSearch.minimumLength) characters of a title.")
                    .foregroundStyle(.secondary)
            }
        case .movies(let movies):
            ForEach(movies, id: \.self) { movie in
                MovieResultRow(movie: movie, isAdded: list.contains(movie)) { add(movie) }
            }
        case .problem(let problem):
            ContentUnavailableView {
                Label(problem.title, systemImage: problem.symbolName)
            } description: {
                Text(problem.message)
            } actions: {
                if problem.canRetry {
                    Button("Try Again") { search.retry() }
                        .buttonStyle(.bordered)
                }
            }
            .listRowSeparator(.hidden)
        }
    }

    private func add(_ movie: CatalogResult) {
        do {
            try list.addItem(from: movie)
        } catch {
            couldNotAdd = true
        }
    }
}

private struct MovieResultRow: View {
    let movie: CatalogResult
    let isAdded: Bool
    let add: () -> Void

    var body: some View {
        Button(action: add) {
            HStack(spacing: 12) {
                CoverView(source: movie.source, path: movie.coverPath, width: 44)
                VStack(alignment: .leading, spacing: 2) {
                    Text(movie.title)
                    if let year {
                        Text(year)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
                Spacer(minLength: 0)
                Image(systemName: isAdded ? "checkmark.circle.fill" : "plus.circle")
                    .imageScale(.large)
                    .foregroundStyle(isAdded ? AnyShapeStyle(.green) : AnyShapeStyle(.tint))
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .disabled(isAdded)
        .accessibilityLabel([movie.title, year].compactMap(\.self).joined(separator: ", "))
        .accessibilityValue(isAdded ? "Added" : "Not added")
    }

    /// Text, because a number would be shown as "2,008".
    private var year: String? {
        movie.year.map { String($0) }
    }
}
