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
        waitForShareSheet(isOpen: true, "Text should open the share sheet", in: app)
        capture("24-share-text")
        closeShareSheet(in: app)

        openShareMenu(in: app)
        app.buttons["Image"].tap()
        waitForShareSheet(isOpen: true, "Image should open the share sheet", in: app)
        // The image is drawn after the sheet opens, so give its preview time to appear. This can't check
        // the preview, so look at it in the screenshot.
        pause(seconds: 10)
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

    /// On iPhone the sheet is a panel over the top half of the screen, without a Close button. Tapping
    /// outside it closes it. This taps near the bottom, where the short list behind it has no rows.
    private func closeShareSheet(in app: XCUIApplication) {
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.9)).tap()
        waitForShareSheet(isOpen: false, "The share sheet should close", in: app)
    }

    /// Recognizes the sheet by its Copy action, which this app doesn't have. A screen that can't be read
    /// in time is read again, because slow machines can time out while the sheet is loading.
    private func waitForShareSheet(isOpen: Bool, _ message: String, in app: XCUIApplication, line: UInt = #line) {
        let deadline = Date.now.addingTimeInterval(120)
        repeat {
            if let screen = try? app.snapshot(), contains("Copy", in: screen) == isOpen { return }
            pause(seconds: 1)
        } while Date.now < deadline
        XCTFail(message, line: line)
    }

    private func contains(_ label: String, in element: any XCUIElementSnapshot) -> Bool {
        element.label == label || element.children.contains { contains(label, in: $0) }
    }

    private func pause(seconds: TimeInterval) {
        _ = XCTWaiter().wait(for: [XCTestExpectation(description: "Pause")], timeout: seconds)
    }

    private func capture(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
