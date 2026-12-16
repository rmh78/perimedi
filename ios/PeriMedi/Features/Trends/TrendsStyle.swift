import SwiftUI
import PeriMediDomain
import PeriDesign

enum CyclePointShape {
    case circle
    case square
    case diamond
}

enum TrendsStyle {
    static let seriesColors: [Color] = PeriColor.cycleSeries

    static func shape(for colorIndex: Int) -> CyclePointShape {
        let group = (colorIndex % max(seriesColors.count, 1)) / 4
        switch group {
        case 0: return .circle
        case 1: return .square
        default: return .diamond
        }
    }

    static func dash(for colorIndex: Int) -> [CGFloat] {
        switch colorIndex % 4 {
        case 1: return [7, 4]
        case 2: return [2, 3]
        case 3: return [7, 3, 2, 3]
        default: return []
        }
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
