import XCTest

/// Shares a list as text, then as an image, and checks that each opens the share sheet.
///
/// Each query can take many seconds on CI, so this checks only what the demo needs.
@MainActor
final class ShareListUITests: XCTestCase {
    func testSharingAList() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["--ui-testing", "--reset-store"]
        app.launch()

        XCTAssertTrue(app.staticTexts["Books"].waitForExistence(timeout: 60))
        app.staticTexts["Books"].tap()
        XCTAssertTrue(app.staticTexts["All Books"].waitForExistence(timeout: 30))
        app.staticTexts["All Books"].tap()
        XCTAssertTrue(app.buttons["Add Item"].waitForExistence(timeout: 30))
        XCTAssertFalse(app.buttons["Share"].exists, "An empty list can't be shared")
        addItem("Dune", rank: 1, in: app)
        addItem("Hyperion", rank: 2, in: app)

        openShareMenu(in: app)
        capture("23-share-menu")
        app.buttons["Text"].tap()
        XCTAssertTrue(shareSheet(in: app).waitForExistence(timeout: 90), "Text should open the share sheet")
        capture("24-share-text")
        closeShareSheet(in: app)

        openShareMenu(in: app)
        app.buttons["Image"].tap()
        XCTAssertTrue(shareSheet(in: app).waitForExistence(timeout: 90), "Image should open the share sheet")
        capture("25-share-image")
    }

    private func addItem(_ title: String, rank: Int, in app: XCUIApplication) {
        app.buttons["Add Item"].tap()
        let field = app.textFields["Title"]
        XCTAssertTrue(field.waitForExistence(timeout: 30))
        field.tap()
        field.typeText(title)
        // On CI, typed text can arrive many seconds late.
        let arrived = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value == %@", title), object: field)
        XCTAssertEqual(XCTWaiter().wait(for: [arrived], timeout: 90), .completed, "The field should hold “\(title)”")
        app.buttons["Save"].tap()
        XCTAssertTrue(field.waitForNonExistence(timeout: 30))
        XCTAssertTrue(app.buttons["Rank \(rank), \(title)"].waitForExistence(timeout: 30))
    }

    private func openShareMenu(in app: XCUIApplication) {
        let share = app.buttons["Share"]
        XCTAssertTrue(share.waitForExistence(timeout: 30))
        share.tap()
        XCTAssertTrue(app.buttons["Text"].waitForExistence(timeout: 30))
        XCTAssertTrue(app.buttons["Image"].exists)
    }

    /// Something only the system's share sheet has: its list of apps and actions, or its Copy action.
    private func shareSheet(in app: XCUIApplication) -> XCUIElement {
        app.descendants(matching: .any)
            .matching(NSPredicate(format: "identifier == 'ActivityListView' OR label == 'Copy'"))
            .firstMatch
    }

    private func closeShareSheet(in app: XCUIApplication) {
        let close = app.buttons
            .matching(NSPredicate(format: "identifier == 'header.closeButton' OR label == 'Close'"))
            .firstMatch
        if close.waitForExistence(timeout: 15) {
            close.tap()
        } else {
            // Tapping above the sheet also closes it.
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.1)).tap()
        }
        XCTAssertTrue(shareSheet(in: app).waitForNonExistence(timeout: 60), "The share sheet should close")
    }

    private func capture(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
