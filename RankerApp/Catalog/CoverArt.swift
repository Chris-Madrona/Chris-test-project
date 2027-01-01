import Foundation

/// What to show for a movie's cover.
nonisolated enum CoverArt: Equatable {
    case image(URL)
    /// Drawn in code for the sample movies, so the app contains no real posters. `hue` is from 0 to 1.
    case drawing(hue: Double)
    case missing

    /// Asks for an image at least `pixelWidth` wide, if there is one.
    init(source: String, path: String?, pixelWidth: Double) {
        switch (source, path) {
        case (SampleCatalogSource.name, let path?):
            let sum = path.unicodeScalars.reduce(0) { $0 + Int($1.value) }
            self = .drawing(hue: Double(sum % 10) / 10)
        case (TMDBSource.name, let path?):
            self = TMDBSource.coverURL(path, pixelWidth: pixelWidth).map(CoverArt.image) ?? .missing
        default:
            self = .missing
        }
    }
}
