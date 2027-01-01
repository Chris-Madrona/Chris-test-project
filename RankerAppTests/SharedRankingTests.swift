import Foundation
import SwiftData
import Testing
@testable import RankerApp

@MainActor
struct SharedRankingTests {
    private let container: ModelContainer
    private let list: RankList

    init() throws {
        container = try AppStore.makeContainer(for: .inMemory)
        let category = RankCategory(name: "Books", symbolName: "book", position: 0)
        container.mainContext.insert(category)
        list = try #require(category.addSublist(title: "Sci-fi"))
    }

    @Test func textFollowsTheRankingAndLeavesOutNotes() throws {
        for title in ["Dune", "Neuromancer", "Hyperion"] { list.addItem(title: title, note: "Private") }
        list.moveItems(from: [2], to: 0)
        #expect(try #require(SharedRanking(list)).text == "Sci-fi\n1. Hyperion\n2. Dune\n3. Neuromancer")
    }

    @Test func anEmptyListCannotBeShared() {
        #expect(SharedRanking(list) == nil)
        list.addItem(title: "Dune")
        #expect(SharedRanking(list) != nil)
        list.removeItems(at: [0])
        #expect(SharedRanking(list) == nil)
    }

    @Test(arguments: [
        ("1984", "1. 1984"),
        ("2. Second", "1. 2. Second"),
        ("Dune\nMessiah", "1. Dune Messiah"),
        ("Dune\r\n\r\nMessiah", "1. Dune Messiah"),
        ("“Quotes” & <b>100%</b> %@", "1. “Quotes” & <b>100%</b> %@"),
        ("百年の孤独 📚👩‍🚀", "1. 百年の孤独 📚👩‍🚀"),
        ("ألف ليلة وليلة", "1. ألف ليلة وليلة"),
    ])
    func unusualTitlesStayOnOneLine(title: String, line: String) throws {
        list.addItem(title: title)
        #expect(try #require(SharedRanking(list)).text == "Sci-fi\n\(line)")
    }

    @Test(arguments: [(1, 1, 0), (25, 25, 0), (26, 25, 1), (40, 25, 15)])
    func onlyTheImageIsShortened(count: Int, shown: Int, overflow: Int) throws {
        let titles = (1...count).map { "Book \($0)" }
        for title in titles { list.addItem(title: title) }
        let ranking = try #require(SharedRanking(list))
        #expect(ranking.imageItems == Array(titles.prefix(shown)))
        #expect(ranking.imageOverflow == overflow)
        #expect(ranking.items == titles)
        #expect(ranking.text.hasSuffix("\n\(count). Book \(count)"))
    }
}
