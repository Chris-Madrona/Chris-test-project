import SwiftData
import Testing
@testable import RankerApp

@MainActor
struct SublistDeletionTests {
    private let container: ModelContainer
    private let category: RankCategory
    private let list: RankList

    init() throws {
        container = try AppStore.makeContainer(for: .inMemory)
        category = RankCategory(name: "Food", symbolName: "fork.knife", position: 0)
        container.mainContext.insert(category)
        list = try #require(category.addSublist(title: "Baked Goods"))
    }

    @Test func emptySublistNeedsNoConfirmation() {
        #expect(SublistDeletion(list) == nil)
    }

    @Test(arguments: [
        (1, "1 item will be deleted with it. You can’t undo this."),
        (2, "2 items will be deleted with it. You can’t undo this."),
        (12, "12 items will be deleted with it. You can’t undo this."),
    ])
    func namesTheSublistAndCountsItsItems(count: Int, message: String) throws {
        for number in 1...count { list.addItem(title: "Item \(number)") }
        let deletion = try #require(SublistDeletion(list))
        #expect(deletion.title == "Delete “Baked Goods”?")
        #expect(deletion.message == message)
    }

    @Test func askingDeletesNothing() throws {
        list.addItem(title: "Croissant")
        _ = try #require(SublistDeletion(list))
        #expect(category.sublists.map(\.title) == ["Baked Goods"])
        #expect(list.rankedItems.map(\.title) == ["Croissant"])
    }
}
