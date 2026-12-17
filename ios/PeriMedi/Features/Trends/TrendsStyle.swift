import SwiftUI
import PeriMediDomain
import PeriDesign

enum TrendsStyle {
    static let barColor = PeriColor.blush600
    static let newestBarOpacity = 0.95
    static let olderBarOpacity = 0.70

    static func barOpacity(age: Int) -> Double {
        age == 0 ? newestBarOpacity : olderBarOpacity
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
