import XCTest

extension XCUIElement {
    /// Taps this empty text field, types, and checks that all of the text arrived. Slow machines can
    /// drop characters, so if some are missing this deletes what's there and types again.
    func enter(_ text: String, file: StaticString = #filePath, line: UInt = #line) {
        tap()
        var typed = ""
        for _ in 1...3 {
            typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: typed.count) + text)
            let arrived = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value == %@", text), object: self)
            if XCTWaiter().wait(for: [arrived], timeout: 10) == .completed { return }
            // An empty field reports its placeholder as its value.
            let current = value as? String ?? ""
            typed = current == placeholderValue ? "" : current
        }
        XCTFail("Typed \(text), but the field holds “\(typed)”", file: file, line: line)
    }
}
