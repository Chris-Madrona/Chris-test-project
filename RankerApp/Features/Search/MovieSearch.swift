import Foundation
import Observation

/// Searches as someone types. Changing the text cancels the search before it, and a canceled search
/// never changes what's shown, so older results can't replace newer ones.
@Observable
final class MovieSearch: Identifiable {
    nonisolated enum Outcome: Equatable {
        case nothingYet
        /// Never empty, and in the source's own order.
        case movies([CatalogResult])
        case problem(Problem)
    }

    nonisolated enum Problem: Equatable, CaseIterable {
        case noMatches
        case offline
        /// This build has no working token, which the person using the app can't fix.
        case unavailable
        case failed
    }

    static let minimumLength = 2

    var text = "" {
        didSet {
            if text.nonBlank != oldValue.nonBlank { start() }
        }
    }
    private(set) var outcome = Outcome.nothingYet
    private(set) var isSearching = false

    let source: any CatalogSource
    /// The latest search, so tests can wait for it.
    @ObservationIgnored private(set) var task: Task<Void, Never>?
    @ObservationIgnored private let waitForTyping: @Sendable () async throws -> Void

    init(
        source: any CatalogSource,
        waitForTyping: @escaping @Sendable () async throws -> Void = { try await Task.sleep(for: .milliseconds(300)) }
    ) {
        self.source = source
        self.waitForTyping = waitForTyping
    }

    /// Returns nil when this category's items are only typed in. UI tests always get the sample movies.
    convenience init?(for category: RankCategory?, mode: AppStore.Mode = .current) {
        guard category?.catalog == TMDBSource.name else { return nil }
        self.init(source: mode == .standard ? TMDBSource() : SampleCatalogSource())
    }

    func retry() {
        start()
    }

    private func start() {
        task?.cancel()
        guard let query = text.nonBlank, query.count >= Self.minimumLength else {
            task = nil
            isSearching = false
            outcome = .nothingYet
            return
        }
        // Movies stay until newer ones arrive, so the list doesn't flash on every letter.
        if case .problem = outcome { outcome = .nothingYet }
        isSearching = true
        task = Task {
            let found: Outcome
            do {
                try await waitForTyping()
                try Task.checkCancellation()
                let movies = try await source.search(query)
                found = movies.isEmpty ? .problem(.noMatches) : .movies(movies)
            } catch {
                found = .problem(Problem(error))
            }
            guard !Task.isCancelled else { return }
            outcome = found
            isSearching = false
        }
    }
}

nonisolated extension MovieSearch.Problem {
    init(_ error: any Error) {
        switch error as? CatalogError {
        case .offline: self = .offline
        case .unavailable, .invalidToken: self = .unavailable
        default: self = .failed
        }
    }

    var title: String {
        switch self {
        case .noMatches: "No movies found"
        case .offline: "Can’t connect"
        case .unavailable: "Movie search isn’t available"
        case .failed: "Something went wrong"
        }
    }

    var message: String {
        switch self {
        case .noMatches: "Check the spelling, or add it yourself."
        case .offline: "Check your internet connection and try again, or add it yourself."
        case .unavailable: "This version of the app can’t look up movies. You can still add them yourself."
        case .failed: "Try again in a moment, or add it yourself."
        }
    }

    var symbolName: String {
        switch self {
        case .noMatches: "magnifyingglass"
        case .offline: "wifi.slash"
        case .unavailable: "film"
        case .failed: "exclamationmark.triangle"
        }
    }

    var canRetry: Bool {
        self == .offline || self == .failed
    }
}
