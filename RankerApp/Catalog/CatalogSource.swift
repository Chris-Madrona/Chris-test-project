/// A place to look up real things to rank, such as TMDB for movies.
nonisolated protocol CatalogSource: Sendable {
    /// The best matches, in the source's own order. Blank text finds nothing.
    func search(_ text: String) async throws -> [CatalogResult]
    func details(for sourceID: String) async throws -> CatalogDetails
}

/// What a source knows about one movie beyond its search result.
nonisolated struct CatalogDetails: Hashable, Sendable {
    let result: CatalogResult
    let runtimeMinutes: Int?
    let genres: [String]
    /// Some movies have more than one.
    let directors: [String]
}

/// Why a lookup failed. These carry no request or response, so they can't reveal the token.
/// A canceled lookup throws `CancellationError` instead.
nonisolated enum CatalogError: Error {
    /// This build has no token.
    case unavailable
    /// No answer arrived, usually because there's no connection.
    case offline
    case invalidToken
    case tooManyRequests
    case serverError
    /// An answer the app doesn't understand, or an ID the source doesn't have.
    case unexpectedResponse
}
