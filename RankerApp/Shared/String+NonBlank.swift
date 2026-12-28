import Foundation

extension String {
    /// The text without surrounding whitespace, or nil if nothing is left.
    nonisolated var nonBlank: String? {
        let trimmed = trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }
}
