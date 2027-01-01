import Foundation
import Testing
@testable import RankerApp

struct CoverArtTests {
    @Test(arguments: [(44.0, 92), (132, 154), (154, 154), (360, 500), (2000, 780)] as [(Double, Int)])
    func asksForTheSmallestImageThatIsSharp(pixelWidth: Double, expected: Int) throws {
        let url = try #require(URL(string: "https://image.tmdb.org/t/p/w\(expected)/abc.jpg"))
        #expect(CoverArt(source: "tmdb", path: "/abc.jpg", pixelWidth: pixelWidth) == .image(url))
    }

    @Test func sampleCoversAreDrawnAndDiffer() {
        let first = CoverArt(source: "sample", path: "/sample-1.jpg", pixelWidth: 132)
        let second = CoverArt(source: "sample", path: "/sample-2.jpg", pixelWidth: 132)
        for cover in [first, second] {
            guard case .drawing(let hue) = cover else {
                Issue.record("Sample covers must never load from the network")
                continue
            }
            #expect((0...1).contains(hue))
        }
        #expect(first != second)
    }

    @Test(arguments: [("tmdb", nil), ("sample", nil), ("other", "/abc.jpg")] as [(String, String?)])
    func withoutACoverItIsMissing(source: String, path: String?) {
        #expect(CoverArt(source: source, path: path, pixelWidth: 132) == .missing)
    }
}
