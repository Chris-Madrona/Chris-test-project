import Foundation
import SwiftData
import Testing
@testable import RankerApp

@MainActor
struct RankListTests {
    private let container: ModelContainer
    private let list: RankList

    init() throws {
        container = try AppStore.makeContainer(for: .inMemory)
        let category = RankCategory(name: "Books", symbolName: "book", position: 0)
        container.mainContext.insert(category)
        list = try #require(category.addSublist(title: "Sci-fi"))
        for title in ["A", "B", "C", "D"] { list.addItem(title: title) }
    }

    private func expectOrder(_ titles: [String], sourceLocation: SourceLocation = #_sourceLocation) {
        #expect(list.rankedItems.map(\.title) == titles, sourceLocation: sourceLocation)
        #expect(list.rankedItems.map(\.position) == Array(titles.indices), sourceLocation: sourceLocation)
    }

    @Test func addsToTheBottom() {
        expectOrder(["A", "B", "C", "D"])
    }

    @Test(arguments: [
        (IndexSet(integer: 3), 0, ["D", "A", "B", "C"]),
        (IndexSet(integer: 0), 4, ["B", "C", "D", "A"]),
        (IndexSet(integer: 1), 2, ["A", "B", "C", "D"]),
        (IndexSet([0, 2]), 4, ["B", "D", "A", "C"]),
        (IndexSet([1, 3]), 0, ["B", "D", "A", "C"]),
    ])
    func moves(source: IndexSet, destination: Int, expected: [String]) {
        list.moveItems(from: source, to: destination)
        expectOrder(expected)
    }

    @Test func removingClosesTheGap() throws {
        list.removeItems(at: IndexSet([0, 2]))
        expectOrder(["B", "D"])
        try container.mainContext.save()
        #expect(try container.mainContext.fetchCount(FetchDescriptor<RankItem>()) == 2)
    }

    @Test func orderSurvivesSaving() throws {
        list.moveItems(from: IndexSet(integer: 3), to: 0)
        try container.mainContext.save()
        let descriptor = FetchDescriptor<RankItem>(sortBy: [SortDescriptor(\.position)])
        let titles = try ModelContext(container).fetch(descriptor).map(\.title)
        #expect(titles == ["D", "A", "B", "C"])
    }

    @Test func blankTitlesAreRejected() {
        #expect(list.addItem(title: "  \n") == nil)
        list.rankedItems[0].update(title: " ", note: "ignored")
        expectOrder(["A", "B", "C", "D"])
        #expect(list.rankedItems[0].note.isEmpty)
    }

    @Test func addingSeveralInARowSkipsBlanksAndKeepsTheOrder() throws {
        let added = ["E", " ", "F", "", "G"].map { list.addItem(title: $0, note: "Note \($0)") }
        #expect(added.map { $0?.title } == ["E", nil, "F", nil, "G"])
        expectOrder(["A", "B", "C", "D", "E", "F", "G"])
        #expect(list.rankedItems.suffix(3).map(\.note) == ["Note E", "Note F", "Note G"])
        try container.mainContext.save()
        #expect(try container.mainContext.fetchCount(FetchDescriptor<RankItem>()) == 7)
    }

    @Test func renamingTrimsTheNameAndSurvivesSaving() throws {
        list.rename(to: "  Space Opera\n")
        #expect(list.title == "Space Opera")
        expectOrder(["A", "B", "C", "D"])
        try container.mainContext.save()
        let saved = try ModelContext(container).fetch(FetchDescriptor<RankList>())
        #expect(saved.filter { !$0.isMain }.map(\.title) == ["Space Opera"])
    }

    @Test(arguments: ["", "  ", " \n\t"])
    func blankNamesAreRejected(name: String) {
        list.rename(to: name)
        #expect(list.title == "Sci-fi")
    }

    @Test func mainListCannotBeRenamed() throws {
        let mainList = try #require(list.category?.mainList)
        mainList.rename(to: "Favorites")
        #expect(mainList.title == "All Books")
    }

    @Test func textIsTrimmed() {
        let item = list.addItem(title: " Dune ", note: " Herbert ")
        #expect(item?.title == "Dune")
        #expect(item?.note == "Herbert")
    }
}
