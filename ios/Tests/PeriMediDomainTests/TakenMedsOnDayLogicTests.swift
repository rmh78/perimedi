import XCTest
@testable import PeriMediDomain

final class TakenMedsOnDayLogicTests: XCTestCase {
    private let estrogen = Medication(
        id: "m1", name: "Estrogel", form: .CREAM, doseLabel: "2.5 pumps", createdAt: "t"
    )

    func testResolvedDoseLabelUsesSnapshotThenCurrentDose() {
        let stored = DoseLog(
            id: "l1", medicationId: "m1", plannedFor: "2026-03-07T07:30:00",
            status: .taken, doseLabel: "1 pump"
        )
        let legacy = DoseLog(
            id: "l2", medicationId: "m1", plannedFor: "2026-03-07T07:30:00",
            status: .taken
        )
        XCTAssertEqual(stored.resolvedDoseLabel(medication: estrogen), "1 pump")
        XCTAssertEqual(legacy.resolvedDoseLabel(medication: estrogen), "2.5 pumps")
    }

    func testTakenPlanUsesHistoricalDoseAndLegacyFallsBack() {
        let schedule = Schedule(
            id: "s1", medicationId: "m1", daysOfWeek: [], timeOfDay: "08:00",
            active: true, cycleRule: .none
        )
        let stored = DoseLog(
            id: "l1", medicationId: "m1", scheduleId: "s1",
            plannedFor: "2026-08-03T08:00:00", status: .taken, doseLabel: "1 pump"
        )
        let legacy = DoseLog(
            id: "l2", medicationId: "m1", scheduleId: "s1",
            plannedFor: "2026-08-04T08:00:00", status: .taken
        )
        let doses = ScheduleLogic.expandPlannedDoses(
            from: "2026-08-03",
            to: "2026-08-04",
            medications: [estrogen],
            schedules: [schedule],
            doseLogs: [stored, legacy],
            periods: [],
            settings: .default
        )
        XCTAssertEqual(doses.map(\.doseLabel), ["1 pump", "2.5 pumps"])
    }

    func testLegacyTakenLogsFollowHistoricalDoseChanges() {
        let medication = Medication(
            id: "m1", name: "Estrogel", form: .CREAM, doseLabel: "1,125 mg", createdAt: "t"
        )
        let logs = [
            legacy("pre", date: "2026-01-10"),
            legacy("mid", date: "2026-02-07"),
            legacy("post", date: "2026-03-07"),
        ]
        let changes = [
            doseChange(id: "step-down", previous: "2 Hub", new: "1,5 Hub", date: "2026-01-20"),
            doseChange(id: "unit-switch", previous: "1,5 Hub", new: "1,125 mg", date: "2026-02-20"),
        ]
        let summary = TakenMedsOnDayLogic.summarize(
            day: 7,
            cycles: threeCycles(),
            doseLogs: logs,
            medications: [medication],
            medicationChanges: changes
        )
        XCTAssertFalse(summary.allMatch)
        XCTAssertEqual(summary.groups.map(\.cycleStarts), [["2026-03-01"], ["2026-02-01"], ["2026-01-04"]])
        XCTAssertEqual(
            summary.groups.map { $0.items.map(\.doseLabel) },
            [["1,125 mg"], ["1,5 Hub"], ["2 Hub"]]
        )
        XCTAssertEqual(
            summary.cycleLines.map { $0.items.map(\.doseLabel) },
            [["1,125 mg"], ["1,5 Hub"], ["2 Hub"]]
        )
    }

    func testWhitespaceOnlyLegacyDoseUsesTheHistoricalDose() {
        let medication = Medication(
            id: "m1", name: "Estrogel", form: .CREAM, doseLabel: "1 Hub", createdAt: "t"
        )
        let summary = TakenMedsOnDayLogic.summarize(
            day: 7,
            cycles: [TrendCycle(start: "2026-03-01", end: "2026-03-15", dayCount: 15)],
            doseLogs: [legacy("blank", date: "2026-03-07", doseLabel: "   ")],
            medications: [medication],
            medicationChanges: [
                doseChange(id: "later", previous: "2 Hub", new: "1 Hub", date: "2026-03-10"),
            ]
        )
        XCTAssertEqual(summary.cycleLines.first?.items.map(\.doseLabel), ["2 Hub"])
    }

    func testStoredDoseStillWinsOverHistoricalChanges() {
        let medication = Medication(
            id: "m1", name: "Estrogel", form: .CREAM, doseLabel: "1 Hub", createdAt: "t"
        )
        let summary = TakenMedsOnDayLogic.summarize(
            day: 7,
            cycles: [TrendCycle(start: "2026-03-01", end: "2026-03-15", dayCount: 15)],
            doseLogs: [taken("stored", date: "2026-03-07", dose: "2 Hub")],
            medications: [medication],
            medicationChanges: [
                doseChange(id: "step-down", previous: "2 Hub", new: "1 Hub", date: "2026-03-05"),
            ]
        )
        XCTAssertEqual(summary.cycleLines.first?.items.map(\.doseLabel), ["2 Hub"])
    }

    func testLegacyTakenPlanUsesTheDoseActiveThatDay() {
        let medication = Medication(
            id: "m1", name: "Estrogel", form: .CREAM, doseLabel: "1 Hub", createdAt: "t"
        )
        let schedule = Schedule(
            id: "s1", medicationId: "m1", daysOfWeek: [], timeOfDay: "08:00",
            active: true, cycleRule: .none
        )
        let doses = ScheduleLogic.expandPlannedDoses(
            from: "2026-08-03",
            to: "2026-08-04",
            medications: [medication],
            schedules: [schedule],
            doseLogs: [
                DoseLog(
                    id: "l1", medicationId: "m1", scheduleId: "s1",
                    plannedFor: "2026-08-03T08:00:00", status: .taken
                ),
                DoseLog(
                    id: "l2", medicationId: "m1", scheduleId: "s1",
                    plannedFor: "2026-08-04T08:00:00", status: .taken
                ),
            ],
            periods: [],
            settings: .default,
            medicationChanges: [
                doseChange(id: "step-down", previous: "2 Hub", new: "1 Hub", date: "2026-08-04"),
            ]
        )
        XCTAssertEqual(doses.map(\.doseLabel), ["2 Hub", "1 Hub"])
    }

    func testNoTakenDosesIsNoneTakenAndAllMatch() {
        let summary = summarize(day: 7, cycles: threeCycles(), logs: [])
        XCTAssertTrue(summary.noneTaken)
        XCTAssertTrue(summary.allMatch)
        XCTAssertEqual(summary.remainingCycleStarts, ["2026-03-01", "2026-02-01", "2026-01-04"])
        XCTAssertTrue(summary.cycleLines.allSatisfy(\.items.isEmpty))
        XCTAssertTrue(summary.showAllButton)
    }

    func testIdenticalTakenSetsUseAllMatch() {
        let logs = [
            taken("a", date: "2026-01-10", dose: "1 pump"),
            taken("b", date: "2026-02-07", dose: "1 pump"),
            taken("c", date: "2026-03-07", dose: "1 pump"),
        ]
        let summary = summarize(day: 7, cycles: threeCycles(), logs: logs)
        XCTAssertFalse(summary.noneTaken)
        XCTAssertTrue(summary.allMatch)
        XCTAssertEqual(summary.groups.count, 1)
        XCTAssertEqual(summary.groups.first?.items.map(\.doseLabel), ["1 pump"])
        XCTAssertEqual(summary.inlineGroups.count, 1)
    }

    func testMixedDosesGroupNewestFirst() {
        let logs = [
            taken("a", date: "2026-01-10", dose: "1 pump"),
            taken("b", date: "2026-02-07", dose: "1 pump"),
            taken("c", date: "2026-03-07", dose: "2 pumps"),
        ]
        let summary = summarize(day: 7, cycles: threeCycles(), logs: logs)
        XCTAssertFalse(summary.allMatch)
        XCTAssertEqual(summary.groups.map(\.cycleStarts), [["2026-03-01"], ["2026-02-01", "2026-01-04"]])
        XCTAssertEqual(summary.groups.map { $0.items.map(\.doseLabel) }, [["2 pumps"], ["1 pump"]])
        XCTAssertEqual(summary.cycleLines.map(\.cycleStart), ["2026-03-01", "2026-02-01", "2026-01-04"])
    }

    func testMoreThanThreeGroupsKeepsThreeInlineAndAllCycleLines() {
        let cycles = [
            TrendCycle(start: "2026-01-01", end: "2026-01-28", dayCount: 28),
            TrendCycle(start: "2026-02-01", end: "2026-02-28", dayCount: 28),
            TrendCycle(start: "2026-03-01", end: "2026-03-28", dayCount: 28),
            TrendCycle(start: "2026-04-01", end: "2026-04-28", dayCount: 28),
        ]
        let logs = [
            taken("a", date: "2026-01-07", dose: "1 pump"),
            taken("b", date: "2026-02-07", dose: "2 pumps"),
            taken("c", date: "2026-03-07", dose: "3 pumps"),
            taken("d", date: "2026-04-07", dose: "4 pumps"),
        ]
        let summary = summarize(day: 7, cycles: cycles, logs: logs)
        XCTAssertEqual(summary.groups.count, 4)
        XCTAssertEqual(summary.inlineGroups.count, 3)
        XCTAssertEqual(summary.inlineGroups.map(\.cycleStarts), [["2026-04-01"], ["2026-03-01"], ["2026-02-01"]])
        XCTAssertEqual(summary.cycleLines.map(\.cycleStart), ["2026-04-01", "2026-03-01", "2026-02-01", "2026-01-01"])
        XCTAssertTrue(summary.showAllButton)
    }

    func testTwoTakenSlotsOfTheSameDoseCollapse() {
        let logs = [
            taken("morn", date: "2026-03-07", dose: "1 pump", time: "07:30"),
            taken("eve", date: "2026-03-07", dose: "1 pump", time: "19:30"),
        ]
        let summary = summarize(
            day: 7,
            cycles: [TrendCycle(start: "2026-03-01", end: "2026-03-15", dayCount: 15)],
            logs: logs
        )
        XCTAssertEqual(summary.cycleLines.first?.items.map(\.count), [2])
        XCTAssertFalse(summary.showAllButton)
    }

    func testCyclesShorterThanTheDayAreOmitted() {
        let cycles = [
            TrendCycle(start: "2026-02-01", end: "2026-02-05", dayCount: 5),
            TrendCycle(start: "2026-03-01", end: "2026-03-15", dayCount: 15),
        ]
        let logs = [
            taken("short", date: "2026-02-07", dose: "1 pump"),
            taken("long", date: "2026-03-07", dose: "2 pumps"),
        ]
        let summary = summarize(day: 7, cycles: cycles, logs: logs)
        XCTAssertEqual(summary.remainingCycleStarts, ["2026-03-01"])
        XCTAssertEqual(summary.cycleLines.map(\.cycleStart), ["2026-03-01"])
        XCTAssertEqual(summary.cycleLines.first?.items.map(\.doseLabel), ["2 pumps"])
        XCTAssertTrue(summary.allMatch)
        XCTAssertFalse(summary.showAllButton)
    }

    func testChangeOnTheSelectedDayIsFlagged() {
        let change = MedicationChange(
            id: "chg",
            medicationId: "m1",
            nameSnapshot: "Estrogel",
            field: .dose,
            previousValue: "1 pump",
            newValue: "2 pumps",
            effectiveDate: "2026-03-07",
            loggedAt: "t"
        )
        let summary = TakenMedsOnDayLogic.summarize(
            day: 7,
            cycles: threeCycles(),
            doseLogs: [],
            medications: [estrogen],
            medicationChanges: [change]
        )
        XCTAssertTrue(summary.hasChangeOnDay)
        let other = TakenMedsOnDayLogic.summarize(
            day: 7,
            cycles: threeCycles(),
            doseLogs: [],
            medications: [estrogen],
            medicationChanges: [
                MedicationChange(
                    id: "chg2",
                    medicationId: "m1",
                    nameSnapshot: "Estrogel",
                    field: .dose,
                    previousValue: "1 pump",
                    newValue: "2 pumps",
                    effectiveDate: "2026-03-08",
                    loggedAt: "t"
                ),
            ]
        )
        XCTAssertFalse(other.hasChangeOnDay)
    }

    func testFixtureDaySevenIsMixed() {
        let payload = TrendsFixture.payload()
        let result = SymptomTrendLogic.summarize(
            today: TrendsFixture.today,
            periods: payload.periods,
            settings: payload.cycleSettings,
            scores: payload.symptomScores,
            changes: payload.medicationChanges,
            directory: .catalogOnly,
            selectedIds: nil,
            cycleCount: 3
        )
        guard case .chart(let chart) = result.kind else {
            return XCTFail("fixture should draw a chart")
        }
        let summary = TakenMedsOnDayLogic.summarize(
            day: 7,
            cycles: Array(chart.cycles.reversed()),
            doseLogs: payload.doseLogs,
            medications: payload.medications,
            medicationChanges: payload.medicationChanges
        )
        XCTAssertEqual(payload.medications.map(\.id), ["m-estrogel"])
        XCTAssertEqual(payload.medications.first?.doseLabel, TrendsFixture.doseNewValue2)
        XCTAssertFalse(summary.allMatch)
        XCTAssertEqual(summary.groups.map(\.cycleStarts), [["2026-03-01"], ["2026-02-01", "2026-01-04"]])
        XCTAssertEqual(
            summary.groups.map { $0.items.map(\.doseLabel) },
            [[TrendsFixture.doseNewValue], ["1 pump"]]
        )
        XCTAssertFalse(summary.hasChangeOnDay)
    }

    func testSampleTakenLogsKeepTheDoseFromThatDay() {
        let today = "2026-03-15"
        let sample = SampleData.payload(now: DateKeys.parseDateKey(today)!)
        let estradiol = sample.medications.first { $0.name == "Estradiol gel" }!
        let taken = sample.doseLogs.filter { $0.medicationId == estradiol.id && $0.status == .taken }
        XCTAssertFalse(taken.isEmpty)
        XCTAssertTrue(taken.allSatisfy { $0.doseLabel != nil })
        let firstChange = DateKeys.addDaysKey(today, -55)
        let secondChange = DateKeys.addDaysKey(today, -10)
        for log in taken {
            let date = DateKeys.toDateKey(log.plannedFor)
            if date < firstChange {
                XCTAssertEqual(log.doseLabel, "0.25 pump", date)
            } else if date < secondChange {
                XCTAssertEqual(log.doseLabel, "0.5 pump", date)
            } else {
                XCTAssertEqual(log.doseLabel, estradiol.doseLabel, date)
            }
        }
        XCTAssertTrue(sample.doseLogs.filter { $0.status == .pending }.allSatisfy { $0.doseLabel == nil })
    }

    func testJSONRoundTripKeepsDoseLabel() throws {
        let log = DoseLog(
            id: "log-1",
            medicationId: "m1",
            scheduleId: "s1",
            plannedFor: "2026-03-07T07:30:00",
            status: .taken,
            confirmedAt: "t",
            doseLabel: "1 pump"
        )
        let payload = ExportPayload(
            exportedAt: "t",
            medications: [estrogen],
            schedules: [],
            doseLogs: [log],
            remarks: [],
            cycleSettings: .default,
            periods: []
        )
        let decoded = try BackupCodec.decode(try BackupCodec.encode(payload))
        XCTAssertEqual(decoded.doseLogs.first?.doseLabel, "1 pump")
    }

    func testOldBackupWithoutDoseLabelDecodesNil() throws {
        let url = try XCTUnwrap(
            Bundle.module.url(forResource: "export-v1", withExtension: "json", subdirectory: "Fixtures")
        )
        let payload = try BackupCodec.decode(Data(contentsOf: url))
        XCTAssertEqual(payload.doseLogs.first?.status, .taken)
        XCTAssertNil(payload.doseLogs.first?.doseLabel)
    }

    private func threeCycles() -> [TrendCycle] {
        [
            TrendCycle(start: "2026-01-04", end: "2026-01-31", dayCount: 28),
            TrendCycle(start: "2026-02-01", end: "2026-02-28", dayCount: 28),
            TrendCycle(start: "2026-03-01", end: "2026-03-15", dayCount: 15),
        ]
    }

    private func summarize(day: Int, cycles: [TrendCycle], logs: [DoseLog]) -> TakenMedsOnDaySummary {
        TakenMedsOnDayLogic.summarize(
            day: day,
            cycles: cycles,
            doseLogs: logs,
            medications: [estrogen],
            medicationChanges: []
        )
    }

    private func taken(
        _ id: String,
        date: String,
        dose: String,
        time: String = "07:30"
    ) -> DoseLog {
        DoseLog(
            id: id,
            medicationId: "m1",
            scheduleId: "s1",
            plannedFor: ScheduleLogic.plannedForIso(dateKey: date, timeOfDay: time),
            status: .taken,
            confirmedAt: "t",
            doseLabel: dose
        )
    }

    private func legacy(_ id: String, date: String, doseLabel: String? = nil) -> DoseLog {
        DoseLog(
            id: id,
            medicationId: "m1",
            scheduleId: "s1",
            plannedFor: ScheduleLogic.plannedForIso(dateKey: date, timeOfDay: "07:30"),
            status: .taken,
            confirmedAt: "t",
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
}
