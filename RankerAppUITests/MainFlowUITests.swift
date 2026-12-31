import XCTest

/// Walks the core flow and saves the screenshots shown on each PR. `ReorderUITests` covers dragging.
@MainActor
final class MainFlowUITests: XCTestCase {
    func testCreateRankAndRelaunch() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["--ui-testing", "--reset-store"]
        app.launch()

        XCTAssertTrue(app.staticTexts["Books"].waitForExistence(timeout: 60))
        capture("01-categories")

        app.staticTexts["Books"].tap()
        app.addSublist("Sci-fi")
        capture("02-category")

        app.staticTexts["Sci-fi"].tap()
        for title in ["Dune", "Neuromancer", "Hyperion"] { app.addItem(title) }
        app.assertRanking(["Dune", "Neuromancer", "Hyperion"])
        capture("03-ranked-list")

        app.relaunchKeepingData()
        app.staticTexts["Books"].tap()
        app.staticTexts["Sci-fi"].tap()
        app.assertRanking(["Dune", "Neuromancer", "Hyperion"])
        capture("04-after-relaunch")
    }

    private func capture(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
