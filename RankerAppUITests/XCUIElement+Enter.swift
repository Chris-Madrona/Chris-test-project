import XCTest

extension XCUIElement {
    /// Taps this empty text field, types, and checks that all of the text arrived. Slow machines can
    /// drop characters, so if some are missing this deletes what's there and types again.
    /// Without the tap, this fails unless the field already has the keyboard.
    func enter(_ text: String, tappingFirst: Bool = true, file: StaticString = #filePath, line: UInt = #line) {
        if tappingFirst { tap() }
        var typed = ""
        for _ in 1...3 {
            typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: typed.count) + text)
            typed = waitForTyping(of: text) {
                // An empty field reports its placeholder as its value.
                let current = self.value as? String ?? ""
                return current == self.placeholderValue ? "" : current
            } ?? ""
            if typed == text { return }
        }
        XCTFail("Typed \(text), but the field holds “\(typed)”", file: file, line: line)
    }
}

/// Reads a field until it holds the text, or until it hasn't changed for 10 seconds, and returns what it
/// holds. On slow machines text can still be arriving long after it was typed, and typing it again too
/// early doubles it.
@MainActor
func waitForTyping(of text: String, read: () -> String?) -> String? {
    var latest = read()
    var lastChange = Date.now
    let deadline = Date.now.addingTimeInterval(60)
    while latest != text, Date.now.timeIntervalSince(lastChange) < 10, Date.now < deadline {
        _ = XCTWaiter().wait(for: [XCTestExpectation(description: "Pause")], timeout: 1)
        if let current = read(), current != latest {
            latest = current
            lastChange = .now
        }
    }
    return latest
}
