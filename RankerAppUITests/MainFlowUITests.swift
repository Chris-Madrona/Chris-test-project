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

        drag("Rank 3, Hyperion", onto: "Rank 1, Dune", in: app)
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

    /// Drags with the handle that Edit shows. On CI this sometimes leaves the order unchanged, as holding a
    /// row to lift it did, and the cause isn't known (#10). Don't retry it here: that could hide a real bug.
    private func drag(_ row: String, onto other: String, in app: XCUIApplication) {
        let start = app.buttons[row].frame
        let end = app.buttons[other].frame
        app.buttons["Edit"].tap()
        let done = app.buttons["Done"]
        XCTAssertTrue(done.waitForExistence(timeout: 30), "Edit should show the reorder handles")
        capture("03-ready-to-drag")

        // The handle appears at the trailing end of each row, and rows keep their height. Drop on the
        // other row, since letting go outside the list cancels the move.
        let corner = app.coordinate(withNormalizedOffset: .zero)
        let source = corner.withOffset(CGVector(dx: start.maxX - 12, dy: start.midY))
        let target = corner.withOffset(CGVector(dx: end.maxX - 12, dy: end.midY))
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
