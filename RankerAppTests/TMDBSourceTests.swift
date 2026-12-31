import Foundation
import Testing
@testable import RankerApp

struct TMDBSourceTests {
    /// A source whose network always gives this answer. `check` sees each request.
    private func source(
        status: Int = 200, _ json: String, check: @escaping @Sendable (URLRequest) -> Void = { _ in }
    ) -> TMDBSource {
        TMDBSource(token: "test-token") { request in
            check(request)
            let url = try #require(request.url)
            let response = try #require(
                HTTPURLResponse(url: url, statusCode: status, httpVersion: nil, headerFields: nil)
            )
            return (Data(json.utf8), response)
        }
    }

    @Test func searchKeepsOrderAndHandlesMissingValues() async throws {
        let results = try await source(TMDBExamples.search).search("dark")
        #expect(results == [
            CatalogResult(source: "tmdb", sourceID: "155", title: "The Dark Knight", year: 2008,
                          summary: "Batman raises the stakes in his war on crime.",
                          coverPath: "/dark-knight.jpg"),
            CatalogResult(source: "tmdb", sourceID: "2", title: "Dark Blank", year: nil, summary: nil, coverPath: nil),
            CatalogResult(source: "tmdb", sourceID: "3", title: "Dark Bare", year: nil, summary: nil, coverPath: nil),
        ])
    }

    @Test func searchSendsTheTextAndToken() async throws {
        try await confirmation { sent in
            _ = try await source(TMDBExamples.search) { request in
                #expect(request.url?.absoluteString
                    == "https://api.themoviedb.org/3/search/movie?query=Romeo%20%2B%20Am%C3%A9lie%20%26%20co&include_adult=false")
                #expect(request.value(forHTTPHeaderField: "Authorization") == "Bearer test-token")
                sent()
            }.search("  Romeo + Amélie & co ")
        }
    }

    @Test func blankSearchSendsNothing() async throws {
        try await confirmation(expectedCount: 0) { sent in
            let results = try await source(TMDBExamples.search) { _ in sent() }.search("  ")
            #expect(results.isEmpty)
        }
    }

    @Test func detailsAddRuntimeGenresAndDirectors() async throws {
        try await confirmation { sent in
            let details = try await source(TMDBExamples.details) { request in
                #expect(request.url?.absoluteString
                    == "https://api.themoviedb.org/3/movie/603?append_to_response=credits")
                sent()
            }.details(for: "603")
            #expect(details == CatalogDetails(
                result: CatalogResult(source: "tmdb", sourceID: "603", title: "The Matrix", year: 1999,
                                      summary: "A hacker learns the truth about his world.",
                                      coverPath: "/matrix.jpg"),
                runtimeMinutes: 136,
                genres: ["Action", "Science Fiction"],
                directors: ["Lana Wachowski", "Lilly Wachowski"]
            ))
        }
    }

    @Test func detailsHandleMissingValues() async throws {
        let details = try await source(TMDBExamples.detailsWithGaps).details(for: "2")
        #expect(details == CatalogDetails(
            result: CatalogResult(source: "tmdb", sourceID: "2", title: "Dark Blank",
                                  year: nil, summary: nil, coverPath: nil),
            runtimeMinutes: nil, genres: [], directors: []
        ))
    }

    @Test(arguments: [
        (401, CatalogError.invalidToken),
        (429, .tooManyRequests),
        (500, .serverError),
        (503, .serverError),
        (404, .unexpectedResponse),
    ])
    func eachFailureIsDistinct(status: Int, expected: CatalogError) async {
        let source = source(status: status, TMDBExamples.invalidKey)
        await #expect(throws: expected) { try await source.search("dark") }
        await #expect(throws: expected) { try await source.details(for: "155") }
    }

    @Test func unreadableAnswerIsReported() async {
        await #expect(throws: CatalogError.unexpectedResponse) { try await source("<html>").search("dark") }
    }

    @Test(arguments: [URLError.Code.notConnectedToInternet, .timedOut, .cannotFindHost])
    func noAnswerMeansOffline(code: URLError.Code) async {
        let source = TMDBSource(token: "test-token") { _ in throw URLError(code) }
        await #expect(throws: CatalogError.offline) { try await source.search("dark") }
    }

    @Test func cancelingIsNotReportedAsOffline() async {
        let source = TMDBSource(token: "test-token") { _ in throw URLError(.cancelled) }
        await #expect(throws: CancellationError.self) { try await source.search("dark") }
    }

    @Test(arguments: [nil, "", "  "])
    func withoutATokenTheSourceIsUnavailable(token: String?) async {
        let source = TMDBSource(token: token) { _ in
            Issue.record("Nothing should be sent without a token")
            throw URLError(.unknown)
        }
        await #expect(throws: CatalogError.unavailable) { try await source.search("dark") }
        await #expect(throws: CatalogError.unavailable) { try await source.details(for: "155") }
    }

    /// The token passes from a build setting to the app through this file, so the names must match.
    @Test func infoPlistPassesTheToken() throws {
        let file = URL(filePath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appending(path: "Config/Info.plist")
        let plist = try PropertyListDecoder().decode([String: String].self, from: Data(contentsOf: file))
        #expect(plist[TMDBSource.tokenKey] == "$(TMDB_READ_ACCESS_TOKEN)")
    }
}
