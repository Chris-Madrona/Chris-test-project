import CoreTransferable
import SwiftData
import SwiftUI
import UniformTypeIdentifiers

/// A picture of a ranking. It's drawn only when the share sheet asks for it.
nonisolated struct RankingImage: Transferable {
    let ranking: SharedRanking
    let colorScheme: ColorScheme

    enum RenderingError: Error {
        case noImage
    }

    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .png) { try await $0.pngData() }
            .suggestedFileName("Ranking.png")
    }

    @MainActor
    private func pngData() throws -> Data {
        // The renderer doesn't know the app's appearance, so pass it in.
        let renderer = ImageRenderer(content: RankingCard(ranking: ranking).environment(\.colorScheme, colorScheme))
        renderer.scale = 3
        renderer.isOpaque = true
        guard let data = renderer.uiImage?.pngData() else { throw RenderingError.noImage }
        return data
    }
}

private struct RankingCard: View {
    let ranking: SharedRanking

    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(ranking.title)
                .font(.title.bold())
                .padding(.bottom, 4)
            ForEach(Array(ranking.imageItems.enumerated()), id: \.offset) { index, title in
                HStack(alignment: .firstTextBaseline, spacing: 12) {
                    Text(index + 1, format: .number)
                        .font(.headline.monospacedDigit())
                        .foregroundStyle(.secondary)
                        .frame(minWidth: 28, alignment: .trailing)
                    Text(title)
                }
            }
            if ranking.imageOverflow > 0 {
                Text("and \(ranking.imageOverflow) more")
                    .foregroundStyle(.secondary)
                    .padding(.leading, 40)
            }
        }
        // Keeps very long titles from making an image too tall to draw.
        .lineLimit(3)
        .padding(24)
        .frame(width: 390, alignment: .leading)
        .background(colorScheme == .dark ? Color.black : Color.white)
    }
}

#if DEBUG
private let previewRanking: SharedRanking? = {
    let list = RankList(title: "Sci-fi", isMain: false)
    PreviewData.container.mainContext.insert(list)
    for number in 1...30 { list.addItem(title: "Book \(number)") }
    return SharedRanking(list)
}()

#Preview("Light") {
    if let previewRanking {
        RankingCard(ranking: previewRanking).environment(\.colorScheme, .light)
    }
}

#Preview("Dark") {
    if let previewRanking {
        RankingCard(ranking: previewRanking).environment(\.colorScheme, .dark)
    }
}
#endif
