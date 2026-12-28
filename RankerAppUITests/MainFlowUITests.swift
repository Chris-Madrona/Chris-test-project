import XCTest

/// Walks the core flow and saves the screenshots shown on each PR.
@MainActor
final class MainFlowUITests: XCTestCase {
    func testCreateRankReorderAndRelaunch() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["--ui-testing", "--reset-store"]
        app.launch()

        XCTAssertTrue(app.staticTexts["Books"].waitForExistence(timeout: 60))
        capture("01-categories")

        app.staticTexts["Books"].tap()
        app.buttons["New Sublist"].tap()
        let nameField = app.alerts.textFields.firstMatch
        XCTAssertTrue(nameField.waitForExistence(timeout: 15))
        nameField.tap()
        nameField.typeText("Sci-fi")
        app.alerts.buttons["Create"].tap()
        XCTAssertTrue(app.staticTexts["Sci-fi"].waitForExistence(timeout: 15))
        capture("02-category")

        app.staticTexts["Sci-fi"].tap()
        for title in ["Dune", "Neuromancer", "Hyperion"] { add(title, in: app) }
        assertRanking(["Dune", "Neuromancer", "Hyperion"], in: app)
        capture("03-ranked-list")

        // Drop on the first row, since letting go outside the list cancels the move. Hold there first:
        // slow CI machines need time to make room, and dropping early also cancels it.
        let source = app.buttons["Rank 3, Hyperion"].coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        let target = app.buttons["Rank 1, Dune"].coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.4))
        source.press(forDuration: 2, thenDragTo: target, withVelocity: .slow, thenHoldForDuration: 3)
        assertRanking(["Hyperion", "Dune", "Neuromancer"], in: app)
        capture("04-reordered")

        // SwiftData autosaves when the app leaves the foreground.
        XCUIDevice.shared.press(.home)
        XCTAssertTrue(app.wait(for: .runningBackground, timeout: 10) || app.state == .runningBackgroundSuspended)
        app.terminate()
        app.launchArguments = ["--ui-testing"]
        app.launch()
        XCTAssertTrue(app.staticTexts["Books"].waitForExistence(timeout: 60))
        app.staticTexts["Books"].tap()
        app.staticTexts["Sci-fi"].tap()
        assertRanking(["Hyperion", "Dune", "Neuromancer"], in: app)
        capture("05-after-relaunch")
    }

    private func add(_ title: String, in app: XCUIApplication) {
        app.buttons["Add Item"].tap()
        let field = app.textFields["Title"]
        XCTAssertTrue(field.waitForExistence(timeout: 15))
        field.tap()
        field.typeText(title)
        app.buttons["Save"].tap()
        XCTAssertTrue(field.waitForNonExistence(timeout: 15))
    }

    private func assertRanking(_ titles: [String], in app: XCUIApplication, line: UInt = #line) {
        for (index, title) in titles.enumerated() {
            let row = app.buttons["Rank \(index + 1), \(title)"]
            XCTAssertTrue(row.waitForExistence(timeout: 15), "\(title) should be ranked \(index + 1)", line: line)
        }
    }

    private func capture(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
