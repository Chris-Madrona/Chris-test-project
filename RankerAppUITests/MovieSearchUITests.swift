import XCTest

/// Searches for a movie and adds two of the results, using the sample movies.
///
/// Each query can take many seconds on CI, so this checks only what the demo needs.
@MainActor
final class MovieSearchUITests: XCTestCase {
    func testSearchingForMoviesAndAddingTwo() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["--ui-testing", "--reset-store"]
        app.launch()

        XCTAssertTrue(app.staticTexts["Movies"].waitForExistence(timeout: 60))
        app.staticTexts["Movies"].tap()
        XCTAssertTrue(app.staticTexts["All Movies"].waitForExistence(timeout: 30))
        app.staticTexts["All Movies"].tap()
        XCTAssertTrue(app.buttons["Add Item"].waitForExistence(timeout: 30))
        app.buttons["Add Item"].tap()

        let field = app.searchFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 30))
        // Only gives the keyboard time to open. It stays hidden on a Mac set to type with its own keyboard.
        _ = app.keyboards.firstMatch.waitForExistence(timeout: 30)
        capture("26-movie-search")

        // Typing without tapping the field only works if search opened ready for it.
        field.enter("dark", tappingFirst: false)
        let first = app.buttons["The Dark Knight, 2008"]
        let second = app.buttons["The Dark Knight Rises, 2012"]
        XCTAssertTrue(first.waitForExistence(timeout: 60))
        XCTAssertTrue(app.buttons["Add “dark” yourself"].exists)
        capture("27-movie-results")

        add(first)
        capture("28-first-movie-added")
        add(second)
        capture("29-second-movie-added")

        app.buttons["Done"].tap()
        XCTAssertTrue(field.waitForNonExistence(timeout: 30))
        app.assertRanking(["The Dark Knight", "The Dark Knight Rises"])
        capture("30-movies-in-list")
    }

    private func add(_ movie: XCUIElement) {
        movie.tap()
        let added = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value == %@", "Added"), object: movie)
        XCTAssertEqual(XCTWaiter().wait(for: [added], timeout: 60), .completed, "The movie should be marked as added")
    }

    private func capture(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
