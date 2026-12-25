import XCTest
@testable import PeriMediDomain

final class TrendsDayInspectorLogicTests: XCTestCase {
    func testSymptomsLineUsesMinMaxAndLoggedOverReaching() {
        let tallies = [
            TrendsDayInspectorLogic.tally(
                day: 7,
                symptom: hotFlash(),
                cycles: threeCycles(),
                name: "Hot flushes"
            ),
            TrendsDayInspectorLogic.tally(
                day: 7,
                symptom: sleep(),
                cycles: threeCycles(),
                name: "Sleep"
            ),
            TrendsDayInspectorLogic.tally(
                day: 7,
                symptom: mood(),
                cycles: threeCycles(),
                name: "Low mood"
            ),
        ]
        XCTAssertEqual(tallies[0].strengths.sorted(), [1, 2])
        XCTAssertEqual(tallies[0].loggedCount, 2)
        XCTAssertEqual(tallies[0].reachingCount, 3)
        XCTAssertEqual(
            TrendsDayInspectorLogic.symptomsLine(tallies),
            "Hot flushes 1–2 (2/3) · Sleep 3–4 (2/3) · Low mood — (0/3)"
        )
    }

    func testGermanNamesKeepTheSameNeutralShape() {
        let tallies = [
            TrendsDayInspectorLogic.tally(
                day: 7,
                symptom: hotFlash(),
                cycles: threeCycles(),
                name: "Hitzewallungen"
            ),
            TrendsDayInspectorLogic.tally(
                day: 7,
                symptom: sleep(),
                cycles: threeCycles(),
                name: "Schlaf"
            ),
            TrendsDayInspectorLogic.tally(
                day: 7,
                symptom: mood(),
                cycles: threeCycles(),
                name: "Niedrige Stimmung"
            ),
        ]
        XCTAssertEqual(
            TrendsDayInspectorLogic.symptomsLine(tallies),
            "Hitzewallungen 1–2 (2/3) · Schlaf 3–4 (2/3) · Niedrige Stimmung — (0/3)"
        )
    }

    func testASingleLoggedStrengthDoesNotUseARange() {
        let tally = TrendsDaySymptomTally(
            symptomId: "sleep",
            name: "Sleep",
            strengths: [2, 2],
            reachingCount: 3
        )
        XCTAssertEqual(TrendsDayInspectorLogic.symptomPiece(tally), "Sleep 2 (2/3)")
    }

    func testSymptomSlotReservesOneLineThenTwo() {
        XCTAssertEqual(TrendsDayInspectorLogic.symptomLineLimit(selectedCount: 0), 1)
        XCTAssertEqual(TrendsDayInspectorLogic.symptomLineLimit(selectedCount: 1), 1)
        XCTAssertEqual(TrendsDayInspectorLogic.symptomLineLimit(selectedCount: 2), 2)
        XCTAssertEqual(TrendsDayInspectorLogic.symptomLineLimit(selectedCount: 4), 2)
    }

    func testThreeFittingChipsKeepEveryChip() {
        let widths = [90.0, 80.0, 70.0]
        XCTAssertEqual(
            TrendsDayInspectorLogic.visibleSymptomChipCount(
                chipWidths: widths,
                overflowWidths: [24, 24, 24],
                availableWidth: 200,
                spacing: 8,
                lineLimit: 2
            ),
            3
        )
    }

    func testFourChipsThatNeedThreeLinesHideTheOverflowCount() {
        let widths = [120.0, 120.0, 120.0, 120.0]
        let visible = TrendsDayInspectorLogic.visibleSymptomChipCount(
            chipWidths: widths,
            overflowWidths: [24, 24, 28, 28],
            availableWidth: 200,
            spacing: 8,
            lineLimit: 2
        )
        XCTAssertEqual(visible, 2)
        XCTAssertEqual(widths.count - visible, 2)
        XCTAssertLessThanOrEqual(
            TrendsDayInspectorLogic.wrappedLineCount(
                widths: Array(widths.prefix(visible)) + [24],
                availableWidth: 200,
                spacing: 8
            ),
            2
        )
    }

    func testASingleReservedLineKeepsOneChipAndTheOverflowCount() {
        let visible = TrendsDayInspectorLogic.visibleSymptomChipCount(
            chipWidths: [90, 90],
            overflowWidths: [24, 24],
            availableWidth: 140,
            spacing: 8,
            lineLimit: 1
        )
        XCTAssertEqual(visible, 1)
    }

    func testSheetRowsAreNewestFirstAndNameMissingCycles() {
        let rows = TrendsDayInspectorLogic.symptomCycleRows(
            day: 7,
            symptom: hotFlash(),
            cycles: threeCycles()
        )
        XCTAssertEqual(rows.map(\.cycleStart), ["2026-03-01", "2026-02-01", "2026-01-04"])
        XCTAssertEqual(rows.map(\.strength), [2, nil, 1])
        XCTAssertFalse(TrendsDayInspectorLogic.symptomHasNoEntries(rows))
        XCTAssertTrue(
            TrendsDayInspectorLogic.symptomHasNoEntries([
                TrendsDaySymptomCycleRow(cycleStart: "2026-03-01", strength: nil),
                TrendsDaySymptomCycleRow(cycleStart: "2026-02-01", strength: nil),
            ])
        )
    }

    func testCyclesShorterThanTheDayAreOmittedFromTheTally() {
        let cycles = [
            TrendCycle(start: "2026-02-01", end: "2026-02-05", dayCount: 5),
            TrendCycle(start: "2026-03-01", end: "2026-03-15", dayCount: 15),
        ]
        let tally = TrendsDayInspectorLogic.tally(
            day: 7,
            symptom: hotFlash(),
            cycles: cycles,
            name: "Hot flushes"
        )
        XCTAssertEqual(tally.reachingCount, 1)
        XCTAssertEqual(tally.strengths, [2])
        XCTAssertEqual(TrendsDayInspectorLogic.symptomPiece(tally), "Hot flushes 2 (1/1)")
    }

    func testChangeMarksOnTheDayAreUnique() {
        let mark = SymptomChangeMark(
            id: "chg",
            cycleStart: "2026-02-01",
            cycleDay: 10,
            effectiveDate: "2026-02-10",
            nameSnapshot: "Estrogel",
            newValue: "2 pumps",
            field: .dose
        )
        let charts = [
            SymptomDayChart(id: "hot_flash", strips: [], marks: [mark]),
            SymptomDayChart(id: "sleep", strips: [], marks: [mark]),
        ]
        XCTAssertEqual(TrendsDayInspectorLogic.changeMarks(day: 10, charts: charts).map(\.id), ["chg"])
        XCTAssertTrue(TrendsDayInspectorLogic.changeMarks(day: 7, charts: charts).isEmpty)
    }

    private func threeCycles() -> [TrendCycle] {
        [
            TrendCycle(start: "2026-01-04", end: "2026-01-31", dayCount: 28),
            TrendCycle(start: "2026-02-01", end: "2026-02-28", dayCount: 28),
            TrendCycle(start: "2026-03-01", end: "2026-03-15", dayCount: 15),
        ]
    }

    private func hotFlash() -> SymptomDayChart {
        SymptomDayChart(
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
            marks: []
        )
    }

    private func sleep() -> SymptomDayChart {
        SymptomDayChart(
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
            marks: []
        )
    }

    private func mood() -> SymptomDayChart {
        SymptomDayChart(
            id: "mood",
            strips: threeCycles().map { SymptomCycleStrip(cycleStart: $0.start, points: []) },
            marks: []
        )
    }
}
