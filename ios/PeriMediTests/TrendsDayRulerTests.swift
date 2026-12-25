import XCTest
import PeriMediDomain
@testable import PeriMedi

final class TrendsDayRulerTests: XCTestCase {
    func testTappingTheSelectedDayClearsIt() {
        XCTAssertEqual(TrendsStyle.toggleDay(nil, day: 7), 7)
        XCTAssertNil(TrendsStyle.toggleDay(7, day: 7))
    }

    func testADifferentDayMovesTheSelection() {
        XCTAssertEqual(TrendsStyle.toggleDay(2, day: 7), 7)
        XCTAssertEqual(TrendsStyle.toggleDay(7, day: 2), 2)
    }

    func testAWiderCycleCountKeepsTheDay() {
        XCTAssertEqual(TrendsStyle.reconcileDay(7, chartCount: 3, maxDay: 31), 7)
    }

    func testTheDayStaysWhenOtherChartsRemain() {
        XCTAssertEqual(TrendsStyle.reconcileDay(7, chartCount: 2, maxDay: 28), 7)
    }

    func testNoChartsOrAShortAxisClearsTheDay() {
        XCTAssertNil(TrendsStyle.reconcileDay(7, chartCount: 0, maxDay: 31))
        XCTAssertNil(TrendsStyle.reconcileDay(7, chartCount: 1, maxDay: 6))
        XCTAssertNil(TrendsStyle.reconcileDay(nil, chartCount: 2, maxDay: 28))
    }

    func testDayLinesListEveryMatchingCycleNewestFirst() {
        let cycles = [
            TrendCycle(start: "2026-01-04", end: "2026-01-31", dayCount: 28),
            TrendCycle(start: "2026-02-01", end: "2026-02-28", dayCount: 28),
            TrendCycle(start: "2026-03-01", end: "2026-03-15", dayCount: 15),
        ]
        let hotFlash = SymptomDayChart(
            id: "hot_flash",
            strips: [
                SymptomCycleStrip(cycleStart: "2026-01-04", points: [
                    SymptomCyclePoint(cycleDay: 7, date: "2026-01-10", severity: 1),
                ]),
                SymptomCycleStrip(cycleStart: "2026-02-01", points: []),
                SymptomCycleStrip(cycleStart: "2026-03-01", points: [
                    SymptomCyclePoint(cycleDay: 7, date: "2026-03-07", severity: 2),
                ]),
            ],
            marks: [
                SymptomChangeMark(
                    id: "chg",
                    cycleStart: "2026-02-01",
                    cycleDay: 10,
                    effectiveDate: "2026-02-10",
                    nameSnapshot: "Estrogel",
                    newValue: "2 pumps",
                    field: .dose
                ),
            ]
        )
        let sleep = SymptomDayChart(
            id: "sleep",
            strips: [
                SymptomCycleStrip(cycleStart: "2026-01-04", points: []),
                SymptomCycleStrip(cycleStart: "2026-02-01", points: [
                    SymptomCyclePoint(cycleDay: 7, date: "2026-02-07", severity: 3),
                ]),
                SymptomCycleStrip(cycleStart: "2026-03-01", points: [
                    SymptomCyclePoint(cycleDay: 7, date: "2026-03-07", severity: 4),
                ]),
            ],
            marks: hotFlash.marks
        )
        let mood = SymptomDayChart(
            id: "mood",
            strips: cycles.map { SymptomCycleStrip(cycleStart: $0.start, points: []) },
            marks: []
        )

        let hotDay7 = TrendsStyle.dayLines(day: 7, symptom: hotFlash, cycles: cycles)
        XCTAssertEqual(hotDay7.map(\.cycleStart), ["2026-03-01", "2026-01-04"])
        XCTAssertEqual(hotDay7.map(\.strength), [2, 1])
        XCTAssertTrue(hotDay7.allSatisfy { $0.marks.isEmpty })

        let sleepDay7 = TrendsStyle.dayLines(day: 7, symptom: sleep, cycles: cycles)
        XCTAssertEqual(sleepDay7.map(\.cycleStart), ["2026-03-01", "2026-02-01"])
        XCTAssertEqual(sleepDay7.map(\.strength), [4, 3])

        XCTAssertTrue(TrendsStyle.dayLines(day: 7, symptom: mood, cycles: cycles).isEmpty)

        let hotDay10 = TrendsStyle.dayLines(day: 10, symptom: hotFlash, cycles: cycles)
        XCTAssertEqual(hotDay10.map(\.cycleStart), ["2026-02-01"])
        XCTAssertNil(hotDay10.first?.strength)
        XCTAssertEqual(hotDay10.first?.marks.map(\.id), ["chg"])
    }

    func testOutlinesFollowScoresAndChangeColumnsOnTheSelectedDay() {
        XCTAssertTrue(TrendsStyle.outlinesScore(day: 7, selectedDay: 7, hasScore: true))
        XCTAssertFalse(TrendsStyle.outlinesScore(day: 3, selectedDay: 7, hasScore: true))
        XCTAssertFalse(TrendsStyle.outlinesScore(day: 7, selectedDay: 7, hasScore: false))
        XCTAssertFalse(TrendsStyle.outlinesScore(day: 7, selectedDay: nil, hasScore: true))
        XCTAssertTrue(
            TrendsStyle.outlinesChangeColumn(day: 10, selectedDay: 10, hasScore: false, hasChange: true)
        )
        XCTAssertFalse(
            TrendsStyle.outlinesChangeColumn(day: 10, selectedDay: 10, hasScore: true, hasChange: true)
        )
        XCTAssertFalse(
            TrendsStyle.outlinesChangeColumn(day: 4, selectedDay: 10, hasScore: false, hasChange: false)
        )
    }

    func testTheRulerRunsThroughEveryCardAndTheGap() {
        let segments = TrendsStyle.rulerSegments([
            TrendsRulerSpan(minY: 220, maxY: 400),
            TrendsRulerSpan(minY: 0, maxY: 200),
        ])
        XCTAssertEqual(
            segments,
            [
                TrendsRulerSegment(minY: 0, maxY: 200),
                TrendsRulerSegment(minY: 200, maxY: 220),
                TrendsRulerSegment(minY: 220, maxY: 400),
            ]
        )
    }

    func testTheRulerUsesTheSameCenterOnEveryCard() {
        let width: CGFloat = 280
        let origin: CGFloat = 72
        let hotFlash = TrendsStyle.dayCenterX(plotMinX: origin, plotWidth: width, day: 7, maxDay: 28)
        let sleep = TrendsStyle.dayCenterX(plotMinX: origin, plotWidth: width, day: 7, maxDay: 28)
        XCTAssertEqual(hotFlash, sleep)
        let slot = width / 28
        XCTAssertEqual(hotFlash, origin + slot * 6.5, accuracy: 0.001)
        let first = TrendsStyle.dayCenterX(plotMinX: origin, plotWidth: width, day: 1, maxDay: 28)
        let last = TrendsStyle.dayCenterX(plotMinX: origin, plotWidth: width, day: 28, maxDay: 28)
        XCTAssertEqual(first, origin + slot / 2, accuracy: 0.001)
        XCTAssertEqual(last, origin + width - slot / 2, accuracy: 0.001)
    }

    func testTheStackLaneAndTheCardLaneShareOnePlot() {
        let stack: CGFloat = 360
        let label: CGFloat = 64
        let inset: CGFloat = 8
        let gap: CGFloat = 4
        let outer = TrendsStyle.plotLane(
            containerWidth: stack,
            labelWidth: label,
            inset: inset,
            gap: gap
        )
        let inner = TrendsStyle.plotLane(
            containerWidth: stack - inset * 2,
            labelWidth: label,
            inset: 0,
            gap: gap
        )
        XCTAssertEqual(outer.width, inner.width, accuracy: 0.001)
        XCTAssertEqual(outer.minX, inner.minX + inset, accuracy: 0.001)
        XCTAssertGreaterThan(outer.width, 0)
    }

    func testTheBadgeStaysInsideThePlotOnTheEndDays() {
        let plotMin: CGFloat = 80
        let plotWidth: CGFloat = 240
        let badge: CGFloat = 52
        let dayOne = TrendsStyle.dayCenterX(plotMinX: plotMin, plotWidth: plotWidth, day: 1, maxDay: 28)
        let dayLast = TrendsStyle.dayCenterX(plotMinX: plotMin, plotWidth: plotWidth, day: 28, maxDay: 28)
        let firstOrigin = TrendsStyle.clampedBadgeMinX(
            centerX: dayOne,
            badgeWidth: badge,
            plotMinX: plotMin,
            plotWidth: plotWidth
        )
        let lastOrigin = TrendsStyle.clampedBadgeMinX(
            centerX: dayLast,
            badgeWidth: badge,
            plotMinX: plotMin,
            plotWidth: plotWidth
        )
        XCTAssertEqual(firstOrigin, plotMin)
        XCTAssertEqual(lastOrigin, plotMin + plotWidth - badge)
        XCTAssertGreaterThanOrEqual(firstOrigin, plotMin)
        XCTAssertLessThanOrEqual(lastOrigin + badge, plotMin + plotWidth)
    }

    func testSelectedDayBarsReadFullAndTheOthersReadCalmer() {
        XCTAssertEqual(TrendsStyle.barOpacity(age: 0, day: 7, selectedDay: nil), TrendsStyle.newestBarOpacity)
        XCTAssertEqual(TrendsStyle.barOpacity(age: 2, day: 7, selectedDay: nil), TrendsStyle.olderBarOpacity)
        XCTAssertEqual(TrendsStyle.barOpacity(age: 2, day: 7, selectedDay: 7), TrendsStyle.selectedDayOpacity)
        XCTAssertEqual(TrendsStyle.selectedDayOpacity, 1.0)
        let calmerNewest = TrendsStyle.barOpacity(age: 0, day: 3, selectedDay: 7)
        let calmerOlder = TrendsStyle.barOpacity(age: 2, day: 3, selectedDay: 7)
        XCTAssertLessThan(calmerNewest, TrendsStyle.newestBarOpacity)
        XCTAssertLessThan(calmerOlder, TrendsStyle.olderBarOpacity)
        XCTAssertGreaterThan(calmerNewest, calmerOlder)
    }

    func testBarsKeepAThinGapAndUseMostOfTheColumn() {
        let slot: CGFloat = 10
        let width = TrendsStyle.barWidth(slot: slot)
        XCTAssertGreaterThan(width, slot * 0.55)
        XCTAssertEqual(slot - width, 2)
        XCTAssertLessThan(width, slot)
    }

    func testAHorizontalDragMapsToTheDayUnderTheFinger() {
        let slot: CGFloat = 10
        XCTAssertEqual(TrendsStyle.day(at: 0, slot: slot, maxDay: 28), 1)
        XCTAssertEqual(TrendsStyle.day(at: slot * 6.5, slot: slot, maxDay: 28), 7)
        XCTAssertEqual(TrendsStyle.day(at: slot * 40, slot: slot, maxDay: 28), 28)
        XCTAssertEqual(TrendsStyle.day(at: -4, slot: slot, maxDay: 28), 1)
        XCTAssertTrue(TrendsStyle.claimsHorizontalScrub(dx: 24, dy: 4))
        XCTAssertFalse(TrendsStyle.claimsHorizontalScrub(dx: 4, dy: 24))
    }

    func testAScrubKeepsTheDayWhenTheFingerLeavesTheStrip() {
        let plotMinX: CGFloat = 40
        let slot: CGFloat = 10
        XCTAssertEqual(
            TrendsStyle.scrubDay(fingerX: plotMinX + slot * 6.5, plotMinX: plotMinX, slot: slot, maxDay: 28),
            7
        )
        XCTAssertEqual(
            TrendsStyle.scrubDay(fingerX: plotMinX + slot * 11.2, plotMinX: plotMinX, slot: slot, maxDay: 28),
            12
        )
        XCTAssertEqual(
            TrendsStyle.scrubDay(fingerX: plotMinX - 8, plotMinX: plotMinX, slot: slot, maxDay: 28),
            1
        )
        XCTAssertEqual(
            TrendsStyle.scrubDay(fingerX: plotMinX + slot * 40, plotMinX: plotMinX, slot: slot, maxDay: 28),
            28
        )
    }

    func testTheChartCacheRebuildsOnlyWhenTheKeyChanges() {
        let payload = TrendsFixture.payload()
        let key = TrendsChartCache.key(
            today: TrendsFixture.today,
            periods: payload.periods,
            settings: payload.cycleSettings,
            scores: payload.symptomScores,
            changes: payload.medicationChanges,
            directory: SymptomDirectory.restored(payload.customSymptoms),
            selectedIds: nil,
            selectedMedicationIds: [],
            medications: payload.medications,
            doseLogs: payload.doseLogs,
            cycleCount: 3
        )
        let box = TrendsChartCacheBox()
        let first = box.packed(for: key) {
            TrendsChartCache.pack(
                today: key.today,
                periods: key.periods,
                settings: key.settings,
                scores: key.scores,
                changes: key.changes,
                directory: key.directory,
                selectedIds: key.selectedIds,
                selectedMedicationIds: key.selectedMedicationIds,
                medications: key.medications,
                doseLogs: key.doseLogs,
                cycleCount: key.cycleCount
            )
        }
        let second = box.packed(for: key) {
            XCTFail("same key rebuilt the chart")
            return first
        }
        XCTAssertEqual(first, second)
        XCTAssertEqual(box.builds, 1)
        guard case .chart(let chart) = first.result.kind else {
            return XCTFail("fixture should draw a chart")
        }
        let sleep = first.index.strip(symptomId: "sleep", cycleStart: TrendsFixture.cycleC)
        XCTAssertEqual(sleep.points[7]?.severity, 4)
        let hot = first.index.strip(symptomId: "hot_flash", cycleStart: TrendsFixture.cycleB)
        XCTAssertEqual(hot.marks[10]?.map(\.id), ["chg-dose"])
        XCTAssertEqual(chart.charts.map(\.id), ["hot_flash", "mood", "sleep"])
    }

    @MainActor
    func testSelectingADayDoesNotRebuildTheChartCache() {
        let payload = TrendsFixture.payload()
        let key = TrendsChartCache.key(
            today: TrendsFixture.today,
            periods: payload.periods,
            settings: payload.cycleSettings,
            scores: payload.symptomScores,
            changes: payload.medicationChanges,
            directory: SymptomDirectory.restored(payload.customSymptoms),
            selectedIds: nil,
            selectedMedicationIds: [],
            medications: payload.medications,
            doseLogs: payload.doseLogs,
            cycleCount: 3
        )
        let box = TrendsChartCacheBox()
        _ = box.packed(for: key) {
            TrendsChartCache.pack(
                today: key.today,
                periods: key.periods,
                settings: key.settings,
                scores: key.scores,
                changes: key.changes,
                directory: key.directory,
                selectedIds: key.selectedIds,
                selectedMedicationIds: key.selectedMedicationIds,
                medications: key.medications,
                doseLogs: key.doseLogs,
                cycleCount: key.cycleCount
            )
        }
        let selection = TrendsDaySelection()
        selection.tap(7)
        XCTAssertEqual(selection.selectedDay, 7)
        _ = box.packed(for: key) {
            XCTFail("selecting a day rebuilt the chart")
            return TrendsChartPacked(
                result: SymptomTrendResult(kind: .needCycles),
                index: TrendsChartIndex(symptoms: [:]),
                doses: [],
                doseIndex: [:]
            )
        }
        XCTAssertEqual(box.builds, 1)
        XCTAssertFalse(payload.doseLogs.isEmpty)
    }

    func testTheGuideUsesTheSpecifiedStroke() {
        XCTAssertEqual(TrendsStyle.rulerStroke, 1.25 as CGFloat)
        XCTAssertEqual(TrendsStyle.rulerDash, [4, 3] as [CGFloat])
        XCTAssertEqual(TrendsStyle.rulerOpacity, 0.55, accuracy: 0.0001)
    }
}
