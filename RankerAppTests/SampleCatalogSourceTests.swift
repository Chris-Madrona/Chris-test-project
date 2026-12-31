import Testing
@testable import RankerApp

struct SampleCatalogSourceTests {
    private let source = SampleCatalogSource()

    @Test func findsMoviesByPartOfTheTitle() async throws {
        let results = try await source.search("dark kn")
        #expect(results.map(\.title) == ["The Dark Knight", "The Dark Knight Rises"])
        #expect(try await source.search(" ").isEmpty)
        #expect(try await source.search("zzz").isEmpty)
    }

    @Test func everyResultHasDetails() async throws {
        let results = try await source.search("a")
        #expect(!results.isEmpty)
        for result in results {
            #expect(try await source.details(for: result.sourceID).result == result)
        }
    }

    @Test func unknownMovieIsAnError() async {
        await #expect(throws: CatalogError.unexpectedResponse) { try await source.details(for: "none") }
    }
}
