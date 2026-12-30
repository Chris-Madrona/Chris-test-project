import XCTest

/// Renames a sublist from the category screen, then opens it to see the new name there too.
///
/// Each query can take many seconds on CI, so this checks only what the demo needs.
@MainActor
final class RenameSublistUITests: XCTestCase {
    func testRenamingASublist() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["--ui-testing", "--reset-store"]
        app.launch()

        XCTAssertTrue(app.staticTexts["Books"].waitForExistence(timeout: 60))
        app.staticTexts["Books"].tap()
        addSublist("Fantasy", in: app)

        swipe("Fantasy", in: app)
        let rename = app.buttons["Rename"]
        XCTAssertTrue(rename.waitForExistence(timeout: 30))
        capture("14-rename-action")
        rename.tap()

        // The prompt starts with the current name, so add to the end of it.
        let alert = app.alerts["Rename Sublist"]
        let field = alert.textFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 30))
        waitForText("Fantasy", in: field)
        capture("15-rename-prompt")
        // Tapping past the end of the text puts the cursor after it.
        field.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.5)).tap()
        field.typeText(" Classics")
        waitForText("Fantasy Classics", in: field)
        capture("16-new-name")
        alert.buttons["Save"].tap()

        XCTAssertTrue(alert.waitForNonExistence(timeout: 30))
        XCTAssertTrue(row("Fantasy Classics", in: app).waitForExistence(timeout: 30))
        capture("17-renamed")

        row("Fantasy Classics", in: app).tap()
        XCTAssertTrue(app.navigationBars["Fantasy Classics"].waitForExistence(timeout: 30))
        capture("18-renamed-list")
    }

    private func addSublist(_ title: String, in app: XCUIApplication) {
        let newSublist = app.buttons["New Sublist"]
        XCTAssertTrue(newSublist.waitForExistence(timeout: 30))
        newSublist.tap()
        let field = app.alerts.textFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 30))
        field.tap()
        field.typeText(title)
        waitForText(title, in: field)
        app.alerts.buttons["Create"].tap()
        XCTAssertTrue(field.waitForNonExistence(timeout: 30))
        XCTAssertTrue(row(title, in: app).waitForExistence(timeout: 30))
    }

    /// Waits for the field to hold exactly this text. On CI, typed text can arrive many seconds late.
    private func waitForText(_ text: String, in field: XCUIElement, line: UInt = #line) {
        let arrived = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value == %@", text), object: field)
        let result = XCTWaiter().wait(for: [arrived], timeout: 90)
        XCTAssertEqual(result, .completed, "The field should hold “\(text)”", line: line)
    }

    private func row(_ title: String, in app: XCUIApplication) -> XCUIElement {
        app.cells.containing(.staticText, identifier: title).firstMatch
    }

    /// Drags far enough to show the row's actions, but not so far that it triggers one.
    private func swipe(_ title: String, in app: XCUIApplication) {
        let cell = row(title, in: app)
        let start = cell.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.5))
        let end = cell.coordinate(withNormalizedOffset: CGVector(dx: 0.55, dy: 0.5))
        start.press(forDuration: 0.05, thenDragTo: end, withVelocity: .slow, thenHoldForDuration: 0.2)
    }

    private func capture(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
