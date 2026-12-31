import XCTest

/// Adds items without closing the editor, and checks the ways to leave it.
///
/// Each query can take many seconds on CI, so this reads the whole screen at once where it can.
@MainActor
final class AddSeveralItemsUITests: XCTestCase {
    func testAddingSeveralItemsInARow() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["--ui-testing", "--reset-store"]
        app.launch()

        XCTAssertTrue(app.staticTexts["Books"].waitForExistence(timeout: 60))
        app.staticTexts["Books"].tap()
        XCTAssertTrue(app.staticTexts["All Books"].waitForExistence(timeout: 30))
        app.staticTexts["All Books"].tap()

        // Nothing can be saved without a title.
        let addAnother = app.buttons["Save and Add Another"]
        openEditor(in: app)
        waitForScreen("a new, empty editor", in: app) {
            $0.inputs == ["", ""] && $0.canTap("Cancel") && $0.lacks("Close")
                && $0.isDisabled("Save") && $0.isDisabled("Save and Add Another")
        }

        // Finish in the note, so focus has to move back to the title.
        app.textFields["Title"].tap()
        enter("Dune", intoInput: 0, in: app)
        tapInput(1, in: app)
        enter("Herbert", intoInput: 1, in: app)
        XCTAssertTrue(addAnother.isHittable, "The button should be in reach while typing")
        capture("10-add-item-filled")
        addAnother.tap()
        waitForNextItem(in: app)
        capture("11-ready-for-next-item")

        // Typing without tapping a field first only reaches the title if it has focus.
        enter("Neuromancer", intoInput: 0, in: app)
        app.buttons["Save"].tap()
        waitForRanking(["Rank 1, Dune", "Rank 2, Neuromancer"], in: app)
        capture("12-several-items-added")

        // Closing keeps what was added.
        openEditor(in: app)
        app.textFields["Title"].tap()
        enter("Hyperion", intoInput: 0, in: app)
        addAnother.tap()
        waitForNextItem(in: app)
        app.buttons["Close"].tap()
        waitForRanking(["Rank 1, Dune", "Rank 2, Neuromancer", "Rank 3, Hyperion"], in: app)

        // Editing has no way to add another.
        app.buttons["Rank 1, Dune"].tap()
        waitForScreen("the usual editor for Dune", in: app) {
            $0.inputs == ["Dune", "Herbert"] && $0.canTap("Cancel") && $0.canTap("Save")
                && $0.lacks("Save and Add Another")
        }
        capture("13-edit-item")
    }

    // MARK: Steps

    private func openEditor(in app: XCUIApplication) {
        app.buttons["Add Item"].tap()
        XCTAssertTrue(app.textFields["Title"].waitForExistence(timeout: 30))
    }

    /// Taps one of the editor's fields: 0 is the title and 1 is the note.
    private func tapInput(_ index: Int, in app: XCUIApplication) {
        guard let screen = readScreen(of: app), screen.inputFrames.indices.contains(index) else {
            return XCTFail("The editor has no input \(index)")
        }
        let frame = screen.inputFrames[index]
        app.coordinate(withNormalizedOffset: .zero)
            .withOffset(CGVector(dx: frame.midX, dy: frame.midY))
            .tap()
    }

    /// Types wherever the focus is, then checks that the text reached the expected field. Slow
    /// machines can drop characters, so if some are missing it deletes them and types again.
    private func enter(_ text: String, intoInput index: Int, in app: XCUIApplication, line: UInt = #line) {
        var typed = ""
        for _ in 1...3 {
            app.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: typed.count) + text)
            let arrived = waitForTyping(of: text) {
                guard let inputs = readScreen(of: app)?.inputs, inputs.indices.contains(index) else { return nil }
                return inputs[index]
            }
            guard let arrived else { break }
            typed = arrived
            if typed == text { return }
        }
        XCTFail("Typed \(text), but the field holds “\(typed)”", line: line)
    }

    private func waitForNextItem(in app: XCUIApplication, line: UInt = #line) {
        waitForScreen("an empty editor with Close instead of Cancel", in: app, line: line) {
            $0.inputs == ["", ""] && $0.canTap("Close") && $0.lacks("Cancel")
                && $0.isDisabled("Save") && $0.isDisabled("Save and Add Another")
        }
    }

    /// Waits for the editor to close and the list to hold exactly these rows, in this order.
    private func waitForRanking(_ rows: [String], in app: XCUIApplication, line: UInt = #line) {
        waitForScreen("only the list, with \(rows)", in: app, line: line) {
            $0.inputs.isEmpty && $0.rankedRows == rows
        }
    }

    // MARK: Reading the screen

    private struct Screen {
        /// The text in each field from top to bottom, without placeholders.
        var inputs: [String] = []
        var inputFrames: [CGRect] = []
        /// Whether each button is enabled.
        var buttons: [String: Bool] = [:]
        var rankedRows: [String] = []

        func canTap(_ button: String) -> Bool { buttons[button] == true }
        func isDisabled(_ button: String) -> Bool { buttons[button] == false }
        func lacks(_ button: String) -> Bool { buttons[button] == nil }
    }

    private func readScreen(of app: XCUIApplication) -> Screen? {
        guard let root = try? app.snapshot() else { return nil }
        var screen = Screen()
        var remaining: [any XCUIElementSnapshot] = [root]
        while let element = remaining.popLast() {
            remaining.append(contentsOf: element.children.reversed())
            switch element.elementType {
            case .textField, .textView:
                let text = element.value as? String ?? ""
                screen.inputs.append(["Title", "Note (optional)"].contains(text) ? "" : text)
                screen.inputFrames.append(element.frame)
            case .button:
                screen.buttons[element.label] = element.isEnabled
                if element.label.hasPrefix("Rank ") { screen.rankedRows.append(element.label) }
            default:
                break
            }
        }
        return screen
    }

    private func waitForScreen(
        _ expected: String, in app: XCUIApplication, line: UInt = #line, until matches: (Screen) -> Bool
    ) {
        let deadline = Date.now.addingTimeInterval(60)
        var latest: Screen?
        repeat {
            latest = readScreen(of: app)
            if let latest, matches(latest) { return }
            _ = XCTWaiter().wait(for: [XCTestExpectation(description: "Pause")], timeout: 1)
        } while Date.now < deadline
        XCTFail("Expected \(expected), but found \(String(describing: latest))", line: line)
    }

    private func capture(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
