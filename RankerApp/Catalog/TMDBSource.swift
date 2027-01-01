import Foundation

/// Finds movies in The Movie Database. See https://developer.themoviedb.org/docs.
nonisolated struct TMDBSource: CatalogSource {
    typealias Send = @Sendable (URLRequest) async throws -> (Data, URLResponse)

    static let name = "tmdb"
    /// The key in `Config/Info.plist`.
    static let tokenKey = "TMDBReadAccessToken"
    /// Keeps nothing on disk, because a disk cache would store the token and what people searched for.
    static let session = URLSession(configuration: .ephemeral)

    private let token: String?
    private let send: Send

    /// The source for this build, using the token it was built with, if any.
    init() {
        self.init(token: Bundle.main.object(forInfoDictionaryKey: Self.tokenKey) as? String)
    }

    init(token: String?, send: @escaping Send = { try await TMDBSource.session.data(for: $0) }) {
        self.token = token?.nonBlank
        self.send = send
    }

    func search(_ text: String) async throws -> [CatalogResult] {
        guard let query = text.nonBlank else { return [] }
        let page: SearchPage = try await get("search/movie", [
            URLQueryItem(name: "query", value: query),
            URLQueryItem(name: "include_adult", value: "false"),
        ])
        return page.results.map(\.result)
    }

    func details(for sourceID: String) async throws -> CatalogDetails {
        let movie: Movie = try await get("movie/\(sourceID)", [
            URLQueryItem(name: "append_to_response", value: "credits"),
        ])
        return movie.details
    }

    /// The address of the smallest cover that is at least `pixelWidth` wide, or of the largest one.
    static func coverURL(_ path: String, pixelWidth: Double) -> URL? {
        let widths = [92, 154, 185, 342, 500, 780]
        let width = widths.first { Double($0) >= pixelWidth } ?? 780
        return URL(string: "https://image.tmdb.org/t/p/w\(width)\(path)")
    }

    private func get<Response: Decodable>(_ path: String, _ query: [URLQueryItem]) async throws -> Response {
        guard let token else { throw CatalogError.unavailable }
        guard var url = URLComponents(string: "https://api.themoviedb.org/3/\(path)") else {
            throw CatalogError.unexpectedResponse
        }
        url.queryItems = query
        // URLComponents leaves "+" alone, but servers read it as a space.
        url.percentEncodedQuery = url.percentEncodedQuery?.replacingOccurrences(of: "+", with: "%2B")
        guard let address = url.url else { throw CatalogError.unexpectedResponse }
        var request = URLRequest(url: address)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Accept")

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await send(request)
        } catch {
            if Task.isCancelled || (error as? URLError)?.code == .cancelled { throw CancellationError() }
            throw CatalogError.offline
        }
        switch (response as? HTTPURLResponse)?.statusCode {
        case 200: break
        case 401: throw CatalogError.invalidToken
        case 429: throw CatalogError.tooManyRequests
        case let status? where status >= 500: throw CatalogError.serverError
        default: throw CatalogError.unexpectedResponse
        }
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        guard let decoded = try? decoder.decode(Response.self, from: data) else {
            throw CatalogError.unexpectedResponse
        }
        return decoded
    }
}

private nonisolated struct SearchPage: Decodable {
    let results: [Movie]
}

/// A movie as TMDB describes it. Search results leave out the runtime, genres and credits.
/// TMDB sends an empty string for an unknown date or summary, and 0 for an unknown runtime.
private nonisolated struct Movie: Decodable {
    let id: Int
    let title: String
    let releaseDate: String?
    let overview: String?
    let posterPath: String?
    let runtime: Int?
    let genres: [Genre]?
    let credits: Credits?

    var result: CatalogResult {
        CatalogResult(
            source: TMDBSource.name,
            sourceID: String(id),
            title: title,
            year: releaseDate.flatMap { Int($0.prefix(4)) },
            summary: overview?.nonBlank,
            coverPath: posterPath?.nonBlank
        )
    }

    var details: CatalogDetails {
        CatalogDetails(
            result: result,
            runtimeMinutes: runtime.flatMap { $0 > 0 ? $0 : nil },
            genres: (genres ?? []).map(\.name),
            directors: (credits?.crew ?? []).filter { $0.job == "Director" }.map(\.name)
        )
    }
}

private nonisolated struct Genre: Decodable {
    let name: String
}

private nonisolated struct Credits: Decodable {
    let crew: [CrewMember]
}

private nonisolated struct CrewMember: Decodable {
    let name: String
    let job: String?
}
