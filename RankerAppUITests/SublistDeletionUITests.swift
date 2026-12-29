import XCTest

/// Checks when deleting a sublist asks first, and what each answer does.
@MainActor
final class SublistDeletionUITests: XCTestCase {
    func testDeletingASublistAsksOnlyWhenItHasItems() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["--ui-testing", "--reset-store"]
        app.launch()

        XCTAssertTrue(app.staticTexts["Books"].waitForExistence(timeout: 60))
        app.staticTexts["Books"].tap()

        // An empty sublist goes at once.
        addSublist("Fantasy", in: app)
        swipeAndTapDelete("Fantasy", in: app)
        XCTAssertTrue(row("Fantasy", in: app).waitForNonExistence(timeout: 15))
        XCTAssertFalse(app.alerts.firstMatch.exists)

        // Cancel keeps the sublist and its item.
        addSublist("Sci-fi", in: app)
        row("Sci-fi", in: app).tap()
        addItem("Dune", in: app)
        goBack(in: app)
        swipeAndTapDelete("Sci-fi", in: app)
        let alert = app.alerts["Delete “Sci-fi”?"]
        XCTAssertTrue(alert.waitForExistence(timeout: 15))
        XCTAssertTrue(alert.staticTexts["1 item will be deleted with it. You can’t undo this."].exists)
        capture("06-delete-one-item")
        alert.buttons["Cancel"].tap()
        XCTAssertTrue(alert.waitForNonExistence(timeout: 15))
        XCTAssertTrue(row("Sci-fi", in: app).exists)
        capture("07-delete-cancelled")
        row("Sci-fi", in: app).tap()
        XCTAssertTrue(app.buttons["Rank 1, Dune"].waitForExistence(timeout: 15))

        // Delete removes it.
        addItem("Neuromancer", in: app)
        goBack(in: app)
        swipeAndTapDelete("Sci-fi", in: app)
        XCTAssertTrue(alert.waitForExistence(timeout: 15))
        XCTAssertTrue(alert.staticTexts["2 items will be deleted with it. You can’t undo this."].exists)
        capture("08-delete-two-items")
        alert.buttons["Delete"].tap()
        XCTAssertTrue(row("Sci-fi", in: app).waitForNonExistence(timeout: 15))
        XCTAssertTrue(row("All Books", in: app).exists)
        capture("09-deleted")

        // The main list offers no Delete for the same drag. This comes last because iOS treats
        // a drag on a row without actions as a tap, which opens the list.
        swipe("All Books", in: app)
        XCTAssertFalse(app.buttons["Delete"].waitForExistence(timeout: 5))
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

    private func swipeAndTapDelete(_ title: String, in app: XCUIApplication) {
        swipe(title, in: app)
        let delete = app.buttons["Delete"]
        XCTAssertTrue(delete.waitForExistence(timeout: 15))
        delete.tap()
    }

    private func addSublist(_ title: String, in app: XCUIApplication) {
        app.buttons["New Sublist"].tap()
        let field = app.alerts.textFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 15))
        field.tap()
        field.typeText(title)
        app.alerts.buttons["Create"].tap()
        XCTAssertTrue(field.waitForNonExistence(timeout: 15))
        XCTAssertTrue(row(title, in: app).waitForExistence(timeout: 15))
    }

    private func addItem(_ title: String, in app: XCUIApplication) {
        let addButton = app.buttons["Add Item"]
        XCTAssertTrue(addButton.waitForExistence(timeout: 15))
        addButton.tap()
        let field = app.textFields["Title"]
        XCTAssertTrue(field.waitForExistence(timeout: 15))
        field.tap()
        field.typeText(title)
        app.buttons["Save"].tap()
        XCTAssertTrue(field.waitForNonExistence(timeout: 15))
    }

    private func goBack(in app: XCUIApplication) {
        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(app.buttons["New Sublist"].waitForExistence(timeout: 15))
        XCTAssertTrue(app.buttons["Add Item"].waitForNonExistence(timeout: 15))
    }

    private func capture(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
