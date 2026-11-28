import Foundation

public struct SelectedDay: Equatable, Sendable {
    public enum Focus: Equatable, Sendable {
        case today
        case kept
    }

    public private(set) var date: String
    private var followsToday: Bool
    private var chosenOn: String

    public init(today: String) {
        date = today
        followsToday = true
        chosenOn = today
    }

    public mutating func pick(_ dateKey: String, today: String) {
        date = dateKey
        followsToday = dateKey == today
        chosenOn = today
    }

    public mutating func resume(today: String) -> Focus {
        if !followsToday, today != chosenOn {
            date = today
            followsToday = true
            chosenOn = today
            return .today
        }
        guard followsToday else { return .kept }
        date = today
        return .today
    }
}
