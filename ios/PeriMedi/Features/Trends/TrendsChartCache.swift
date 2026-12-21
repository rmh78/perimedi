import Foundation
import PeriMediDomain

struct TrendsChartCacheKey: Equatable {
    var today: String
    var periods: [Period]
    var settings: CycleSettings
    var scores: [SymptomScore]
    var changes: [MedicationChange]
    var directory: SymptomDirectory
    var selectedIds: [String]?
    var cycleCount: Int?
}

struct TrendsStripIndex: Equatable {
    var points: [Int: SymptomCyclePoint]
    var marks: [Int: [SymptomChangeMark]]
}

struct TrendsSymptomIndex: Equatable {
    var strips: [String: TrendsStripIndex]
}

struct TrendsChartIndex: Equatable {
    var symptoms: [String: TrendsSymptomIndex]

    static func build(_ chart: SymptomTrendChart) -> TrendsChartIndex {
        var symptoms: [String: TrendsSymptomIndex] = [:]
        for symptom in chart.charts {
            var strips: [String: TrendsStripIndex] = [:]
            for strip in symptom.strips {
                var points: [Int: SymptomCyclePoint] = [:]
                for point in strip.points {
                    points[point.cycleDay] = point
                }
                strips[strip.cycleStart] = TrendsStripIndex(points: points, marks: [:])
            }
            for mark in symptom.marks {
                var strip = strips[mark.cycleStart] ?? TrendsStripIndex(points: [:], marks: [:])
                var dayMarks = strip.marks[mark.cycleDay] ?? []
                dayMarks.append(mark)
                strip.marks[mark.cycleDay] = dayMarks
                strips[mark.cycleStart] = strip
            }
            symptoms[symptom.id] = TrendsSymptomIndex(strips: strips)
        }
        return TrendsChartIndex(symptoms: symptoms)
    }

    func strip(symptomId: String, cycleStart: String) -> TrendsStripIndex {
        symptoms[symptomId]?.strips[cycleStart] ?? TrendsStripIndex(points: [:], marks: [:])
    }
}

struct TrendsChartPacked: Equatable {
    var result: SymptomTrendResult
    var index: TrendsChartIndex

    var chart: SymptomTrendChart? {
        if case .chart(let chart) = result.kind { return chart }
        return nil
    }
}

/// Holds the last Trends summary so a day change does not rebuild it.
final class TrendsChartCacheBox {
    private var key: TrendsChartCacheKey?
    private var packed: TrendsChartPacked?
    private(set) var builds = 0

    func packed(for key: TrendsChartCacheKey, build: () -> TrendsChartPacked) -> TrendsChartPacked {
        if self.key == key, let packed {
            return packed
        }
        let next = build()
        self.key = key
        packed = next
        builds += 1
        return next
    }
}

@MainActor
@Observable
final class TrendsDaySelection {
    var selectedDay: Int?

    func tap(_ day: Int) {
        selectedDay = TrendsStyle.toggleDay(selectedDay, day: day)
    }

    func scrub(to day: Int) {
        if selectedDay != day {
            selectedDay = day
        }
    }

    func clear() {
        selectedDay = nil
    }

    func reconcile(chartCount: Int, maxDay: Int) {
        selectedDay = TrendsStyle.reconcileDay(selectedDay, chartCount: chartCount, maxDay: maxDay)
    }

    func shown(chartCount: Int, maxDay: Int) -> Int? {
        TrendsStyle.reconcileDay(selectedDay, chartCount: chartCount, maxDay: maxDay)
    }
}

enum TrendsChartCache {
    static func key(
        today: String,
        periods: [Period],
        settings: CycleSettings,
        scores: [SymptomScore],
        changes: [MedicationChange],
        directory: SymptomDirectory,
        selectedIds: [String]?,
        cycleCount: Int?
    ) -> TrendsChartCacheKey {
        TrendsChartCacheKey(
            today: today,
            periods: periods,
            settings: settings,
            scores: scores,
            changes: changes,
            directory: directory,
            selectedIds: selectedIds,
            cycleCount: cycleCount
        )
    }

    static func pack(
        today: String,
        periods: [Period],
        settings: CycleSettings,
        scores: [SymptomScore],
        changes: [MedicationChange],
        directory: SymptomDirectory,
        selectedIds: [String]?,
        cycleCount: Int?
    ) -> TrendsChartPacked {
        let result = SymptomTrendLogic.summarize(
            today: today,
            periods: periods,
            settings: settings,
            scores: scores,
            changes: changes,
            directory: directory,
            selectedIds: selectedIds,
            cycleCount: cycleCount
        )
        let index: TrendsChartIndex
        if case .chart(let chart) = result.kind {
            index = TrendsChartIndex.build(chart)
        } else {
            index = TrendsChartIndex(symptoms: [:])
        }
        return TrendsChartPacked(result: result, index: index)
    }
}
