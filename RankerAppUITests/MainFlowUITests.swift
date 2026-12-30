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

        moveBottomRowToTop(in: app)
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

    /// Drags with the handle that Edit shows. Holding a row to lift it also reorders, but on CI iOS often
    /// puts that row back without moving it, even after a long hold (#10).
    private func moveBottomRowToTop(in app: XCUIApplication) {
        app.buttons["Edit"].tap()
        let done = app.buttons["Done"]
        XCTAssertTrue(done.waitForExistence(timeout: 30), "Edit should show the reorder handles")
        capture("03-ready-to-drag")

        // The handle is just inside each row's trailing edge. Drop on the first row, since letting go
        // outside the list cancels the move.
        let handle = CGVector(dx: -28, dy: 0)
        let edge = CGVector(dx: 1, dy: 0.5)
        let source = app.cells.element(boundBy: 2).coordinate(withNormalizedOffset: edge).withOffset(handle)
        let target = app.cells.element(boundBy: 0).coordinate(withNormalizedOffset: edge).withOffset(handle)
        source.press(forDuration: 1, thenDragTo: target, withVelocity: .slow, thenHoldForDuration: 2)
        done.tap()
        XCTAssertTrue(app.buttons["Edit"].waitForExistence(timeout: 30))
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
