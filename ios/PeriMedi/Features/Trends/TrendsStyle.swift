import SwiftUI
import PeriMediDomain
import PeriDesign

struct TrendsDayLine: Equatable {
    var symptomId: String
    var cycleStart: String
    var day: Int
    var strength: Int?
    var marks: [SymptomChangeMark]
}

struct TrendsRulerSpan: Equatable {
    var minY: CGFloat
    var maxY: CGFloat
}

struct TrendsRulerSegment: Equatable {
    var minY: CGFloat
    var maxY: CGFloat
}

enum TrendsStripMetrics {
    static var height: CGFloat { PeriSpace.pad * 2 }
    static var barArea: CGFloat { PeriSpace.pad + PeriSpace.row }
    static var gap: CGFloat { (PeriSpace.pad + PeriSpace.row) / 2 }
    static var labelGap: CGFloat { PeriSpace.row / 2 }
    static var tickRow: CGFloat { PeriSpace.pad }
    static var barCorner: CGFloat { PeriSpace.hairline * 3 }
    static var selectionStroke: CGFloat { PeriSpace.hairline + PeriSpace.hairline / 2 }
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

    static func toggleDay(_ current: Int?, day: Int) -> Int? {
        if current == day { return nil }
        return day
    }

    static func reconcileDay(_ current: Int?, chartCount: Int, maxDay: Int) -> Int? {
        guard let current, chartCount > 0 else { return nil }
        let days = max(maxDay, 1)
        guard current >= 1, current <= days else { return nil }
        return current
    }

    static func dayLines(
        day: Int,
        symptom: SymptomDayChart,
        cycles: [TrendCycle]
    ) -> [TrendsDayLine] {
        var lines: [TrendsDayLine] = []
        for cycle in cycles.reversed() {
            guard day >= 1, day <= cycle.dayCount else { continue }
            let point = symptom.strips
                .first { $0.cycleStart == cycle.start }?
                .points
                .first { $0.cycleDay == day }
            let marks = symptom.marks.filter { $0.cycleStart == cycle.start && $0.cycleDay == day }
            if point == nil && marks.isEmpty { continue }
            lines.append(
                TrendsDayLine(
                    symptomId: symptom.id,
                    cycleStart: cycle.start,
                    day: day,
                    strength: point?.severity,
                    marks: marks
                )
            )
        }
        return lines
    }

    static func outlinesScore(day: Int, selectedDay: Int?, hasScore: Bool) -> Bool {
        selectedDay == day && hasScore
    }

    static func outlinesChangeColumn(
        day: Int,
        selectedDay: Int?,
        hasScore: Bool,
        hasChange: Bool
    ) -> Bool {
        selectedDay == day && !hasScore && hasChange
    }

    static func rulerSegments(_ cards: [TrendsRulerSpan]) -> [TrendsRulerSegment] {
        let ordered = cards.sorted { $0.minY < $1.minY }
        var segments: [TrendsRulerSegment] = []
        for (index, card) in ordered.enumerated() {
            if card.maxY > card.minY {
                segments.append(TrendsRulerSegment(minY: card.minY, maxY: card.maxY))
            }
            guard index + 1 < ordered.count else { continue }
            let next = ordered[index + 1]
            if next.minY > card.maxY {
                segments.append(TrendsRulerSegment(minY: card.maxY, maxY: next.minY))
            }
        }
        return segments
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

    /// Maps a finger x against the shared plot. Vertical position is ignored so a
    /// card that grew, or a finger in the gap between cards, still names a day.
    static func scrubDay(fingerX: CGFloat, plotMinX: CGFloat, slot: CGFloat, maxDay: Int) -> Int {
        day(at: fingerX - plotMinX, slot: slot, maxDay: maxDay)
    }

    static func claimsHorizontalScrub(dx: CGFloat, dy: CGFloat) -> Bool {
        abs(dx) > abs(dy)
    }

    static func barHeight(severity: Int) -> CGFloat {
        let steps = CGFloat(min(4, max(1, severity)))
        return TrendsStripMetrics.barArea * steps / 4
    }

    static func doseBarHeight(amount: Double, scaleMax: Double) -> CGFloat {
        guard scaleMax > 0, amount > 0 else { return 0 }
        return TrendsStripMetrics.barArea * CGFloat(min(amount / scaleMax, 1))
    }
}

enum TrendsSelectionStorage {
    static let selectedKey = "perimedi.trends.selected"
    static let medicationKey = "perimedi.trends.medications"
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
