import Foundation
import SwiftData
import Testing
@testable import RankerApp

@MainActor
struct CatalogEntryTests {
    private let container: ModelContainer
    private let category: RankCategory
    private let noir: RankList
    private let heroes: RankList
    private var context: ModelContext { container.mainContext }

    private let darkKnight = Self.result("155", "The Dark Knight")

    init() throws {
        container = try AppStore.makeContainer(for: .inMemory)
        category = RankCategory(name: "Movies", symbolName: "film", position: 0)
        container.mainContext.insert(category)
        noir = try #require(category.addSublist(title: "Noir"))
        heroes = try #require(category.addSublist(title: "Heroes"))
    }

    private static func result(_ id: String, _ title: String, source: String = "tmdb") -> CatalogResult {
        CatalogResult(
            source: source, sourceID: id, title: title, year: 2008, summary: "Gotham.", coverPath: "/cover.jpg"
        )
    }

    private func entries() throws -> [CatalogEntry] {
        try context.fetch(FetchDescriptor<CatalogEntry>())
    }

    @Test func addsALinkedItemToTheBottom() throws {
        noir.addItem(title: "Typed in")
        let item = try #require(try noir.addItem(from: darkKnight))
        try context.save()

        #expect(noir.rankedItems.map(\.title) == ["Typed in", "The Dark Knight"])
        #expect(noir.rankedItems.map(\.position) == [0, 1])
        #expect(noir.rankedItems[0].entry == nil)
        let entry = try #require(item.entry)
        #expect(entry.source == "tmdb")
        #expect(entry.sourceID == "155")
        #expect(entry.title == "The Dark Knight")
        #expect(entry.year == 2008)
        #expect(entry.summary == "Gotham.")
        #expect(entry.coverPath == "/cover.jpg")
        #expect(entry.genres == nil)
        #expect(entry.runtimeMinutes == nil)
        #expect(entry.director == nil)
    }

    @Test func linkSurvivesSaving() throws {
        try noir.addItem(from: darkKnight)
        try context.save()
        let saved = try ModelContext(container).fetch(FetchDescriptor<RankItem>())
        #expect(saved.map { $0.entry?.sourceID } == ["155"])
    }

    @Test(arguments: [true, false])
    func twoListsShareOneEntry(savingBetween: Bool) throws {
        let first = try noir.addItem(from: darkKnight)
        if savingBetween { try context.save() }
        let second = try heroes.addItem(from: darkKnight)
        try context.save()
        #expect(try entries().count == 1)
        #expect(first?.entry != nil)
        #expect(first?.entry?.id == second?.entry?.id)
    }

    @Test func addingTwiceToOneListIsRefused() throws {
        try noir.addItem(from: darkKnight)
        #expect(noir.contains(darkKnight))
        #expect(!heroes.contains(darkKnight))
        #expect(try noir.addItem(from: darkKnight) == nil)
        #expect(try noir.addItem(from: Self.result("155", "Another title")) == nil)
        #expect(noir.rankedItems.map(\.title) == ["The Dark Knight"])
        #expect(try entries().count == 1)
    }

    @Test func moviesAreToldApartBySourceAndIDNotTitle() throws {
        try noir.addItem(from: Self.result("1", "Dune"))
        try noir.addItem(from: Self.result("2", "Dune"))
        try noir.addItem(from: Self.result("1", "Dune", source: "other"))
        #expect(noir.rankedItems.count == 3)
        #expect(try entries().count == 3)
    }

    @Test func blankTitleSavesNothing() throws {
        #expect(try noir.addItem(from: Self.result("1", " ")) == nil)
        #expect(noir.items.isEmpty)
        #expect(try entries().isEmpty)
    }

    @Test func deletingAnItemKeepsAnEntryStillInUse() throws {
        try noir.addItem(from: darkKnight)
        try heroes.addItem(from: darkKnight)
        try context.save()

        noir.removeItems(at: [0])
        try context.save()
        #expect(try entries().count == 1)
        #expect(heroes.rankedItems.first?.entry?.sourceID == "155")

        heroes.removeItems(at: [0])
        try context.save()
        #expect(try entries().isEmpty)
    }

    @Test func deletingBothItemsBeforeSavingRemovesTheEntry() throws {
        try noir.addItem(from: darkKnight)
        try heroes.addItem(from: darkKnight)
        try context.save()
        noir.removeItems(at: [0])
        heroes.removeItems(at: [0])
        try context.save()
        #expect(try entries().isEmpty)
    }

    @Test func aDeletedMovieCanBeAddedAgainBeforeSaving() throws {
        try noir.addItem(from: darkKnight)
        try context.save()
        noir.removeItems(at: [0])
        try noir.addItem(from: darkKnight)
        try context.save()
        #expect(noir.rankedItems.map { $0.entry?.sourceID } == ["155"])
        #expect(try entries().count == 1)
    }

    @Test func deletingASublistRemovesOnlyUnusedEntries() throws {
        try noir.addItem(from: darkKnight)
        try noir.addItem(from: Self.result("949", "Heat"))
        noir.addItem(title: "Typed in")
        try heroes.addItem(from: darkKnight)
        try context.save()

        category.removeSublist(noir)
        try context.save()
        #expect(try entries().map(\.sourceID) == ["155"])
        #expect(try context.fetchCount(FetchDescriptor<RankItem>()) == 1)
        #expect(heroes.rankedItems.first?.entry?.sourceID == "155")
    }
}
