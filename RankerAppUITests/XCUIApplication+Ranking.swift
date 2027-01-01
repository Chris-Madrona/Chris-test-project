import XCTest

/// Steps shared by the tests that build a ranked list.
extension XCUIApplication {
    /// Creates a sublist from a category's screen.
    func addSublist(_ name: String) {
        buttons["New Sublist"].tap()
        let field = alerts.textFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 15))
        field.enter(name)
        alerts.buttons["Create"].tap()
        XCTAssertTrue(staticTexts[name].waitForExistence(timeout: 15))
    }

    func addItem(_ title: String) {
        buttons["Add Item"].tap()
        let field = textFields["Title"]
        XCTAssertTrue(field.waitForExistence(timeout: 15))
        field.enter(title)
        buttons["Save"].tap()
        XCTAssertTrue(field.waitForNonExistence(timeout: 15))
    }

    /// Leaves the app, quits it and opens it again with the same data.
    func relaunchKeepingData() {
        // SwiftData autosaves when the app leaves the foreground.
        XCUIDevice.shared.press(.home)
        // Slow machines can take over 10 seconds to report this, and the app may be suspended by then.
        let deadline = Date.now.addingTimeInterval(60)
        while ![.runningBackground, .runningBackgroundSuspended].contains(state), Date.now < deadline {
            _ = XCTWaiter().wait(for: [XCTestExpectation(description: "Pause")], timeout: 1)
        }
        XCTAssertTrue([.runningBackground, .runningBackgroundSuspended].contains(state),
                      "The app should be in the background, but its state is \(state.rawValue)")
        terminate()
        launchArguments = ["--ui-testing"]
        launch()
        XCTAssertTrue(staticTexts["Books"].waitForExistence(timeout: 60))
    }

    /// Waits for the list to hold exactly these items, in this order from top to bottom.
    func assertRanking(_ titles: [String], file: StaticString = #filePath, line: UInt = #line) {
        let expected = titles.enumerated().map { "Rank \($0.offset + 1), \($0.element)" }
        let deadline = Date.now.addingTimeInterval(60)
        var rows: [String] = []
        repeat {
            rows = rankedRows()
            if rows == expected { return }
            _ = XCTWaiter().wait(for: [XCTestExpectation(description: "Pause")], timeout: 1)
        } while Date.now < deadline
        XCTFail("Expected \(expected), but found \(rows)", file: file, line: line)
    }

    /// Reads the whole screen at once, because each query can take many seconds on CI.
    private func rankedRows() -> [String] {
        guard let root = try? snapshot() else { return [] }
        var rows: [any XCUIElementSnapshot] = []
        var remaining: [any XCUIElementSnapshot] = [root]
        while let element = remaining.popLast() {
            remaining.append(contentsOf: element.children)
            if element.elementType == .button, element.label.hasPrefix("Rank ") { rows.append(element) }
        }
        return rows.sorted { $0.frame.minY < $1.frame.minY }.map(\.label)
    }
}
