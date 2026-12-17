import XCTest
@testable import PeriMedi

final class TrendsDayRulerTests: XCTestCase {
    func testTappingTheSameBarClearsTheSelection() {
        let first = TrendsStyle.toggle(nil, symptomId: "hot_flash", cycleStart: "2026-03-01", day: 2)
        XCTAssertEqual(
            first,
            TrendsBarTarget(symptomId: "hot_flash", cycleStart: "2026-03-01", day: 2)
        )
        XCTAssertNil(
            TrendsStyle.toggle(first, symptomId: "hot_flash", cycleStart: "2026-03-01", day: 2)
        )
    }

    func testADifferentBarMovesTheSelection() {
        let current = TrendsBarTarget(symptomId: "hot_flash", cycleStart: "2026-03-01", day: 2)
        let next = TrendsStyle.toggle(current, symptomId: "sleep", cycleStart: "2026-03-01", day: 7)
        XCTAssertEqual(
            next,
            TrendsBarTarget(symptomId: "sleep", cycleStart: "2026-03-01", day: 7)
        )
    }

    func testAWiderCycleCountKeepsAVisibleSelection() {
        let selected = TrendsBarTarget(symptomId: "sleep", cycleStart: "2026-03-01", day: 7)
        let kept = TrendsStyle.reconcile(
            selected,
            symptomIds: ["hot_flash", "mood", "sleep"],
            cycleStarts: ["2025-04-27", "2026-02-01", "2026-03-01"],
            maxDay: 31
        )
        XCTAssertEqual(kept, selected)
    }

    func testHidingTheSymptomOrCycleClearsTheSelection() {
        let selected = TrendsBarTarget(symptomId: "sleep", cycleStart: "2026-01-04", day: 7)
        XCTAssertNil(
            TrendsStyle.reconcile(
                selected,
                symptomIds: ["hot_flash", "mood"],
                cycleStarts: ["2026-01-04", "2026-03-01"],
                maxDay: 31
            )
        )
        XCTAssertNil(
            TrendsStyle.reconcile(
                selected,
                symptomIds: ["hot_flash", "mood", "sleep"],
                cycleStarts: ["2026-02-01", "2026-03-01"],
                maxDay: 31
            )
        )
        XCTAssertNil(
            TrendsStyle.reconcile(
                selected,
                symptomIds: ["sleep"],
                cycleStarts: ["2026-01-04"],
                maxDay: 6
            )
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

    func testTheGuideUsesTheSpecifiedStroke() {
        XCTAssertEqual(TrendsStyle.rulerStroke, 1.25 as CGFloat)
        XCTAssertEqual(TrendsStyle.rulerDash, [4, 3] as [CGFloat])
        XCTAssertEqual(TrendsStyle.rulerOpacity, 0.55, accuracy: 0.0001)
        XCTAssertGreaterThan(TrendsStyle.rulerGuideHeight, 120)
    }
}
