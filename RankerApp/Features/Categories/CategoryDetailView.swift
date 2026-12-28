import SwiftUI

struct CategoryDetailView: View {
    let category: RankCategory

    @State private var isAddingSublist = false
    @State private var newTitle = ""

    var body: some View {
        List {
            if let mainList = category.mainList {
                Section("Main list") {
                    RankListRow(list: mainList)
                }
            }
            Section("Sublists") {
                ForEach(category.sublists) { list in
                    RankListRow(list: list)
                }
                .onDelete(perform: deleteSublists)

                Button("New Sublist", systemImage: "plus") {
                    newTitle = ""
                    isAddingSublist = true
                }
            }
        }
        .navigationTitle(category.name)
        .alert("New Sublist", isPresented: $isAddingSublist) {
            TextField("Name", text: $newTitle)
            Button("Cancel", role: .cancel) {}
            Button("Create") { category.addSublist(title: newTitle) }
                .disabled(newTitle.nonBlank == nil)
        }
    }

    private func deleteSublists(at offsets: IndexSet) {
        let sublists = category.sublists
        for index in offsets { category.removeSublist(sublists[index]) }
    }
}

private struct RankListRow: View {
    let list: RankList

    var body: some View {
        NavigationLink(value: list) {
            Text(list.title)
                .badge(list.items.count)
        }
    }
}
