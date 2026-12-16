import Foundation

public struct SymptomCyclePoint: Equatable, Sendable {
    public var cycleDay: Int
    public var date: String
    /// Logged strength 1–4. Missing days are omitted, not stored as 0.
    public var severity: Int

    public init(cycleDay: Int, date: String, severity: Int) {
        self.cycleDay = cycleDay
        self.date = date
        self.severity = severity
    }
}

public struct SymptomCycleCurve: Equatable, Sendable {
    public var cycleStart: String
    public var points: [SymptomCyclePoint]

    public init(cycleStart: String, points: [SymptomCyclePoint]) {
        self.cycleStart = cycleStart
        self.points = points
    }
}

/// Where a dose or schedule change sits on one symptom chart.
public enum ChangeMarkPlacement: Equatable, Sendable {
    /// The symptom is scored that day and a neighboring day, so the mark lies on the line.
    case onCurve(Int)
    /// Gap day, or a scored day with no line segment.
    case distinct
}

public struct SymptomChangeMark: Equatable, Sendable {
    public var id: String
    public var cycleStart: String
    public var cycleDay: Int
    public var effectiveDate: String
    public var nameSnapshot: String
    public var newValue: String
    public var field: MedicationChangeField
    public var placement: ChangeMarkPlacement

    public init(
        id: String,
        cycleStart: String,
        cycleDay: Int,
        effectiveDate: String,
        nameSnapshot: String,
        newValue: String,
        field: MedicationChangeField,
        placement: ChangeMarkPlacement
    ) {
        self.id = id
        self.cycleStart = cycleStart
        self.cycleDay = cycleDay
        self.effectiveDate = effectiveDate
        self.nameSnapshot = nameSnapshot
        self.newValue = newValue
        self.field = field
        self.placement = placement
    }
}

public struct SymptomDayChart: Equatable, Sendable {
    public var id: String
    public var curves: [SymptomCycleCurve]
    public var marks: [SymptomChangeMark]

    public init(id: String, curves: [SymptomCycleCurve], marks: [SymptomChangeMark]) {
        self.id = id
        self.curves = curves
        self.marks = marks
    }
}

/// One displayed cycle. `colorIndex` 0 is the newest, so adding older cycles does not recolor it.
public struct TrendCycle: Equatable, Sendable {
    public var start: String
    public var end: String
    public var dayCount: Int
    public var colorIndex: Int

    public init(start: String, end: String, dayCount: Int, colorIndex: Int) {
        self.start = start
        self.end = end
        self.dayCount = dayCount
        self.colorIndex = colorIndex
    }
}

public struct SymptomTrendChart: Equatable, Sendable {
    public var cycles: [TrendCycle]
    public var maxCycleDay: Int
    public var charts: [SymptomDayChart]
    public var defaultIds: [String]
    /// Chosen cycle count after clamping, including when fewer cycles are logged.
    public var cycleCount: Int

    public init(
        cycles: [TrendCycle],
        maxCycleDay: Int,
        charts: [SymptomDayChart],
        defaultIds: [String],
        cycleCount: Int
    ) {
        self.cycles = cycles
        self.maxCycleDay = maxCycleDay
        self.charts = charts
        self.defaultIds = defaultIds
        self.cycleCount = cycleCount
    }
}

public struct SymptomDayStats: Equatable, Sendable {
    /// Days scored. Missing days are omitted, not 0.
    public var dayCount: Int
    /// Mean of logged 1–4 severities. Not the sum.
    public var meanIntensity: Double

    public init(dayCount: Int, meanIntensity: Double) {
        self.dayCount = dayCount
        self.meanIntensity = meanIntensity
    }
}

public enum SymptomTrendKind: Equatable, Sendable {
    case hidden
    case needCycles
    case noScores
    case chart(SymptomTrendChart)
}

public struct SymptomTrendResult: Equatable, Sendable {
    public var kind: SymptomTrendKind

    public init(kind: SymptomTrendKind) {
        self.kind = kind
    }
}

public enum SymptomTrendLogic {
    public static let minCycleCount = 1
    public static let defaultCycleCount = 3
    public static let maxCycleCount = 12

    public static func dayStats(
        _ scores: [SymptomScore],
        id: String,
        from: String,
        to: String
    ) -> SymptomDayStats? {
        let from = DateKeys.toDateKey(from)
        let to = DateKeys.toDateKey(to)
        if from > to { return nil }
        var byDay: [String: Int] = [:]
        for row in scores where row.id == id && row.severity >= 1 {
            let day = DateKeys.toDateKey(row.date)
            if day < from || day > to { continue }
            byDay[day] = row.severity
        }
        guard !byDay.isEmpty else { return nil }
        let vals = Array(byDay.values)
        let mean = Double(vals.reduce(0, +)) / Double(vals.count)
        return SymptomDayStats(dayCount: vals.count, meanIntensity: mean)
    }

    public static func summarize(
        today: String,
        periods: [Period],
        settings: CycleSettings,
        scores: [SymptomScore],
        changes: [MedicationChange],
        directory: SymptomDirectory,
        selectedIds: [String]? = nil,
        cycleCount: Int? = nil
    ) -> SymptomTrendResult {
        guard settings.tracksPeriods else {
            return SymptomTrendResult(kind: .hidden)
        }
        let today = DateKeys.toDateKey(today)
        let windows = CycleLogic.loggedCycleWindows(periods: periods, today: today)
        guard !windows.isEmpty else {
            return SymptomTrendResult(kind: .needCycles)
        }
        let scored = windows.contains { cycle in
            scores.contains { score in
                inCycle(score, cycle) && score.severity >= 1 && directory.contains(score.id)
            }
        }
        guard scored else {
            return SymptomTrendResult(kind: .noScores)
        }

        let chosen = chosenCount(cycleCount)
        let displayed = Array(windows.suffix(min(chosen, windows.count)))
        let cycles = trendCycles(displayed)
        let maxCycleDay = cycles.map(\.dayCount).max() ?? 1
        let spanStart = cycles.first!.start
        let spanEnd = cycles.last!.end
        let dayCounts = dayCountsById(scores, from: spanStart, to: spanEnd)
        let ranked = directory.rankedIds
            .filter { dayCounts[$0, default: 0] > 0 }
            .sorted { a, b in
                let ca = dayCounts[a, default: 0]
                let cb = dayCounts[b, default: 0]
                if ca != cb { return ca > cb }
                return directoryIndex(a, directory) < directoryIndex(b, directory)
            }
        let defaultIds = Array(ranked.prefix(3))
        let selected: [String]
        if let selectedIds {
            selected = selectedIds.filter { directory.contains($0) }
        } else {
            selected = defaultIds
        }

        let charts = selected.map { id in
            let curves = cycles.map { cycle in
                SymptomCycleCurve(
                    cycleStart: cycle.start,
                    points: points(scores, id: id, cycle: cycle)
                )
            }
            return SymptomDayChart(
                id: id,
                curves: curves,
                marks: marks(in: changes, cycles: cycles, curves: curves)
            )
        }
        return SymptomTrendResult(
            kind: .chart(
                SymptomTrendChart(
                    cycles: cycles,
                    maxCycleDay: maxCycleDay,
                    charts: charts,
                    defaultIds: defaultIds,
                    cycleCount: chosen
                )
            )
        )
    }

    /// Toggle a symptom id. Order is the order charts were added. There is no series cap.
    public static func toggling(
        _ id: String,
        in current: [String],
        directory: SymptomDirectory
    ) -> [String] {
        guard directory.contains(id) else {
            return current.filter { directory.contains($0) }
        }
        var next = current.filter { directory.contains($0) }
        if let index = next.firstIndex(of: id) {
            next.remove(at: index)
            return next
        }
        next.append(id)
        return next
    }

    private static func chosenCount(_ raw: Int?) -> Int {
        guard let raw else { return defaultCycleCount }
        return min(maxCycleCount, max(minCycleCount, raw))
    }

    private static func trendCycles(_ windows: [LoggedCycle]) -> [TrendCycle] {
        windows.enumerated().map { index, cycle in
            TrendCycle(
                start: cycle.start,
                end: cycle.end,
                dayCount: max(1, DateKeys.differenceInCalendarDays(fromKey: cycle.start, toKey: cycle.end) + 1),
                colorIndex: windows.count - 1 - index
            )
        }
    }

    private static func inCycle(_ score: SymptomScore, _ cycle: LoggedCycle) -> Bool {
        let day = DateKeys.toDateKey(score.date)
        return day >= cycle.start && day <= cycle.end
    }

    private static func points(
        _ scores: [SymptomScore],
        id: String,
        cycle: TrendCycle
    ) -> [SymptomCyclePoint] {
        var byDay: [Int: SymptomCyclePoint] = [:]
        for row in scores where row.id == id && row.severity >= 1 {
            let date = DateKeys.toDateKey(row.date)
            if date < cycle.start || date > cycle.end { continue }
            let day = DateKeys.differenceInCalendarDays(fromKey: cycle.start, toKey: date) + 1
            if day < 1 { continue }
            byDay[day] = SymptomCyclePoint(cycleDay: day, date: date, severity: row.severity)
        }
        return byDay.values.sorted { $0.cycleDay < $1.cycleDay }
    }

    private static func dayCountsById(
        _ scores: [SymptomScore],
        from: String,
        to: String
    ) -> [String: Int] {
        var days: [String: Set<String>] = [:]
        for row in scores where row.severity >= 1 {
            let day = DateKeys.toDateKey(row.date)
            if day < from || day > to { continue }
            days[row.id, default: []].insert(day)
        }
        return days.mapValues(\.count)
    }

    private static func directoryIndex(_ id: String, _ directory: SymptomDirectory) -> Int {
        directory.index(of: id) ?? Int.max
    }

    private static func marks(
        in changes: [MedicationChange],
        cycles: [TrendCycle],
        curves: [SymptomCycleCurve]
    ) -> [SymptomChangeMark] {
        var out: [SymptomChangeMark] = []
        for cycle in cycles {
            let curveDays = Set(
                curves.first { $0.cycleStart == cycle.start }?.points.map(\.cycleDay) ?? []
            )
            let inCycle = changes.filter { change in
                let day = DateKeys.toDateKey(change.effectiveDate)
                return day >= cycle.start && day <= cycle.end
            }
            for change in inCycle {
                let date = DateKeys.toDateKey(change.effectiveDate)
                let day = DateKeys.differenceInCalendarDays(fromKey: cycle.start, toKey: date) + 1
                guard day >= 1 else { continue }
                let severity = curves
                    .first { $0.cycleStart == cycle.start }?
                    .points.first { $0.cycleDay == day }?
                    .severity
                let onLine = severity != nil && (curveDays.contains(day - 1) || curveDays.contains(day + 1))
                let placement: ChangeMarkPlacement
                if onLine, let severity {
                    placement = .onCurve(severity)
                } else {
                    placement = .distinct
                }
                out.append(
                    SymptomChangeMark(
                        id: change.id,
                        cycleStart: cycle.start,
                        cycleDay: day,
                        effectiveDate: date,
                        nameSnapshot: change.nameSnapshot,
                        newValue: change.newValue,
                        field: change.field,
                        placement: placement
                    )
                )
            }
        }
        return out
    }
}
