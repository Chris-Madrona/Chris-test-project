import SwiftUI

/// A movie's cover at any width, always 2:3. Shows a film symbol if there isn't one or it can't load.
struct CoverView: View {
    let source: String
    let path: String?
    let width: CGFloat

    @Environment(\.displayScale) private var displayScale

    var body: some View {
        Rectangle()
            .fill(.quaternary)
            .overlay { art }
            .frame(width: width, height: width * 1.5)
            .clipShape(.rect(cornerRadius: width / 10))
            .accessibilityHidden(true)
    }

    @ViewBuilder private var art: some View {
        switch CoverArt(source: source, path: path, pixelWidth: width * displayScale) {
        case .image(let url):
            AsyncImage(url: url) { phase in
                switch phase {
                case .empty: Color.clear
                case .success(let image): image.resizable().scaledToFill()
                default: symbol
                }
            }
        case .drawing(let hue):
            LinearGradient(
                colors: [Color(hue: hue, saturation: 0.5, brightness: 0.9),
                         Color(hue: hue, saturation: 0.8, brightness: 0.4)],
                startPoint: .top, endPoint: .bottom
            )
            .overlay { Circle().fill(.white.opacity(0.4)).padding(width / 5) }
        case .missing:
            symbol
        }
    }

    private var symbol: some View {
        Image(systemName: "film")
            .font(.system(size: width * 0.4))
            .foregroundStyle(.secondary)
    }
}
