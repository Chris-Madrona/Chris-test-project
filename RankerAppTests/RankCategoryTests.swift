import Foundation
import SwiftData
import Testing
@testable import RankerApp

@MainActor
struct RankCategoryTests {
    private let container: ModelContainer
    private var context: ModelContext { container.mainContext }

    init() throws {
        container = try AppStore.makeContainer(for: .inMemory)
    }

    @Test func hasExactlyOneMainList() {
        let category = RankCategory(name: "Food", symbolName: "fork.knife", position: 0)
        context.insert(category)
        category.addSublist(title: "Baked Goods")
        #expect(category.lists.filter(\.isMain).count == 1)
        #expect(category.sublists.map(\.title) == ["Baked Goods"])
    }

    @Test func mainListCannotBeRemoved() throws {
        let category = RankCategory(name: "Food", symbolName: "fork.knife", position: 0)
        context.insert(category)
        category.removeSublist(try #require(category.mainList))
        #expect(category.mainList != nil)
    }

    @Test func removingASublistDeletesItsItems() throws {
        let category = RankCategory(name: "Food", symbolName: "fork.knife", position: 0)
        context.insert(category)
        let sublist = try #require(category.addSublist(title: "Baked Goods"))
        sublist.addItem(title: "Croissant")
        try context.save()

        category.removeSublist(sublist)
        try context.save()

        #expect(category.sublists.isEmpty)
        #expect(try context.fetchCount(FetchDescriptor<RankItem>()) == 0)
    }

    @Test func blankSublistIsRejected() {
        let category = RankCategory(name: "Food", symbolName: "fork.knife", position: 0)
        context.insert(category)
        #expect(category.addSublist(title: "  ") == nil)
        #expect(category.sublists.isEmpty)
    }

    @Test func seedingHappensOnce() throws {
        try CategorySeeder.seedIfNeeded(in: context)
        try CategorySeeder.seedIfNeeded(in: context)
        let categories = try context.fetch(FetchDescriptor<RankCategory>(sortBy: [SortDescriptor(\.position)]))
        #expect(categories.map(\.name) == ["Books", "Movies", "Food", "Destinations"])
        #expect(categories.allSatisfy { $0.mainList != nil })
        #expect(categories.map(\.catalog) == [nil, "tmdb", nil, nil])
    }
}
