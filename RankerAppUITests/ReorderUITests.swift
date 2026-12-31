import XCTest

/// Drags an item to a new rank and checks that the order survives a relaunch.
///
/// CI's simulators sometimes lift the row but never move it, for an unknown reason (#10). So CI runs this
/// test by itself and reports it as the `drag` status, which doesn't block a merge. Don't retry the drag
/// here: that could hide a real bug.
@MainActor
final class ReorderUITests: XCTestCase {
    func testDraggingAnItemToTheTop() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["--ui-testing", "--reset-store"]
        app.launch()

        XCTAssertTrue(app.staticTexts["Books"].waitForExistence(timeout: 60))
        app.staticTexts["Books"].tap()
        app.addSublist("Sci-fi")
        app.staticTexts["Sci-fi"].tap()
        for title in ["Dune", "Neuromancer", "Hyperion"] { app.addItem(title) }
        app.assertRanking(["Dune", "Neuromancer", "Hyperion"])
        capture("20-before-drag")

        // Drop on the first row, since letting go outside the list cancels the move. Hold there first:
        // slow CI machines need time to make room, and dropping early also cancels it.
        let source = app.buttons["Rank 3, Hyperion"].coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        let target = app.buttons["Rank 1, Dune"].coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.4))
        source.press(forDuration: 2, thenDragTo: target, withVelocity: .slow, thenHoldForDuration: 3)
        app.assertRanking(["Hyperion", "Dune", "Neuromancer"])
        capture("21-reordered")

        app.relaunchKeepingData()
        app.staticTexts["Books"].tap()
        app.staticTexts["Sci-fi"].tap()
        app.assertRanking(["Hyperion", "Dune", "Neuromancer"])
        capture("22-order-kept")
    }

    private func capture(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
