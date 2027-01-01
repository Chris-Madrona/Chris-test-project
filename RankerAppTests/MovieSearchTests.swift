import SwiftData
import Testing
@testable import RankerApp

@MainActor
struct MovieSearchTests {
    nonisolated fileprivate static func movie(_ title: String) -> CatalogResult {
        CatalogResult(source: "tmdb", sourceID: title, title: title, year: nil, summary: nil, coverPath: nil)
    }

    /// A search that doesn't wait for typing to stop.
    private func search(_ source: any CatalogSource) -> MovieSearch {
        MovieSearch(source: source, waitForTyping: {})
    }

    @Test func showsMoviesInTheSourcesOrder() async {
        let movies = ["Zodiac", "Alien", "Memento"].map(Self.movie)
        let search = search(InstantSource { _ in movies })
        search.text = "a movie"
        #expect(search.isSearching)
        await search.task?.value
        #expect(search.outcome == .movies(movies))
        #expect(!search.isSearching)
    }

    @Test(arguments: ["", "d", " d ", "   "])
    func shortTextSearchesForNothing(text: String) async {
        let source = InstantSource { _ in [Self.movie("Dark City")] }
        let search = search(source)
        search.text = text
        #expect(search.task == nil)
        #expect(search.outcome == .nothingYet)
        #expect(!search.isSearching)
        #expect(await source.requests.isEmpty)
    }

    @Test func twoCharactersAreEnough() async {
        let source = InstantSource { _ in [Self.movie("Up")] }
        let search = search(source)
        search.text = " up "
        await search.task?.value
        #expect(await source.requests == ["up"])
        #expect(search.outcome == .movies([Self.movie("Up")]))
    }

    @Test func waitsForTypingToStopBeforeSearching() async {
        let source = InstantSource { _ in [] }
        await confirmation { waited in
            let search = MovieSearch(source: source) {
                #expect(await source.requests.isEmpty)
                waited()
            }
            search.text = "dark"
            await search.task?.value
        }
        #expect(await source.requests == ["dark"])
    }

    @Test func typingMoreReplacesTheSearchThatWasWaiting() async {
        let source = InstantSource { [Self.movie($0)] }
        let search = search(source)
        var tasks: [Task<Void, Never>?] = []
        for text in ["da", "dar", "dark", "dark "] {
            search.text = text
            tasks.append(search.task)
        }
        for task in tasks { await task?.value }
        #expect(await source.requests == ["dark"])
        #expect(search.outcome == .movies([Self.movie("dark")]))
    }

    /// The older answer arrives last, as movies or as an error.
    @Test(arguments: [Result<[CatalogResult], CatalogError>.success([MovieSearchTests.movie("Old")]), .failure(.offline)])
    func anOlderAnswerNeverReplacesANewerOne(oldAnswer: Result<[CatalogResult], CatalogError>) async {
        let source = HeldSource()
        let search = search(source)
        search.text = "dark"
        let older = search.task
        await source.waitForRequest("dark")
        search.text = "dark kn"
        let newer = search.task
        await source.waitForRequest("dark kn")
        #expect(older?.isCancelled == true)

        await source.answer("dark kn", with: .success([Self.movie("New")]))
        await newer?.value
        await source.answer("dark", with: oldAnswer)
        await older?.value
        #expect(search.outcome == .movies([Self.movie("New")]))
        #expect(!search.isSearching)
    }

    @Test func anOlderAnswerIsIgnoredWhileTheNewerSearchRuns() async {
        let source = HeldSource()
        let search = search(source)
        search.text = "dark"
        let older = search.task
        await source.waitForRequest("dark")
        search.text = "dark kn"
        await source.waitForRequest("dark kn")

        await source.answer("dark", with: .success([Self.movie("Old")]))
        await older?.value
        #expect(search.outcome == .nothingYet)
        #expect(search.isSearching)

        await source.answer("dark kn", with: .success([Self.movie("New")]))
        await search.task?.value
        #expect(search.outcome == .movies([Self.movie("New")]))
    }

    @Test func clearingTheTextDropsTheSearch() async {
        let source = HeldSource()
        let search = search(source)
        search.text = "dark"
        let older = search.task
        await source.waitForRequest("dark")
        search.text = ""
        #expect(!search.isSearching)
        await source.answer("dark", with: .success([Self.movie("Old")]))
        await older?.value
        #expect(search.outcome == .nothingYet)
    }

    @Test(arguments: [
        (CatalogError.offline, MovieSearch.Problem.offline),
        (.unavailable, .unavailable),
        (.invalidToken, .unavailable),
        (.tooManyRequests, .failed),
        (.serverError, .failed),
        (.unexpectedResponse, .failed),
    ])
    func eachErrorShowsItsProblem(error: CatalogError, problem: MovieSearch.Problem) async {
        let search = search(InstantSource { _ in throw error })
        search.text = "dark"
        await search.task?.value
        #expect(search.outcome == .problem(problem))
        #expect(!search.isSearching)
    }

    @Test func noMatchesIsAProblemToo() async {
        let search = search(InstantSource { _ in [] })
        search.text = "zzz"
        await search.task?.value
        #expect(search.outcome == .problem(.noMatches))
    }

    @Test func everyProblemHasItsOwnMessageThatOffersAddingByHand() {
        let problems = MovieSearch.Problem.allCases
        #expect(Set(problems.map(\.title)).count == problems.count)
        for problem in problems { #expect(problem.message.contains("yourself")) }
        #expect(problems.filter(\.canRetry) == [.offline, .failed])
    }

    @Test func tryingAgainSearchesForTheSameText() async {
        let source = HeldSource()
        let search = search(source)
        search.text = "dark"
        await source.waitForRequest("dark")
        await source.answer("dark", with: .failure(.offline))
        await search.task?.value
        #expect(search.outcome == .problem(.offline))

        search.retry()
        #expect(search.outcome == .nothingYet)
        #expect(search.isSearching)
        await source.waitForRequest("dark")
        await source.answer("dark", with: .success([Self.movie("Dark City")]))
        await search.task?.value
        #expect(search.outcome == .movies([Self.movie("Dark City")]))
    }

    @Test(arguments: [("Movies", true), ("Books", false), ("Food", false), ("Destinations", false)])
    func onlyMoviesCanBeSearched(name: String, isSearchable: Bool) throws {
        let container = try AppStore.makeContainer(for: .inMemory)
        defer { withExtendedLifetime(container) {} }
        try CategorySeeder.seedIfNeeded(in: container.mainContext)
        let categories = try container.mainContext.fetch(FetchDescriptor<RankCategory>())
        let category = try #require(categories.first { $0.name == name })
        #expect((MovieSearch(for: category, mode: .standard)?.source is TMDBSource) == isSearchable)
        for reset in [true, false] {
            let testSource = MovieSearch(for: category, mode: .uiTest(reset: reset))?.source
            #expect((testSource is SampleCatalogSource) == isSearchable)
        }
        #expect(MovieSearch(for: nil)?.source == nil)
    }
}

/// Answers at once, and keeps what it was asked.
private actor InstantSource: CatalogSource {
    private(set) var requests: [String] = []
    private let answer: @Sendable (String) throws -> [CatalogResult]

    init(answer: @escaping @Sendable (String) throws -> [CatalogResult]) {
        self.answer = answer
    }

    func search(_ text: String) async throws -> [CatalogResult] {
        requests.append(text)
        return try answer(text)
    }

    func details(for sourceID: String) async throws -> CatalogDetails {
        throw CatalogError.unexpectedResponse
    }
}

/// Answers only when told to, even if the search was canceled, so tests control the order.
private actor HeldSource: CatalogSource {
    private var requests: [String: CheckedContinuation<[CatalogResult], any Error>] = [:]
    private var arrivals: [String: CheckedContinuation<Void, Never>] = [:]

    func search(_ text: String) async throws -> [CatalogResult] {
        try await withCheckedThrowingContinuation { request in
            requests[text] = request
            arrivals.removeValue(forKey: text)?.resume()
        }
    }

    func waitForRequest(_ text: String) async {
        guard requests[text] == nil else { return }
        await withCheckedContinuation { arrivals[text] = $0 }
    }

    func answer(_ text: String, with answer: Result<[CatalogResult], CatalogError>) {
        requests.removeValue(forKey: text)?.resume(with: answer)
    }

    func details(for sourceID: String) async throws -> CatalogDetails {
        throw CatalogError.unexpectedResponse
    }
}
