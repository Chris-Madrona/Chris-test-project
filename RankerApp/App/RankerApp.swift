import SwiftData
import SwiftUI

@main
struct RankerApp: App {
    private let container: ModelContainer

    init() {
        do {
            container = try AppStore.makeContainer(for: .current)
            try CategorySeeder.seedIfNeeded(in: container.mainContext)
        } catch {
            // Without a store the app has nothing to show, and continuing could hide data loss.
            fatalError("Could not open the data store: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            CategoriesView()
        }
        .modelContainer(container)
    }
}
