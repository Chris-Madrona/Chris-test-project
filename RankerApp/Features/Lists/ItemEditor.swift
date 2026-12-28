import SwiftUI

struct ItemEditor: View {
    enum Mode: Identifiable {
        case add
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

    init(list: RankList, mode: Mode) {
        self.list = list
        self.mode = mode
        switch mode {
        case .add:
            _title = State(initialValue: "")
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
            }
            .navigationTitle(isAdding ? "Add Item" : "Edit Item")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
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
}
