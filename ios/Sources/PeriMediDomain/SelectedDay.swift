import Foundation

public struct SelectedDay: Equatable, Sendable {
    public enum Focus: Equatable, Sendable {
        case today
        case kept
    }

    public private(set) var date: String
    private var followsToday: Bool

    public init(today: String) {
        date = today
        followsToday = true
    }

    public mutating func pick(_ dateKey: String, today: String) {
        date = dateKey
        followsToday = dateKey == today
    }

    public mutating func resume(today: String) -> Focus {
        guard followsToday else { return .kept }
        date = today
        return .today
    }
}
