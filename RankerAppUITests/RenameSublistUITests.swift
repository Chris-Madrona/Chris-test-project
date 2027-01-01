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
        app.addSublist("Fantasy")
        XCTAssertTrue(app.alerts.firstMatch.waitForNonExistence(timeout: 30))

        swipe("Fantasy", in: app)
        let rename = app.buttons["Rename"]
        XCTAssertTrue(rename.waitForExistence(timeout: 30))
        capture("14-rename-action")
        rename.tap()

        let alert = app.alerts["Rename Sublist"]
        let field = alert.textFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 30))
        XCTAssertEqual(waitForTyping(of: "Fantasy") { field.value as? String }, "Fantasy",
                       "The prompt should start with the current name")
        capture("15-rename-prompt")

        // Clear the field first, because `enter` expects an empty one. Tapping past the end of the text
        // puts the cursor after it.
        field.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.5)).tap()
        field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: "Fantasy".count))
        field.enter("Fantasy Classics")
        capture("16-new-name")
        alert.buttons["Save"].tap()

        XCTAssertTrue(alert.waitForNonExistence(timeout: 30))
        XCTAssertTrue(app.staticTexts["Fantasy Classics"].waitForExistence(timeout: 30))
        capture("17-renamed")

        app.staticTexts["Fantasy Classics"].tap()
        XCTAssertTrue(app.navigationBars["Fantasy Classics"].waitForExistence(timeout: 30))
        capture("18-renamed-list")
    }

    /// Drags far enough to show the row's actions, but not so far that it triggers one.
    private func swipe(_ title: String, in app: XCUIApplication) {
        let cell = app.cells.containing(.staticText, identifier: title).firstMatch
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
