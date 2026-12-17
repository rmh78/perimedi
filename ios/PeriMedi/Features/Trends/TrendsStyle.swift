import SwiftUI
import PeriMediDomain
import PeriDesign

enum TrendsStyle {
    /// Newest cycle is age 0. Older cycles stay the same brand color, a little softer.
    static func barOpacity(age: Int) -> Double {
        let faded = 1 - Double(max(0, age)) * 0.035
        return min(1, max(0.62, faded))
    }

    static func periodLabelWidth(spansYears: Bool) -> CGFloat {
        if spansYears {
            return PeriSpace.minControl * 3 + PeriSpace.pad
        }
        return PeriSpace.minControl * 2
    }
}

enum TrendsSelectionStorage {
    static let selectedKey = "perimedi.trends.selected"
    static let cycleCountKey = "perimedi.trends.cycleCount"

    static func parse(_ raw: String) -> [String]? {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty { return nil }
        if trimmed == "-" { return [] }
        return trimmed.split(separator: ",").map(String.init)
    }

    static func cycleCount(from raw: String) -> Int? {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let value = Int(trimmed),
              value >= SymptomTrendLogic.minCycleCount,
              value <= SymptomTrendLogic.maxCycleCount
        else { return nil }
        return value
    }
}
