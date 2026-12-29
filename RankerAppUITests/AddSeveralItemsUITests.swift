import XCTest

/// Adds several items without closing the editor, and checks the ways to leave it.
@MainActor
final class AddSeveralItemsUITests: XCTestCase {
    func testAddingSeveralItemsInARow() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["--ui-testing", "--reset-store"]
        app.launch()

        XCTAssertTrue(app.staticTexts["Books"].waitForExistence(timeout: 60))
        app.staticTexts["Books"].tap()
        XCTAssertTrue(app.staticTexts["All Books"].waitForExistence(timeout: 15))
        app.staticTexts["All Books"].tap()

        let title = app.textFields["Title"]
        let note = noteField(in: app)
        let addAnother = app.buttons["Save and Add Another"]

        openEditor(in: app)
        XCTAssertTrue(app.buttons["Cancel"].exists)
        XCTAssertFalse(app.buttons["Close"].exists)
        XCTAssertFalse(addAnother.isEnabled, "A blank title can't be saved")
        XCTAssertFalse(app.buttons["Save"].isEnabled, "A blank title can't be saved")

        // Leave from the note, so focus has to move back to the title.
        enter("Dune", into: title)
        note.tap()
        enter("Herbert", into: note)
        XCTAssertTrue(wait(for: NSPredicate(format: "isHittable == true"), on: addAnother), "The button should be visible while typing")
        capture("10-add-item-filled")
        addAnother.tap()
        assertReadyForNextItem(in: app)
        capture("11-ready-for-next-item")

        // Never tap the title from here on: typing only works because it has focus.
        enter("Neuromancer", into: title)
        addAnother.tap()
        assertReadyForNextItem(in: app)

        // Save adds the last one and closes the screen.
        enter("Hyperion", into: title)
        app.buttons["Save"].tap()
        XCTAssertTrue(title.waitForNonExistence(timeout: 15))
        assertRanking(["Dune", "Neuromancer", "Hyperion"], in: app)
        XCTAssertEqual(app.buttons["Rank 1, Dune"].value as? String, "Herbert")
        capture("12-several-items-added")

        // Closing keeps what was added.
        openEditor(in: app)
        enter("Foundation", into: title)
        addAnother.tap()
        assertReadyForNextItem(in: app)
        app.buttons["Close"].tap()
        XCTAssertTrue(title.waitForNonExistence(timeout: 15))
        assertRanking(["Dune", "Neuromancer", "Hyperion", "Foundation"], in: app)

        // Editing has no way to add another.
        app.buttons["Rank 1, Dune"].tap()
        XCTAssertTrue(title.waitForExistence(timeout: 15))
        XCTAssertTrue(hasValue("Dune", title))
        XCTAssertTrue(hasValue("Herbert", note))
        XCTAssertTrue(app.buttons["Cancel"].exists)
        XCTAssertTrue(app.buttons["Save"].exists)
        XCTAssertFalse(addAnother.exists)
        capture("13-edit-item")
    }

    private func openEditor(in app: XCUIApplication) {
        let addItem = app.buttons["Add Item"]
        XCTAssertTrue(addItem.waitForExistence(timeout: 15))
        addItem.tap()
        XCTAssertTrue(app.textFields["Title"].waitForExistence(timeout: 15))
        XCTAssertTrue(hasFocus(app.textFields["Title"]))
    }

    private func assertReadyForNextItem(in app: XCUIApplication, line: UInt = #line) {
        let title = app.textFields["Title"]
        XCTAssertTrue(isEmpty(title, placeholder: "Title"), "The title should be empty", line: line)
        XCTAssertTrue(
            isEmpty(noteField(in: app), placeholder: "Note (optional)"), "The note should be empty", line: line
        )
        XCTAssertTrue(hasFocus(title), "The title should have focus", line: line)
        XCTAssertTrue(app.buttons["Close"].waitForExistence(timeout: 15), line: line)
        XCTAssertFalse(app.buttons["Cancel"].exists, "Cancel would suggest losing the added items", line: line)
        XCTAssertFalse(app.buttons["Save and Add Another"].isEnabled, line: line)
    }

    private func assertRanking(_ titles: [String], in app: XCUIApplication, line: UInt = #line) {
        for (index, title) in titles.enumerated() {
            let row = app.buttons["Rank \(index + 1), \(title)"]
            XCTAssertTrue(row.waitForExistence(timeout: 15), "\(title) should be ranked \(index + 1)", line: line)
        }
        let rows = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Rank '"))
        XCTAssertEqual(rows.count, titles.count, line: line)
    }

    /// The editor's second text input. A field that grows can appear as a text field or a text view.
    private func noteField(in app: XCUIApplication) -> XCUIElement {
        let isTextInput = NSPredicate(
            format: "elementType == %lu OR elementType == %lu",
            XCUIElement.ElementType.textField.rawValue, XCUIElement.ElementType.textView.rawValue
        )
        return app.descendants(matching: .any).matching(isTextInput).element(boundBy: 1)
    }

    /// Types into a field that already has focus. Slow machines can drop characters, so this
    /// starts over until the field holds exactly the text.
    private func enter(_ text: String, into field: XCUIElement, line: UInt = #line) {
        XCTAssertTrue(hasFocus(field), "The field should have focus before typing", line: line)
        for attempt in 1...3 {
            field.typeText(text)
            if hasValue(text, field) { return }
            guard attempt < 3 else { break }
            let typed = field.value as? String ?? ""
            field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: typed.count))
        }
        XCTFail("Could not type \(text)", line: line)
    }

    private func hasValue(_ text: String, _ field: XCUIElement) -> Bool {
        wait(for: NSPredicate(format: "value == %@", text), on: field)
    }

    /// An empty field reports its placeholder, or nothing.
    private func isEmpty(_ field: XCUIElement, placeholder: String) -> Bool {
        wait(for: NSPredicate(format: "value == %@ OR value == ''", placeholder), on: field)
    }

    private func hasFocus(_ field: XCUIElement) -> Bool {
        wait(for: NSPredicate(format: "hasKeyboardFocus == true"), on: field)
    }

    private func wait(for predicate: NSPredicate, on element: XCUIElement) -> Bool {
        let expectation = XCTNSPredicateExpectation(predicate: predicate, object: element)
        return XCTWaiter().wait(for: [expectation], timeout: 15) == .completed
    }

    private func capture(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
