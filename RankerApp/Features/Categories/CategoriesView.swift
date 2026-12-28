import SwiftData
import SwiftUI

struct CategoriesView: View {
    @Query(sort: \RankCategory.position) private var categories: [RankCategory]

    var body: some View {
        NavigationStack {
            List(categories) { category in
                NavigationLink(value: category) {
                    Label(category.name, systemImage: category.symbolName)
                }
            }
            .navigationTitle("Categories")
            .navigationDestination(for: RankCategory.self) { CategoryDetailView(category: $0) }
            .navigationDestination(for: RankList.self) { RankListView(list: $0) }
        }
    }
}

#if DEBUG
#Preview {
    CategoriesView()
        .modelContainer(PreviewData.container)
}
#endif
