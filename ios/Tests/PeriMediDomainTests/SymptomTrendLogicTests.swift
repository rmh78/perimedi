import XCTest
@testable import PeriMediDomain

final class SymptomTrendLogicTests: XCTestCase {
    private let settings = CycleSettings(averageCycleLength: 28, averagePeriodLength: 5)
    private let today = TrendsFixture.today

    private func chart(
        periods: [Period]? = nil,
        scores: [SymptomScore]? = nil,
        changes: [MedicationChange]? = nil,
        selectedIds: [String]? = nil,
        settings: CycleSettings? = nil,
        cycleCount: Int? = nil,
        today: String? = nil
    ) -> SymptomTrendChart? {
        let payload = TrendsFixture.payload()
        let result = SymptomTrendLogic.summarize(
            today: today ?? self.today,
            periods: periods ?? payload.periods,
            settings: settings ?? self.settings,
            scores: scores ?? payload.symptomScores,
            changes: changes ?? payload.medicationChanges,
            directory: .catalogOnly,
            selectedIds: selectedIds,
            cycleCount: cycleCount
        )
        guard case .chart(let chart) = result.kind else { return nil }
        return chart
    }

    func testNoPeriodHistoryNeedsCycles() {
        let result = SymptomTrendLogic.summarize(
            today: today,
            periods: [],
            settings: settings,
            scores: [],
            changes: [],
            directory: .catalogOnly)
        XCTAssertEqual(result.kind, .needCycles)
    }

    func testTrackingOffIsHidden() {
        var off = settings
        off.tracksPeriods = false
        let result = SymptomTrendLogic.summarize(
            today: today,
            periods: TrendsFixture.payload().periods,
            settings: off,
            scores: TrendsFixture.payload().symptomScores,
            changes: [],
            directory: .catalogOnly)
        XCTAssertEqual(result.kind, .hidden)
    }

    func testNoScoresInLoggedCycles() {
        let result = SymptomTrendLogic.summarize(
            today: today,
            periods: [Period(id: "p1", startDate: "2026-03-01", endDate: "2026-03-05")],
            settings: settings,
            scores: [],
            changes: [],
            directory: .catalogOnly)
        XCTAssertEqual(result.kind, .noScores)
    }

    func testPredictedStartsDoNotSplitCycles() {
        let periods = [
            Period(id: "p0", startDate: "2026-02-01"),
            Period(id: "p1", startDate: "2026-03-01"),
        ]
        let windows = CycleLogic.loggedCycleWindows(periods: periods, today: today)
        XCTAssertEqual(windows.map(\.start), ["2026-02-01", "2026-03-01"])
        XCTAssertEqual(windows[0].end, "2026-02-28")
        XCTAssertEqual(windows[1].end, today)
    }

    func testDefaultShowsTheThreeNewestCycles() {
        let chart = chart()
        XCTAssertEqual(chart?.cycleCount, 3)
        XCTAssertEqual(chart?.cycles.map(\.start), [
            TrendsFixture.cycleA,
            TrendsFixture.cycleB,
            TrendsFixture.cycleC,
        ])
        XCTAssertFalse(chart?.cycles.contains { $0.start == TrendsFixture.emptyStart } ?? true)
        XCTAssertEqual(chart?.cycles.last?.end, today)
        XCTAssertEqual(chart?.maxCycleDay, 28)
    }

    func testRaisingTheCycleCountIncludesAnOlderEmptyCycle() {
        let chart = chart(cycleCount: 4)
        XCTAssertEqual(chart?.cycleCount, 4)
        XCTAssertEqual(chart?.cycles.map(\.start), [
            TrendsFixture.emptyStart,
            TrendsFixture.cycleA,
            TrendsFixture.cycleB,
            TrendsFixture.cycleC,
        ])
    }

    func testFewerCyclesThanChosenShowsAll() {
        let periods = [
            Period(id: "p0", startDate: "2026-02-01"),
            Period(id: "p1", startDate: "2026-03-01"),
        ]
        let scores = [
            SymptomScore(id: "hot_flash", date: "2026-03-02", severity: 2, loggedAt: "t"),
        ]
        let chart = chart(periods: periods, scores: scores, changes: [], cycleCount: 12)
        XCTAssertEqual(chart?.cycleCount, 12)
        XCTAssertEqual(chart?.cycles.map(\.start), ["2026-02-01", "2026-03-01"])
    }

    func testCycleCountClamps() {
        XCTAssertEqual(chart(cycleCount: 0)?.cycleCount, 1)
        XCTAssertEqual(chart(cycleCount: 99)?.cycleCount, 12)
    }

    func testTwelveCyclesIncludeTheOldestLoggedCycle() {
        let chart = chart(cycleCount: 12)
        XCTAssertEqual(chart?.cycles.count, 12)
        XCTAssertEqual(chart?.cycles.first?.start, TrendsFixture.olderStarts[0])
        XCTAssertEqual(chart?.cycles.last?.start, TrendsFixture.cycleC)
        let oldest = chart?.charts.first { $0.id == "hot_flash" }?
            .strips.first { $0.cycleStart == TrendsFixture.olderStarts[0] }
        XCTAssertEqual(oldest?.points.map(\.cycleDay), [2, 3])
    }

    func testNewestCycleKeepsItsPointsWhenAnOlderCycleIsAdded() {
        let three = chart()
        let four = chart(cycleCount: 4)
        let newest = TrendsFixture.cycleC
        XCTAssertEqual(three?.cycles.last?.start, newest)
        XCTAssertEqual(four?.cycles.last?.start, newest)
        let threePoints = three?.charts.first { $0.id == "hot_flash" }?
            .strips.first { $0.cycleStart == newest }?.points
        let fourPoints = four?.charts.first { $0.id == "hot_flash" }?
            .strips.first { $0.cycleStart == newest }?.points
        XCTAssertEqual(threePoints, fourPoints)
        XCTAssertEqual(four?.cycles.first?.start, TrendsFixture.emptyStart)
    }

    func testSharedAxisUsesTheLongestDisplayedCycle() {
        let periods = [
            Period(id: "p0", startDate: "2026-01-01"),
            Period(id: "p1", startDate: "2026-02-01"),
        ]
        let scores = [
            SymptomScore(id: "hot_flash", date: "2026-02-02", severity: 3, loggedAt: "t"),
        ]
        let chart = chart(
            periods: periods,
            scores: scores,
            changes: [],
            today: "2026-02-05"
        )
        XCTAssertEqual(chart?.cycles.map(\.dayCount), [31, 5])
        XCTAssertEqual(chart?.maxCycleDay, 31)
        let flash = chart?.charts.first { $0.id == "hot_flash" }
        XCTAssertEqual(flash?.strips.first { $0.cycleStart == "2026-01-01" }?.points, [])
        XCTAssertEqual(flash?.strips.first { $0.cycleStart == "2026-02-01" }?.points.first?.cycleDay, 2)
    }

    func testYIsStrengthOnTheCycleDay() {
        let chart = chart()
        let flash = chart?.charts.first { $0.id == "hot_flash" }
        let early = flash?.strips.first { $0.cycleStart == TrendsFixture.cycleA }?.points ?? []
        let later = flash?.strips.first { $0.cycleStart == TrendsFixture.cycleB }?.points ?? []
        XCTAssertEqual(early.map(\.cycleDay), [2, 3, 4, 5, 6, 7, 8, 9])
        XCTAssertTrue(early.allSatisfy { $0.severity == 1 })
        XCTAssertEqual(later.map(\.cycleDay), [3, 4])
        XCTAssertTrue(later.allSatisfy { $0.severity == 4 })
        XCTAssertFalse(early.contains { $0.severity == 0 })
    }

    func testHotFlashDoesNotUseEpisodeCount() {
        let chart = chart()
        let first = chart?.charts.first { $0.id == "hot_flash" }?
            .strips.first { $0.cycleStart == TrendsFixture.cycleA }?
            .points.first
        XCTAssertEqual(first?.severity, 1)
        XCTAssertNotEqual(first?.severity, 99)
    }

    func testGapIsNotAZero() {
        let chart = chart()
        let sleep = chart?.charts.first { $0.id == "sleep" }
        XCTAssertEqual(sleep?.strips.first { $0.cycleStart == TrendsFixture.cycleA }?.points, [])
        XCTAssertEqual(
            sleep?.strips.first { $0.cycleStart == TrendsFixture.cycleB }?.points.map(\.cycleDay),
            [5, 6, 7, 8]
        )
        let severities = sleep?.strips.flatMap(\.points).map(\.severity) ?? []
        XCTAssertFalse(severities.contains(0))
    }

    func testScoresBeforeTheFirstPeriodAreOmitted() {
        let periods = [Period(id: "p1", startDate: "2026-03-01")]
        let scores = [
            SymptomScore(id: "hot_flash", date: "2026-02-01", severity: 4, loggedAt: "t"),
            SymptomScore(id: "hot_flash", date: "2026-03-02", severity: 2, loggedAt: "t"),
        ]
        let chart = chart(periods: periods, scores: scores, changes: [])
        let points = chart?.charts.first?.strips.flatMap(\.points) ?? []
        XCTAssertEqual(points.map(\.date), ["2026-03-02"])
        XCTAssertEqual(points.first?.cycleDay, 2)
    }

    func testDefaultThreeAreMostLoggedDaysNotHighestMean() {
        let chart = chart()
        XCTAssertEqual(chart?.defaultIds, ["hot_flash", "mood", "sleep"])
        XCTAssertEqual(chart?.charts.map(\.id), ["hot_flash", "mood", "sleep"])
        XCTAssertFalse(chart?.charts.contains { $0.id == "joints" } ?? true)
        XCTAssertFalse(chart?.charts.contains { $0.id == "anxiety" } ?? true)
    }

    func testExplicitSelectionKeepsAddOrder() {
        let chart = chart(selectedIds: ["sleep", "hot_flash", "anxiety", "mood"])
        XCTAssertEqual(chart?.defaultIds, ["hot_flash", "mood", "sleep"])
        XCTAssertEqual(chart?.charts.map(\.id), ["sleep", "hot_flash", "anxiety", "mood"])
    }

    func testToggleAppendsAndRemovesWithoutACap() {
        let current = ["hot_flash", "mood", "sleep"]
        XCTAssertEqual(
            SymptomTrendLogic.toggling("sleep", in: current, directory: .catalogOnly),
            ["hot_flash", "mood"]
        )
        XCTAssertEqual(
            SymptomTrendLogic.toggling("anxiety", in: current, directory: .catalogOnly),
            ["hot_flash", "mood", "sleep", "anxiety"]
        )
    }

    func testEmptyExplicitSelectionDrawsNoCharts() {
        let chart = chart(selectedIds: [])
        XCTAssertEqual(chart?.charts, [])
        XCTAssertEqual(chart?.defaultIds, ["hot_flash", "mood", "sleep"])
        XCTAssertEqual(chart?.cycles.count, 3)
    }

    func testOneCycleHasOnePoint() {
        let periods = [Period(id: "p1", startDate: TrendsFixture.cycleC, endDate: "2026-03-05")]
        let scores = [
            SymptomScore(id: "hot_flash", date: "2026-03-02", severity: 3, loggedAt: "t"),
        ]
        let chart = chart(periods: periods, scores: scores, changes: [])
        XCTAssertEqual(chart?.cycles.count, 1)
        XCTAssertEqual(chart?.charts.first?.strips.first?.points.count, 1)
        XCTAssertEqual(chart?.charts.first?.strips.first?.points.first?.cycleDay, 2)
        XCTAssertEqual(chart?.charts.first?.strips.first?.points.first?.severity, 3)
    }

    func testDoseChangeOnAScoredDayKeepsTheScore() {
        let chart = chart()
        let mood = chart?.charts.first { $0.id == "mood" }
        let mark = mood?.marks.first { $0.id == "chg-dose" }
        XCTAssertEqual(mark?.cycleStart, TrendsFixture.cycleB)
        XCTAssertEqual(mark?.cycleDay, 10)
        let scored = mood?.strips.first { $0.cycleStart == TrendsFixture.cycleB }?
            .points.first { $0.cycleDay == 10 }
        XCTAssertEqual(scored?.severity, 2)
        XCTAssertEqual(mark?.nameSnapshot, TrendsFixture.doseMedName)
        XCTAssertEqual(mark?.newValue, TrendsFixture.doseNewValue)
    }

    func testDoseChangeOnAGapHasNoScore() {
        let chart = chart()
        let flash = chart?.charts.first { $0.id == "hot_flash" }
        XCTAssertEqual(flash?.marks.map(\.id), ["chg-dose", "chg-dose-2"])
        XCTAssertEqual(flash?.marks.map(\.cycleDay), [10, 8])
        for mark in flash?.marks ?? [] {
            let scored = flash?.strips.first { $0.cycleStart == mark.cycleStart }?
                .points.contains { $0.cycleDay == mark.cycleDay }
            XCTAssertEqual(scored, false)
        }
    }

    func testEachChangeInOneCycleGetsItsOwnMark() {
        let dose = MedicationChange(
            id: "dose",
            medicationId: "m",
            nameSnapshot: "Estrogel",
            field: .dose,
            previousValue: "1 pump",
            newValue: "2 pumps",
            effectiveDate: "2026-02-10",
            loggedAt: "t1"
        )
        let schedule = MedicationChange(
            id: "schedule",
            medicationId: "m",
            nameSnapshot: "Estrogel",
            field: .schedule,
            previousValue: "08:00",
            newValue: "21:00",
            effectiveDate: "2026-02-12",
            loggedAt: "t2"
        )
        let chart = chart(changes: [dose, schedule])
        let flash = chart?.charts.first { $0.id == "hot_flash" }
        XCTAssertEqual(flash?.marks.map(\.id), ["dose", "schedule"])
        XCTAssertEqual(flash?.marks.map(\.field), [.dose, .schedule])
        XCTAssertEqual(flash?.marks.map(\.cycleDay), [10, 12])
    }

    func testChangeOnASingleScoredDayKeepsTheScore() {
        let periods = [Period(id: "p1", startDate: "2026-03-01")]
        let scores = [
            SymptomScore(id: "hot_flash", date: "2026-03-04", severity: 3, loggedAt: "t"),
        ]
        let change = MedicationChange(
            id: "only",
            medicationId: "m",
            nameSnapshot: "Estrogel",
            field: .dose,
            previousValue: "1 pump",
            newValue: "2 pumps",
            effectiveDate: "2026-03-04",
            loggedAt: "t"
        )
        let chart = chart(periods: periods, scores: scores, changes: [change])
        XCTAssertEqual(chart?.charts.first?.marks.first?.cycleDay, 4)
        let point = chart?.charts.first?.strips.first?.points.first
        XCTAssertEqual(point?.cycleDay, 4)
        XCTAssertEqual(point?.severity, 3)
    }

    func testChangeBeforeTheFirstPeriodIsOmitted() {
        let early = MedicationChange(
            id: "old",
            medicationId: "m",
            nameSnapshot: "Estrogel",
            field: .dose,
            previousValue: "1 pump",
            newValue: "2 pumps",
            effectiveDate: "2025-11-01",
            loggedAt: "t"
        )
        let chart = chart(changes: [early])
        XCTAssertEqual(chart?.charts.flatMap(\.marks), [])
    }

    func testChangeOutsideTheDisplayedWindowIsOmitted() {
        let earlyCycle = MedicationChange(
            id: "old-cycle",
            medicationId: "m",
            nameSnapshot: "Estrogel",
            field: .dose,
            previousValue: "1 pump",
            newValue: "2 pumps",
            effectiveDate: "2025-12-10",
            loggedAt: "t"
        )
        let hidden = chart(changes: [earlyCycle])
        XCTAssertEqual(hidden?.charts.flatMap(\.marks), [])
        let shown = chart(changes: [earlyCycle], cycleCount: 4)
        XCTAssertEqual(shown?.charts.first?.marks.map(\.id), ["old-cycle"])
        XCTAssertEqual(shown?.charts.first?.marks.first?.cycleStart, TrendsFixture.emptyStart)
    }

    func testSampleShowsThreeCyclesByDefaultAndMoreWhenAsked() {
        let sample = SampleData.payload(now: DateKeys.parseDateKey(today)!)
        let windows = CycleLogic.loggedCycleWindows(periods: sample.periods, today: today)
        XCTAssertGreaterThanOrEqual(windows.count, 4)
        let result = SymptomTrendLogic.summarize(
            today: today,
            periods: sample.periods,
            settings: sample.cycleSettings,
            scores: sample.symptomScores,
            changes: sample.medicationChanges,
            directory: .catalogOnly)
        guard case .chart(let chart) = result.kind else {
            return XCTFail("expected chart, got \(result.kind)")
        }
        XCTAssertEqual(chart.cycles.count, 3)
        let wide = SymptomTrendLogic.summarize(
            today: today,
            periods: sample.periods,
            settings: sample.cycleSettings,
            scores: sample.symptomScores,
            changes: sample.medicationChanges,
            directory: .catalogOnly,
            cycleCount: 12
        )
        guard case .chart(let wideChart) = wide.kind else {
            return XCTFail("expected chart")
        }
        XCTAssertGreaterThanOrEqual(wideChart.cycles.count, 4)
    }

    func testDayStatsLastWriteWins() {
        let scores = [
            SymptomScore(id: "hot_flash", date: "2026-02-10", severity: 2, loggedAt: "t"),
            SymptomScore(id: "hot_flash", date: "2026-02-10", severity: 4, loggedAt: "t"),
        ]
        let stats = SymptomTrendLogic.dayStats(
            scores, id: "hot_flash", from: "2026-02-01", to: "2026-02-28"
        )
        XCTAssertEqual(stats?.dayCount, 1)
        XCTAssertEqual(stats?.meanIntensity, 4)
    }

    func testDayStatsSeverityZeroDoesNotEraseEarlierScore() {
        let scores = [
            SymptomScore(id: "hot_flash", date: "2026-02-10", severity: 3, loggedAt: "t"),
            SymptomScore(id: "hot_flash", date: "2026-02-10", severity: 0, loggedAt: "t"),
        ]
        let stats = SymptomTrendLogic.dayStats(
            scores, id: "hot_flash", from: "2026-02-01", to: "2026-02-28"
        )
        XCTAssertEqual(stats?.dayCount, 1)
        XCTAssertEqual(stats?.meanIntensity, 3)
    }

    func testDayStatsIgnoresCount() {
        let scores = [
            SymptomScore(id: "hot_flash", date: "2026-02-10", severity: 2, count: 12, loggedAt: "t"),
        ]
        let stats = SymptomTrendLogic.dayStats(
            scores, id: "hot_flash", from: "2026-02-01", to: "2026-02-28"
        )
        XCTAssertEqual(stats?.dayCount, 1)
        XCTAssertEqual(stats?.meanIntensity, 2)
    }

    func testDayStatsEmptyIsNil() {
        XCTAssertNil(
            SymptomTrendLogic.dayStats([], id: "hot_flash", from: "2026-02-01", to: "2026-02-28")
        )
    }

    func testDayStatsSeverityZeroOnlyIsNil() {
        let scores = [
            SymptomScore(id: "hot_flash", date: "2026-02-10", severity: 0, loggedAt: "t"),
        ]
        XCTAssertNil(
            SymptomTrendLogic.dayStats(
                scores, id: "hot_flash", from: "2026-02-01", to: "2026-02-28"
            )
        )
    }

    func testDayStatsFromAfterToIsNil() {
        let scores = [
            SymptomScore(id: "hot_flash", date: "2026-02-10", severity: 2, loggedAt: "t"),
        ]
        XCTAssertNil(
            SymptomTrendLogic.dayStats(
                scores, id: "hot_flash", from: "2026-02-28", to: "2026-02-01"
            )
        )
    }

    func testDayStatsInclusiveBounds() {
        let scores = [
            SymptomScore(id: "hot_flash", date: "2026-01-31", severity: 1, loggedAt: "t"),
            SymptomScore(id: "hot_flash", date: "2026-02-01", severity: 2, loggedAt: "t"),
            SymptomScore(id: "hot_flash", date: "2026-02-28", severity: 4, loggedAt: "t"),
            SymptomScore(id: "hot_flash", date: "2026-03-01", severity: 3, loggedAt: "t"),
        ]
        let stats = SymptomTrendLogic.dayStats(
            scores, id: "hot_flash", from: "2026-02-01", to: "2026-02-28"
        )
        XCTAssertEqual(stats?.dayCount, 2)
        XCTAssertEqual(stats?.meanIntensity, 3)
    }
}
