import XCTest
@testable import PeriMediDomain

final class DoseTrendLogicTests: XCTestCase {
    private let cycle = TrendCycle(start: "2026-03-01", end: "2026-03-15", dayCount: 15)
    private let med = Medication(
        id: "m1",
        name: "Estrogel",
        form: .CREAM,
        doseLabel: "1 Hub (0.75 mg)",
        createdAt: "t"
    )

    func testClarificationBackfillsEarlierDaysOfTheSameDose() {
        let logs = [
            taken("2026-03-02", "1 Hub"),
            taken("2026-03-04", "1 Hub (0.75 mg)"),
        ]
        let chart = DoseTrendLogic.charts(
            cycles: [cycle],
            medications: [med],
            doseLogs: logs,
            changes: [],
            selectedIds: ["m1"]
        )[0]
        XCTAssertEqual(chart.scaleUnit, .pump)
        XCTAssertEqual(amount(chart, day: 2), 1)
        XCTAssertEqual(amount(chart, day: 4), 1)
        XCTAssertEqual(logs[0].doseLabel, "1 Hub")
        XCTAssertEqual(
            DoseTrendLogic.displayDose(
                stored: "1 Hub",
                medicationId: "m1",
                doseLogs: logs,
                languageCode: "en"
            ),
            "1 pump · 0.75 mg"
        )
    }

    func testClarifiedStrengthScalesADifferentAmountOfTheSameUnit() {
        let logs = [
            taken("2026-03-02", "2 Hub"),
            taken("2026-03-04", "1 Hub (0.75 mg)"),
        ]
        let chart = DoseTrendLogic.charts(
            cycles: [cycle],
            medications: [med],
            doseLogs: logs,
            changes: [],
            selectedIds: ["m1"]
        )[0]
        XCTAssertEqual(chart.scaleUnit, .pump)
        XCTAssertEqual(amount(chart, day: 2), 2)
        XCTAssertEqual(amount(chart, day: 4), 1)
        XCTAssertEqual(
            DoseTrendLogic.displayDose(
                stored: "2 Hub",
                medicationId: "m1",
                doseLogs: logs,
                languageCode: "en"
            ),
            "2 pumps · 1.5 mg"
        )
    }

    func testConflictingStrengthsDoNotBackfill() {
        let logs = [
            taken("2026-03-02", "1 Hub"),
            taken("2026-03-03", "1 Hub (0.75 mg)"),
            taken("2026-03-04", "1 Hub (1.5 mg)"),
        ]
        let chart = DoseTrendLogic.charts(
            cycles: [cycle],
            medications: [med],
            doseLogs: logs,
            changes: [],
            selectedIds: ["m1"]
        )[0]
        XCTAssertEqual(chart.scaleUnit, .pump)
        XCTAssertEqual(amount(chart, day: 2), 1)
        XCTAssertEqual(amount(chart, day: 3), 1)
        XCTAssertEqual(amount(chart, day: 4), 1)
        XCTAssertEqual(
            DoseTrendLogic.displayDose(
                stored: "1 Hub",
                medicationId: "m1",
                doseLogs: logs,
                languageCode: "en"
            ),
            "1 Hub"
        )
    }

    func testUnitSwitchDoesNotConvertHubIntoMg() {
        let logs = [
            taken("2026-03-02", "1 Hub"),
            taken("2026-03-03", "1 Hub"),
            taken("2026-03-04", "0.75 mg"),
        ]
        let chart = DoseTrendLogic.charts(
            cycles: [cycle],
            medications: [med],
            doseLogs: logs,
            changes: [],
            selectedIds: ["m1"]
        )[0]
        XCTAssertEqual(chart.scaleUnit, .pump)
        XCTAssertEqual(amount(chart, day: 2), 1)
        XCTAssertEqual(amount(chart, day: 3), 1)
        XCTAssertEqual(kind(chart, day: 4), .unreadable)
        XCTAssertEqual(DoseParse.relation(from: "1 Hub", to: "0.75 mg"), .unitSwitch)
    }

    func testMajorityMassUnitKeepsHubDaysAsMarks() {
        let logs = [
            taken("2026-03-02", "1 Hub"),
            taken("2026-03-03", "0.75 mg"),
            taken("2026-03-04", "0.75 mg"),
        ]
        let chart = DoseTrendLogic.charts(
            cycles: [cycle],
            medications: [med],
            doseLogs: logs,
            changes: [],
            selectedIds: ["m1"]
        )[0]
        XCTAssertEqual(chart.scaleUnit, .mg)
        XCTAssertEqual(kind(chart, day: 2), .unreadable)
        XCTAssertEqual(amount(chart, day: 3), 0.75)
        XCTAssertEqual(amount(chart, day: 4), 0.75)
    }

    func testMicrogramOnlyMedicationStaysOnMicrograms() {
        let logs = [
            taken("2026-03-02", "50 µg"),
            taken("2026-03-04", "75 mcg"),
        ]
        let chart = DoseTrendLogic.charts(
            cycles: [cycle],
            medications: [Medication(id: "m1", name: "Estradiol", form: .PILL, doseLabel: "50 µg", createdAt: "t")],
            doseLogs: logs,
            changes: [],
            selectedIds: ["m1"]
        )[0]
        XCTAssertEqual(chart.scaleUnit, .mcg)
        XCTAssertEqual(amount(chart, day: 2), 50)
        XCTAssertEqual(amount(chart, day: 4), 75)
    }

    func testMassUnitsPlotOnTheMajorityMassScale() {
        let logs = [
            taken("2026-03-02", "0.75 mg"),
            taken("2026-03-03", "0.75 mg"),
            taken("2026-03-04", "750 µg"),
        ]
        let chart = DoseTrendLogic.charts(
            cycles: [cycle],
            medications: [Medication(id: "m1", name: "Estradiol", form: .PILL, doseLabel: "0.75 mg", createdAt: "t")],
            doseLogs: logs,
            changes: [],
            selectedIds: ["m1"]
        )[0]
        XCTAssertEqual(chart.scaleUnit, .mg)
        XCTAssertEqual(amount(chart, day: 4), 0.75)
    }

    func testScaleIgnoresLogsOutsideTheDisplayedCycles() {
        let logs = [
            taken("2026-01-10", "0.75 mg"),
            taken("2026-01-11", "0.75 mg"),
            taken("2026-03-02", "1 Hub"),
        ]
        let chart = DoseTrendLogic.charts(
            cycles: [cycle],
            medications: [med],
            doseLogs: logs,
            changes: [],
            selectedIds: ["m1"]
        )[0]
        XCTAssertEqual(chart.scaleUnit, .pump)
        XCTAssertEqual(amount(chart, day: 2), 1)
    }

    func testVaryingLoggedAmountsExposeTheRange() {
        let chart = DoseTrendLogic.charts(
            cycles: [cycle],
            medications: [med],
            doseLogs: [
                taken("2026-03-02", "0.5 Hub"),
                taken("2026-03-04", "2 Hub"),
            ],
            changes: [],
            selectedIds: ["m1"]
        )[0]
        XCTAssertEqual(chart.scaleMin, 0.5)
        XCTAssertEqual(chart.scaleMax, 2)
        XCTAssertEqual(
            DoseTrendLogic.scaleLabel(unit: chart.scaleUnit, min: chart.scaleMin, max: chart.scaleMax, languageCode: "en"),
            "0.5–2 pumps"
        )
        XCTAssertEqual(
            DoseTrendLogic.scaleLabel(unit: chart.scaleUnit, min: chart.scaleMin, max: chart.scaleMax, languageCode: "de"),
            "0,5–2 Hub"
        )
    }

    func testTakenDosesOnTheSameDayAreSummed() {
        let logs = [
            taken("2026-03-02", "1 Hub", id: "a"),
            taken("2026-03-02", "1 Hub", id: "b"),
        ]
        let chart = DoseTrendLogic.charts(
            cycles: [cycle],
            medications: [Medication(id: "m1", name: "Estrogel", form: .CREAM, doseLabel: "1 Hub", createdAt: "t")],
            doseLogs: logs,
            changes: [],
            selectedIds: ["m1"]
        )[0]
        XCTAssertEqual(chart.scaleUnit, .pump)
        XCTAssertEqual(amount(chart, day: 2), 2)
    }

    func testADayWithNoLoggedDoseIsAGap() {
        let chart = DoseTrendLogic.charts(
            cycles: [cycle],
            medications: [med],
            doseLogs: [taken("2026-03-02", "1 Hub")],
            changes: [],
            selectedIds: ["m1"]
        )[0]
        XCTAssertNil(kind(chart, day: 3))
        XCTAssertEqual(chart.strips[0].points.map(\.cycleDay), [2])
    }

    func testUnreadableTextIsAMarkNotAGuessedNumber() {
        let chart = DoseTrendLogic.charts(
            cycles: [cycle],
            medications: [med],
            doseLogs: [taken("2026-03-02", "as directed")],
            changes: [],
            selectedIds: ["m1"]
        )[0]
        XCTAssertEqual(kind(chart, day: 2), .unreadable)
        XCTAssertNil(amount(chart, day: 2))
    }

    func testLegacyLogWithoutAStoredDoseFallsBackToTheCurrentDose() {
        let chart = DoseTrendLogic.charts(
            cycles: [cycle],
            medications: [med],
            doseLogs: [legacy("2026-03-02")],
            changes: [],
            selectedIds: ["m1"]
        )[0]
        XCTAssertEqual(chart.scaleUnit, .pump)
        XCTAssertEqual(amount(chart, day: 2), 1)
    }

    func testWhitespaceOnlyLegacyDoseFallsBackToTheCurrentDose() {
        let chart = DoseTrendLogic.charts(
            cycles: [cycle],
            medications: [med],
            doseLogs: [legacy("2026-03-02", doseLabel: "   ")],
            changes: [],
            selectedIds: ["m1"]
        )[0]
        XCTAssertEqual(amount(chart, day: 2), 1)
    }

    func testLegacyLogsFollowHistoricalDoseSteps() {
        let medication = Medication(
            id: "m1",
            name: "Estrogel",
            form: .CREAM,
            doseLabel: "1,125 mg",
            createdAt: "t"
        )
        let chart = DoseTrendLogic.charts(
            cycles: [cycle],
            medications: [medication],
            doseLogs: [
                legacy("2026-03-02"),
                legacy("2026-03-06"),
                legacy("2026-03-11"),
            ],
            changes: [
                doseChange(
                    id: "step-down",
                    previous: "2 Hub",
                    new: "1,5 Hub",
                    date: "2026-03-05"
                ),
                doseChange(
                    id: "unit-switch",
                    previous: "1,5 Hub",
                    new: "1,125 mg",
                    date: "2026-03-10"
                ),
            ],
            selectedIds: ["m1"]
        )[0]
        XCTAssertEqual(chart.scaleUnit, .pump)
        XCTAssertEqual(amount(chart, day: 2), 2)
        XCTAssertEqual(amount(chart, day: 6), 1.5)
        XCTAssertEqual(kind(chart, day: 11), .unreadable)
        XCTAssertEqual(chart.marks.map(\.id), ["step-down", "unit-switch"])
    }

    func testLegacyLogBeforeTheFirstDoseChangeUsesPreviousValue() {
        let medication = Medication(
            id: "m1",
            name: "Estrogel",
            form: .CREAM,
            doseLabel: "1,5 Hub",
            createdAt: "t"
        )
        let chart = DoseTrendLogic.charts(
            cycles: [cycle],
            medications: [medication],
            doseLogs: [legacy("2026-03-02"), legacy("2026-03-06")],
            changes: [
                doseChange(
                    id: "step-down",
                    previous: "2 Hub",
                    new: "1,5 Hub",
                    date: "2026-03-05"
                ),
            ],
            selectedIds: ["m1"]
        )[0]
        XCTAssertEqual(amount(chart, day: 2), 2)
        XCTAssertEqual(amount(chart, day: 6), 1.5)
    }

    func testSameDayDoseChangesUseTheLaterLoggedAt() {
        let medication = Medication(
            id: "m1",
            name: "Estrogel",
            form: .CREAM,
            doseLabel: "1 Hub",
            createdAt: "t"
        )
        let laterFirst = MedicationChange(
            id: "later",
            medicationId: "m1",
            nameSnapshot: "Estrogel",
            field: .dose,
            previousValue: "2 Hub",
            newValue: "1 Hub",
            effectiveDate: "2026-03-05",
            loggedAt: "2026-03-05T18:00:00Z"
        )
        let earlierSecond = MedicationChange(
            id: "earlier",
            medicationId: "m1",
            nameSnapshot: "Estrogel",
            field: .dose,
            previousValue: "1 Hub",
            newValue: "2 Hub",
            effectiveDate: "2026-03-05",
            loggedAt: "2026-03-05T08:00:00Z"
        )
        let chart = DoseTrendLogic.charts(
            cycles: [cycle],
            medications: [medication],
            doseLogs: [legacy("2026-03-04"), legacy("2026-03-05")],
            changes: [laterFirst, earlierSecond],
            selectedIds: ["m1"]
        )[0]
        XCTAssertEqual(amount(chart, day: 4), 1)
        XCTAssertEqual(amount(chart, day: 5), 1)
    }

    func testSameDayDoseChangesUseTheLastEdit() {
        let medication = Medication(
            id: "m1",
            name: "Estrogel",
            form: .CREAM,
            doseLabel: "1 Hub",
            createdAt: "t"
        )
        let chart = DoseTrendLogic.charts(
            cycles: [cycle],
            medications: [medication],
            doseLogs: [legacy("2026-03-04"), legacy("2026-03-05")],
            changes: [
                doseChange(id: "first", previous: "1 Hub", new: "2 Hub", date: "2026-03-05"),
                doseChange(id: "second", previous: "2 Hub", new: "1 Hub", date: "2026-03-05"),
            ],
            selectedIds: ["m1"]
        )[0]
        XCTAssertEqual(amount(chart, day: 4), 1)
        XCTAssertEqual(amount(chart, day: 5), 1)
    }

    func testStoredDoseLabelWinsOverChangesAndTheCurrentDose() {
        let medication = Medication(
            id: "m1",
            name: "Estrogel",
            form: .CREAM,
            doseLabel: "1 Hub",
            createdAt: "t"
        )
        let chart = DoseTrendLogic.charts(
            cycles: [cycle],
            medications: [medication],
            doseLogs: [taken("2026-03-06", "2 Hub")],
            changes: [
                doseChange(
                    id: "step-down",
                    previous: "2 Hub",
                    new: "1 Hub",
                    date: "2026-03-05"
                ),
            ],
            selectedIds: ["m1"]
        )[0]
        XCTAssertEqual(amount(chart, day: 6), 2)
    }

    func testLegacyLogWithNoResolvableDoseStaysUnreadable() {
        let medication = Medication(
            id: "m1",
            name: "Estrogel",
            form: .CREAM,
            doseLabel: "   ",
            createdAt: "t"
        )
        let chart = DoseTrendLogic.charts(
            cycles: [cycle],
            medications: [medication],
            doseLogs: [legacy("2026-03-02")],
            changes: [],
            selectedIds: ["m1"]
        )[0]
        XCTAssertEqual(kind(chart, day: 2), .unreadable)
        XCTAssertNil(amount(chart, day: 2))
    }

    func testClarificationChangeStillResolvesALegacyDose() {
        let medication = Medication(
            id: "m1",
            name: "Estrogel",
            form: .CREAM,
            doseLabel: "2 Hub",
            createdAt: "t"
        )
        let clarification = doseChange(
            id: "clarify",
            previous: "1 Hub",
            new: "1 Hub (0.75 mg)",
            date: "2026-03-05"
        )
        XCTAssertEqual(DoseTrendLogic.visibleChanges([clarification]).map(\.id), [])
        let chart = DoseTrendLogic.charts(
            cycles: [cycle],
            medications: [medication],
            doseLogs: [legacy("2026-03-02"), legacy("2026-03-06")],
            changes: [clarification],
            selectedIds: ["m1"]
        )[0]
        XCTAssertEqual(amount(chart, day: 2), 1)
        XCTAssertEqual(amount(chart, day: 6), 1)
        XCTAssertTrue(chart.marks.isEmpty)
    }

    func testStoredClarificationIsNotAVisibleDoseChange() {
        let clarification = MedicationChange(
            id: "c1",
            medicationId: "m1",
            nameSnapshot: "Estrogel",
            field: .dose,
            previousValue: "1 Hub",
            newValue: "1 Hub (0.75 mg)",
            effectiveDate: "2026-03-04",
            loggedAt: "t"
        )
        let real = MedicationChange(
            id: "c2",
            medicationId: "m1",
            nameSnapshot: "Estrogel",
            field: .dose,
            previousValue: "1 Hub",
            newValue: "2 Hub",
            effectiveDate: "2026-03-05",
            loggedAt: "t"
        )
        XCTAssertEqual(DoseTrendLogic.visibleChanges([clarification, real]).map(\.id), ["c2"])
        let chart = DoseTrendLogic.charts(
            cycles: [cycle],
            medications: [med],
            doseLogs: [],
            changes: [clarification, real],
            selectedIds: ["m1"]
        )[0]
        XCTAssertEqual(chart.marks.map(\.id), ["c2"])
    }

    func testHiddenByDefaultMeansNoSelectedMedication() {
        let charts = DoseTrendLogic.charts(
            cycles: [cycle],
            medications: [med],
            doseLogs: [taken("2026-03-02", "1 Hub")],
            changes: [],
            selectedIds: []
        )
        XCTAssertTrue(charts.isEmpty)
    }

    private func taken(_ day: String, _ dose: String, id: String = "") -> DoseLog {
        DoseLog(
            id: id.isEmpty ? "log-\(day)-\(dose)" : id,
            medicationId: "m1",
            plannedFor: "\(day)T07:30:00",
            status: .taken,
            doseLabel: dose
        )
    }

    private func legacy(_ day: String, doseLabel: String? = nil) -> DoseLog {
        DoseLog(
            id: "legacy-\(day)",
            medicationId: "m1",
            plannedFor: "\(day)T07:30:00",
            status: .taken,
            doseLabel: doseLabel
        )
    }

    private func doseChange(id: String, previous: String, new: String, date: String) -> MedicationChange {
        MedicationChange(
            id: id,
            medicationId: "m1",
            nameSnapshot: "Estrogel",
            field: .dose,
            previousValue: previous,
            newValue: new,
            effectiveDate: date,
            loggedAt: "t"
        )
    }

    private func point(_ chart: DoseMedChart, day: Int) -> DoseCyclePoint? {
        chart.strips[0].points.first { $0.cycleDay == day }
    }

    private func kind(_ chart: DoseMedChart, day: Int) -> DoseDayKind? {
        point(chart, day: day)?.kind
    }

    private func amount(_ chart: DoseMedChart, day: Int) -> Double? {
        if case .amount(let value) = kind(chart, day: day) { return value }
        return nil
    }
}
