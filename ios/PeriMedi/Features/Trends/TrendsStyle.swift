import SwiftUI
import PeriMediDomain
import PeriDesign

struct TrendsBarTarget: Equatable {
    var symptomId: String
    var cycleStart: String
    var day: Int
}

enum TrendsStyle {
    static let barColor = PeriColor.blush600
    static let newestBarOpacity = 0.95
    static let olderBarOpacity = 0.70
    static let selectedDayOpacity = 1.0
    static let unselectedDayFactor = 0.82
    static let rulerOpacity = 0.55
    static let rulerStroke: CGFloat = PeriSpace.hairline + PeriSpace.hairline / 4
    static let rulerDash: [CGFloat] = [PeriSpace.row / 2, PeriSpace.hairline * 3]
    /// Fixed so the guide does not read the stack's own height back into layout.
    static let rulerGuideHeight: CGFloat = PeriSpace.minControl * 14

    struct PlotLane: Equatable {
        var minX: CGFloat
        var width: CGFloat
    }

    static func barOpacity(age: Int) -> Double {
        age == 0 ? newestBarOpacity : olderBarOpacity
    }

    static func barOpacity(age: Int, day: Int, selectedDay: Int?) -> Double {
        let resting = barOpacity(age: age)
        guard let selectedDay else { return resting }
        if day == selectedDay { return selectedDayOpacity }
        return resting * unselectedDayFactor
    }

    static func toggle(
        _ current: TrendsBarTarget?,
        symptomId: String,
        cycleStart: String,
        day: Int
    ) -> TrendsBarTarget? {
        let next = TrendsBarTarget(symptomId: symptomId, cycleStart: cycleStart, day: day)
        if current == next { return nil }
        return next
    }

    static func reconcile(
        _ current: TrendsBarTarget?,
        symptomIds: [String],
        cycleStarts: [String],
        maxDay: Int
    ) -> TrendsBarTarget? {
        guard let current else { return nil }
        let days = max(maxDay, 1)
        guard symptomIds.contains(current.symptomId),
              cycleStarts.contains(current.cycleStart),
              current.day >= 1,
              current.day <= days
        else { return nil }
        return current
    }

    /// One plot for every card. `inset` is the card padding when the container is the
    /// card stack, and zero when the container is already inside that padding.
    static func plotLane(
        containerWidth: CGFloat,
        labelWidth: CGFloat,
        inset: CGFloat,
        gap: CGFloat
    ) -> PlotLane {
        let minX = inset + labelWidth + gap
        let width = max(gap, containerWidth - inset - minX)
        return PlotLane(minX: minX, width: width)
    }

    static func dayCenterX(plotMinX: CGFloat, plotWidth: CGFloat, day: Int, maxDay: Int) -> CGFloat {
        let days = CGFloat(max(maxDay, 1))
        let slot = plotWidth / days
        return plotMinX + slot * (CGFloat(day) - 0.5)
    }

    static func clampedBadgeMinX(
        centerX: CGFloat,
        badgeWidth: CGFloat,
        plotMinX: CGFloat,
        plotWidth: CGFloat
    ) -> CGFloat {
        let lower = plotMinX
        let upper = plotMinX + plotWidth - badgeWidth
        if upper <= lower { return lower }
        return min(max(centerX - badgeWidth / 2, lower), upper)
    }

    static func periodLabelWidth(spansYears: Bool) -> CGFloat {
        if spansYears {
            return PeriSpace.minControl * 3 + PeriSpace.pad
        }
        return PeriSpace.minControl + PeriSpace.pad + PeriSpace.row
    }

    static func barWidth(slot: CGFloat) -> CGFloat {
        let gap = PeriSpace.hairline * 2
        if slot <= gap { return max(slot, PeriSpace.hairline) }
        return min(PeriSpace.pad, slot - gap)
    }

    static func day(at x: CGFloat, slot: CGFloat, maxDay: Int) -> Int {
        let days = max(maxDay, 1)
        guard slot > 0 else { return 1 }
        let index = Int(floor(x / slot))
        return min(max(index + 1, 1), days)
    }

    static func claimsHorizontalScrub(dx: CGFloat, dy: CGFloat) -> Bool {
        abs(dx) > abs(dy)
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
