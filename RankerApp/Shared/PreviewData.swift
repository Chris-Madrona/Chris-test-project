#if DEBUG
import SwiftData

enum PreviewData {
    static let container: ModelContainer = {
        do {
            let container = try AppStore.makeContainer(for: .inMemory)
            try CategorySeeder.seedIfNeeded(in: container.mainContext)
            return container
        } catch {
            fatalError("Could not create preview data: \(error)")
        }
    }()
}
#endif
