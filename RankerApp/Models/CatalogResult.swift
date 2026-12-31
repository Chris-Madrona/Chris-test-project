/// A movie, or another real thing, found by searching a catalog such as TMDB.
nonisolated struct CatalogResult: Hashable, Sendable {
    let source: String
    let sourceID: String
    let title: String
    let year: Int?
    let summary: String?
    let coverPath: String?
}
