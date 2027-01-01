import SwiftUI

struct CategoryDetailView: View {
    let category: RankCategory

    @State private var isAddingSublist = false
    @State private var newTitle = ""
    @State private var isRenamingSublist = false
    @State private var sublistToRename: RankList?
    @State private var isConfirmingDeletion = false
    @State private var deletion: SublistDeletion?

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
                        .swipeActions {
                            // The destructive role slides the row away at once, so use it only
                            // when there's no question to answer first.
                            Button("Delete", systemImage: "trash", role: list.items.isEmpty ? .destructive : nil) {
                                requestDeletion(of: list)
                            }
                            .tint(.red)
                            Button("Rename", systemImage: "pencil") { requestNewName(for: list) }
                                .tint(.indigo)
                        }
                }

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
        .alert("Rename Sublist", isPresented: $isRenamingSublist, presenting: sublistToRename) { list in
            TextField("Name", text: $newTitle)
            Button("Cancel", role: .cancel) {}
            Button("Save") { list.rename(to: newTitle) }
                .disabled(newTitle.nonBlank == nil)
        }
        .alert(deletion?.title ?? "", isPresented: $isConfirmingDeletion, presenting: deletion) { deletion in
            Button("Cancel", role: .cancel) {}
            Button("Delete", role: .destructive) { delete(deletion.list) }
        } message: { deletion in
            Text(deletion.message)
        }
    }

    private func requestNewName(for list: RankList) {
        newTitle = list.title
        sublistToRename = list
        isRenamingSublist = true
    }

    /// Asks first if the sublist has items.
    private func requestDeletion(of list: RankList) {
        deletion = SublistDeletion(list)
        if deletion == nil {
            delete(list)
        } else {
            isConfirmingDeletion = true
        }
    }

    private func delete(_ list: RankList) {
        withAnimation { category.removeSublist(list) }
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
