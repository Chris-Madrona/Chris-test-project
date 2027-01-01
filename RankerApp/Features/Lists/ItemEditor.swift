import SwiftUI

struct ItemEditor: View {
    enum Mode: Identifiable {
        /// `title` is what the form starts with.
        case add(title: String = "")
        case edit(RankItem)

        var id: String {
            switch self {
            case .add: "add"
            case .edit(let item): item.id.uuidString
            }
        }
    }

    let list: RankList
    let mode: Mode

    @Environment(\.dismiss) private var dismiss
    @FocusState private var isTitleFocused: Bool
    @State private var title: String
    @State private var note: String
    @State private var hasAddedItems = false

    init(list: RankList, mode: Mode) {
        self.list = list
        self.mode = mode
        switch mode {
        case .add(let title):
            _title = State(initialValue: title)
            _note = State(initialValue: "")
        case .edit(let item):
            _title = State(initialValue: item.title)
            _note = State(initialValue: item.note)
        }
    }

    var body: some View {
        NavigationStack {
            Form {
                TextField("Title", text: $title)
                    .focused($isTitleFocused)
                TextField("Note (optional)", text: $note, axis: .vertical)
                if isAdding {
                    Section {
                        Button("Save and Add Another", action: saveAndAddAnother)
                            .disabled(title.nonBlank == nil)
                    }
                }
            }
            .navigationTitle(isAdding ? "Add Item" : "Edit Item")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    // Items already added stay, so "Cancel" would be misleading after the first one.
                    Button(hasAddedItems ? "Close" : "Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save)
                        .disabled(title.nonBlank == nil)
                }
            }
            .onAppear { isTitleFocused = isAdding }
        }
        .presentationDetents([.medium, .large])
    }

    private var isAdding: Bool {
        if case .add = mode { true } else { false }
    }

    private func save() {
        switch mode {
        case .add: list.addItem(title: title, note: note)
        case .edit(let item): item.update(title: title, note: note)
        }
        dismiss()
    }

    private func saveAndAddAnother() {
        guard list.addItem(title: title, note: note) != nil else { return }
        title = ""
        note = ""
        hasAddedItems = true
        isTitleFocused = true
    }
}
