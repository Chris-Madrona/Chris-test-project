import Foundation
import Observation
import SwiftData
import Synchronization
import Testing
@testable import RankerApp

/// Temporary, for #10: does saving make a view that shows the list redraw? Removed in the next commit.
@MainActor
struct TemporaryObservationProbe {
    @Test func whatInvalidatesTheList() throws {
        let folder = URL.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let container = try ModelContainer(
            for: AppStore.schema,
            configurations: ModelConfiguration(schema: AppStore.schema, url: folder.appending(path: "probe.store")))
        let context = container.mainContext
        let category = RankCategory(name: "Books", symbolName: "book", position: 0)
        context.insert(category)
        let list = try #require(category.addSublist(title: "Sci-fi"))
        try context.save()

        func probe(_ name: String, _ change: () throws -> Void) rethrows {
            let fired = Atomic(false)
            withObservationTracking {
                for item in list.rankedItems { _ = (item.id, item.title, item.position, item.note) }
            } onChange: { fired.store(true, ordering: .relaxed) }
            let ids = list.rankedItems.map(\.id)
            try change()
            print("PROBE \(name): invalidated=\(fired.load(ordering: .relaxed)) sameIDs=\(ids == list.rankedItems.map(\.id))")
        }
        print("PROBE autosave=\(context.autosaveEnabled)")
        try probe("nothing") {}
        try probe("add") { list.addItem(title: "Dune") }
        try probe("save after add") { try context.save() }
        try probe("add two") { list.addItem(title: "Neuromancer"); list.addItem(title: "Hyperion") }
        try probe("save after add two") { try context.save() }
        try probe("save with no changes") { try context.save() }
        try probe("move") { list.moveItems(from: IndexSet(integer: 2), to: 0) }
        try probe("save after move") { try context.save() }
    }
}
