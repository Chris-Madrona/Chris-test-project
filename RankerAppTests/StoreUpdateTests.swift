import Foundation
import SwiftData
import Testing
@testable import RankerApp

/// The models as they were before `CatalogEntry`, so a test can create a store like the ones
/// already on people's phones. Don't update these when the app's models change.
private enum BeforeCatalog {
    @Model
    final class RankCategory {
        var id: UUID
        var name: String
        var symbolName: String
        var position: Int
        @Relationship(deleteRule: .cascade, inverse: \RankList.category)
        var lists: [RankList]

        init(name: String, position: Int) {
            self.id = UUID()
            self.name = name
            self.symbolName = "film"
            self.position = position
            self.lists = []
        }
    }

    @Model
    final class RankList {
        var id: UUID
        var title: String
        var isMain: Bool
        var createdAt: Date
        var category: RankCategory?
        @Relationship(deleteRule: .cascade, inverse: \RankItem.list)
        var items: [RankItem]

        init(title: String, isMain: Bool) {
            self.id = UUID()
            self.title = title
            self.isMain = isMain
            self.createdAt = .now
            self.items = []
        }
    }

    @Model
    final class RankItem {
        var id: UUID
        var title: String
        var note: String
        var position: Int
        var list: RankList?

        init(title: String, note: String, position: Int) {
            self.id = UUID()
            self.title = title
            self.note = note
            self.position = position
        }
    }
}

@MainActor
struct StoreUpdateTests {
    private func createOldStore(at url: URL) throws {
        let schema = Schema([
            BeforeCatalog.RankCategory.self, BeforeCatalog.RankList.self, BeforeCatalog.RankItem.self,
        ])
        let container = try ModelContainer(for: schema, configurations: ModelConfiguration(schema: schema, url: url))
        let context = container.mainContext
        for (index, name) in ["Books", "Movies"].enumerated() {
            let category = BeforeCatalog.RankCategory(name: name, position: index)
            context.insert(category)
            category.lists.append(BeforeCatalog.RankList(title: "All \(name)", isMain: true))
            let sublist = BeforeCatalog.RankList(title: "Best \(name)", isMain: false)
            category.lists.append(sublist)
            for position in 0..<3 {
                sublist.items.append(BeforeCatalog.RankItem(
                    title: "\(name) \(position)", note: "Note \(position)", position: position
                ))
            }
        }
        try context.save()
    }

    @Test func updatingKeepsEverythingAndGivesMoviesItsCatalog() throws {
        let folder = URL.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appending(path: "ranker.store")
        try createOldStore(at: url)

        let configuration = ModelConfiguration(schema: AppStore.schema, url: url)
        let container = try ModelContainer(for: AppStore.schema, configurations: configuration)
        try CategorySeeder.seedIfNeeded(in: container.mainContext)

        // A new context reads what was saved, not what's in memory.
        let context = ModelContext(container)
        let categories = try context.fetch(FetchDescriptor<RankCategory>(sortBy: [SortDescriptor(\.position)]))
        #expect(categories.map(\.name) == ["Books", "Movies"])
        #expect(categories.map(\.catalog) == [nil, "tmdb"])
        for category in categories {
            #expect(category.mainList?.title == "All \(category.name)")
            #expect(category.sublists.map(\.title) == ["Best \(category.name)"])
            let items = try #require(category.sublists.first).rankedItems
            #expect(items.map(\.title) == (0..<3).map { "\(category.name) \($0)" })
            #expect(items.map(\.note) == ["Note 0", "Note 1", "Note 2"])
            #expect(items.map(\.position) == [0, 1, 2])
            #expect(items.allSatisfy { $0.entry == nil })
        }
    }
}
