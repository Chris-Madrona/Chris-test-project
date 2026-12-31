import Foundation

/// A few movies built into the app, for previews and UI tests. It needs no token or connection.
nonisolated struct SampleCatalogSource: CatalogSource {
    static let name = "sample"

    func search(_ text: String) async throws -> [CatalogResult] {
        guard let query = text.nonBlank else { return [] }
        return Self.movies.map(\.result).filter { $0.title.localizedStandardContains(query) }
    }

    func details(for sourceID: String) async throws -> CatalogDetails {
        guard let movie = Self.movies.first(where: { $0.result.sourceID == sourceID }) else {
            throw CatalogError.unexpectedResponse
        }
        return movie
    }

    private static let movies = [
        movie(1, "The Dark Knight", 2008, "Batman faces the Joker, who wants to see Gotham burn.",
              152, ["Action", "Crime"], ["Christopher Nolan"]),
        movie(2, "The Dark Knight Rises", 2012, "Batman comes back to save Gotham from Bane.",
              165, ["Action", "Crime"], ["Christopher Nolan"]),
        movie(3, "Dark City", 1998, "A man with no memory looks for the truth about his city.",
              100, ["Mystery", "Science Fiction"], ["Alex Proyas"]),
        movie(4, "Spirited Away", 2001, "A girl works in a bathhouse for spirits to free her parents.",
              125, ["Animation", "Fantasy"], ["Hayao Miyazaki"]),
        movie(5, "The Matrix", 1999, "A hacker learns that his world is a simulation.",
              136, ["Action", "Science Fiction"], ["Lana Wachowski", "Lilly Wachowski"]),
        // Real catalogs have gaps too.
        CatalogDetails(
            result: CatalogResult(source: name, sourceID: "6", title: "Dark Untitled Project",
                                  year: nil, summary: nil, coverPath: nil),
            runtimeMinutes: nil, genres: [], directors: []
        ),
    ]

    private static func movie(
        _ id: Int, _ title: String, _ year: Int, _ summary: String,
        _ runtime: Int, _ genres: [String], _ directors: [String]
    ) -> CatalogDetails {
        CatalogDetails(
            result: CatalogResult(source: name, sourceID: String(id), title: title,
                                  year: year, summary: summary, coverPath: "/sample-\(id).jpg"),
            runtimeMinutes: runtime, genres: genres, directors: directors
        )
    }
}
