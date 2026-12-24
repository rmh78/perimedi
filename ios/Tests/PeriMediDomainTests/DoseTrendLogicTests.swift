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
        XCTAssertEqual(chart.scaleUnit, .mg)
        XCTAssertEqual(amount(chart, day: 2), 0.75)
        XCTAssertEqual(amount(chart, day: 4), 0.75)
        XCTAssertEqual(logs[0].doseLabel, "1 Hub")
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
        XCTAssertEqual(amount(chart, day: 2), 1.5)
        XCTAssertEqual(amount(chart, day: 4), 0.75)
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
        XCTAssertEqual(kind(chart, day: 2), .unreadable)
        XCTAssertEqual(amount(chart, day: 3), 0.75)
        XCTAssertEqual(amount(chart, day: 4), 1.5)
    }

    func testUnitSwitchDoesNotConvertHubIntoMg() {
        let logs = [
            taken("2026-03-02", "1 Hub"),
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
        XCTAssertEqual(amount(chart, day: 4), 0.75)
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

    func testLegacyLogWithoutAStoredDoseIsNotInvented() {
        let log = DoseLog(
            id: "legacy",
            medicationId: "m1",
            plannedFor: "2026-03-02T07:30:00",
            status: .taken,
            doseLabel: nil
        )
        let chart = DoseTrendLogic.charts(
            cycles: [cycle],
            medications: [med],
            doseLogs: [log],
            changes: [],
            selectedIds: ["m1"]
        )[0]
        XCTAssertEqual(kind(chart, day: 2), .unreadable)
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
