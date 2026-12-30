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
        nameField.enter("Sci-fi")
        app.alerts.buttons["Create"].tap()
        XCTAssertTrue(app.staticTexts["Sci-fi"].waitForExistence(timeout: 15))
        capture("02-category")

        app.staticTexts["Sci-fi"].tap()
        for title in ["Dune", "Neuromancer", "Hyperion"] { add(title, in: app) }
        assertRanking(["Dune", "Neuromancer", "Hyperion"], in: app)
        capture("03-ranked-list")

        // Drop on the first row, since letting go outside the list cancels the move. Hold for a long time
        // at both ends: recordings from slow CI machines show nothing being drawn for seconds after the row
        // lifts, and a drag that finished in that time put the row back where it was (#10).
        let source = app.buttons["Rank 3, Hyperion"].coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        let target = app.buttons["Rank 1, Dune"].coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.4))
        source.press(forDuration: 8, thenDragTo: target, withVelocity: .slow, thenHoldForDuration: 8)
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
        field.enter(title)
        app.buttons["Save"].tap()
        XCTAssertTrue(field.waitForNonExistence(timeout: 15))
    }

    /// Waits for the list to hold exactly these items, in this order from top to bottom.
    private func assertRanking(_ titles: [String], in app: XCUIApplication, line: UInt = #line) {
        let expected = titles.enumerated().map { "Rank \($0.offset + 1), \($0.element)" }
        let deadline = Date.now.addingTimeInterval(60)
        var rows: [String] = []
        repeat {
            rows = rankedRows(in: app)
            if rows == expected { return }
            _ = XCTWaiter().wait(for: [XCTestExpectation(description: "Pause")], timeout: 1)
        } while Date.now < deadline
        XCTFail("Expected \(expected), but found \(rows)", line: line)
    }

    /// Reads the whole screen at once, because each query can take many seconds on CI.
    private func rankedRows(in app: XCUIApplication) -> [String] {
        guard let root = try? app.snapshot() else { return [] }
        var rows: [any XCUIElementSnapshot] = []
        var remaining: [any XCUIElementSnapshot] = [root]
        while let element = remaining.popLast() {
            remaining.append(contentsOf: element.children)
            if element.elementType == .button, element.label.hasPrefix("Rank ") { rows.append(element) }
        }
        return rows.sorted { $0.frame.minY < $1.frame.minY }.map(\.label)
    }

    private func capture(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
