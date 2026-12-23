import Foundation

/// Semantic status tone shared by inline notices, status lines, and badges.
public enum LGStatusTone: String, CaseIterable, Codable, Sendable {
    case info
    case success
    case warning
    case danger
}
