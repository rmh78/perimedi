import Foundation

public struct TrendsDaySymptomTally: Equatable, Sendable {
    public var symptomId: String
    public var name: String
    public var strengths: [Int]
    public var reachingCount: Int

    public init(symptomId: String, name: String, strengths: [Int], reachingCount: Int) {
        self.symptomId = symptomId
        self.name = name
        self.strengths = strengths
        self.reachingCount = reachingCount
    }

    public var loggedCount: Int { strengths.count }
    public var minStrength: Int? { strengths.min() }
    public var maxStrength: Int? { strengths.max() }
}

public struct TrendsDaySymptomCycleRow: Equatable, Sendable {
    public var cycleStart: String
    public var strength: Int?

    public init(cycleStart: String, strength: Int?) {
        self.cycleStart = cycleStart
        self.strength = strength
    }
}

public enum TrendsDayInspectorLogic {
    public static let missingStrength = "—"
    public static let rangeSeparator = "–"
    public static let pieceSeparator = " · "

    public static func reachingCycles(day: Int, cycles: [TrendCycle]) -> [TrendCycle] {
        cycles
            .filter { day >= 1 && $0.dayCount >= day }
            .sorted { $0.start > $1.start }
    }

    public static func tally(
        day: Int,
        symptom: SymptomDayChart,
        cycles: [TrendCycle],
        name: String
    ) -> TrendsDaySymptomTally {
        let reaching = reachingCycles(day: day, cycles: cycles)
        var strengths: [Int] = []
        for cycle in reaching {
            if let point = score(day: day, cycleStart: cycle.start, symptom: symptom) {
                strengths.append(point.severity)
            }
        }
        return TrendsDaySymptomTally(
            symptomId: symptom.id,
            name: name,
            strengths: strengths,
            reachingCount: reaching.count
        )
    }

    public static func strengthCopy(min: Int?, max: Int?) -> String {
        guard let min, let max else { return missingStrength }
        if min == max { return "\(min)" }
        return "\(min)\(rangeSeparator)\(max)"
    }

    public static func symptomPiece(_ tally: TrendsDaySymptomTally) -> String {
        let strength = strengthCopy(min: tally.minStrength, max: tally.maxStrength)
        return "\(tally.name) \(strength) (\(tally.loggedCount)/\(tally.reachingCount))"
    }

    public static func symptomsLine(_ tallies: [TrendsDaySymptomTally]) -> String {
        tallies.map(symptomPiece).joined(separator: pieceSeparator)
    }

    public static func symptomLineLimit(selectedCount: Int) -> Int {
        selectedCount <= 1 ? 1 : 2
    }

    public static func wrappedLineCount(
        widths: [Double],
        availableWidth: Double,
        spacing: Double
    ) -> Int {
        guard !widths.isEmpty else { return 0 }
        var lines = 1
        var x = 0.0
        for width in widths {
            if x > 0, x + width > availableWidth {
                lines += 1
                x = 0
            }
            x += width + spacing
        }
        return lines
    }

    public static func visibleSymptomChipCount(
        chipWidths: [Double],
        overflowWidths: [Double],
        availableWidth: Double,
        spacing: Double,
        lineLimit: Int
    ) -> Int {
        let count = chipWidths.count
        guard count > 0, lineLimit > 0 else { return 0 }
        if wrappedLineCount(widths: chipWidths, availableWidth: availableWidth, spacing: spacing) <= lineLimit {
            return count
        }
        for visible in stride(from: count - 1, through: 0, by: -1) {
            let hidden = count - visible
            let overflowWidth = hidden <= overflowWidths.count ? overflowWidths[hidden - 1] : overflowWidths.last ?? 0
            let widths = Array(chipWidths.prefix(visible)) + [overflowWidth]
            if wrappedLineCount(widths: widths, availableWidth: availableWidth, spacing: spacing) <= lineLimit {
                return visible
            }
        }
        return 0
    }

    public static func symptomCycleRows(
        day: Int,
        symptom: SymptomDayChart,
        cycles: [TrendCycle]
    ) -> [TrendsDaySymptomCycleRow] {
        reachingCycles(day: day, cycles: cycles).map { cycle in
            TrendsDaySymptomCycleRow(
                cycleStart: cycle.start,
                strength: score(day: day, cycleStart: cycle.start, symptom: symptom)?.severity
            )
        }
    }

    public static func symptomHasNoEntries(_ rows: [TrendsDaySymptomCycleRow]) -> Bool {
        rows.allSatisfy { $0.strength == nil }
    }

    public static func changeMarks(day: Int, charts: [SymptomDayChart]) -> [SymptomChangeMark] {
        var seen: Set<String> = []
        var marks: [SymptomChangeMark] = []
        for chart in charts {
            for mark in chart.marks where mark.cycleDay == day {
                if seen.insert(mark.id).inserted {
                    marks.append(mark)
                }
            }
        }
        return marks
    }

    private static func score(
        day: Int,
        cycleStart: String,
        symptom: SymptomDayChart
    ) -> SymptomCyclePoint? {
        symptom.strips
            .first { $0.cycleStart == cycleStart }?
            .points
            .first { $0.cycleDay == day }
    }
}
