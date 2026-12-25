import Foundation

/// Deterministic multi-cycle scores for Trends UI tests. Not sample data.
public enum TrendsFixture {
    public static let today = "2026-03-15"
    public static let cycleA = "2026-01-04"
    public static let cycleB = "2026-02-01"
    public static let cycleC = "2026-03-01"
    public static let emptyStart = "2025-12-07"
    /// Eight logged starts before `emptyStart`, so choosing 12 cycles draws twelve curves.
    public static let olderStarts = [
        "2025-04-27",
        "2025-05-25",
        "2025-06-22",
        "2025-07-20",
        "2025-08-17",
        "2025-09-14",
        "2025-10-12",
        "2025-11-09",
    ]
    public static let doseChangeDate = "2026-02-10"
    public static let doseChangeDate2 = "2026-03-08"
    public static let doseMedName = "Estrogel"
    public static let doseNewValue = "2 pumps"
    public static let doseNewValue2 = "2.5 pumps"

    public static func payload() -> ExportPayload {
        let older = olderStarts.enumerated().map { index, start in
            Period(id: "p-old-\(index)", startDate: start, endDate: DateKeys.addDaysKey(start, 4))
        }
        let periods = older + [
            Period(id: "p-empty", startDate: emptyStart, endDate: "2025-12-11"),
            Period(id: "p-a", startDate: cycleA, endDate: "2026-01-08"),
            Period(id: "p-b", startDate: cycleB, endDate: "2026-02-05"),
            Period(id: "p-c", startDate: cycleC, endDate: "2026-03-05"),
        ]

        var scores: [SymptomScore] = []
        // Cycle A: eight mild hot-flash days. The episode count on the first
        // row must not become the plotted strength.
        scores.append(contentsOf: days("2026-01-05", count: 8, id: .hot_flash, severity: 1, firstCount: 99))
        scores.append(contentsOf: days("2026-01-13", count: 3, id: .mood, severity: 2))
        scores.append(contentsOf: days("2026-01-16", count: 2, id: .anxiety, severity: 2))
        scores.append(score(.joints, date: "2026-01-18", severity: 4))
        // Sleep has no scores in A (gap).
        // Cycle B: two severe hot-flash days.
        scores.append(contentsOf: days("2026-02-03", count: 2, id: .hot_flash, severity: 4))
        scores.append(contentsOf: days("2026-02-05", count: 4, id: .sleep, severity: 3))
        scores.append(contentsOf: days("2026-02-09", count: 3, id: .mood, severity: 2))
        scores.append(contentsOf: days("2026-02-12", count: 2, id: .anxiety, severity: 4))
        // Cycle C. Day 7 is scored here so the chart test can select it on the top strip.
        scores.append(contentsOf: days("2026-03-02", count: 6, id: .hot_flash, severity: 2))
        scores.append(contentsOf: days("2026-03-07", count: 2, id: .sleep, severity: 4))
        scores.append(contentsOf: days("2026-03-09", count: 3, id: .mood, severity: 3))
        for (index, start) in olderStarts.enumerated() {
            let offset = (index % 5) + 1
            scores.append(contentsOf: days(
                DateKeys.addDaysKey(start, offset),
                count: 2,
                id: .hot_flash,
                severity: (index % 4) + 1
            ))
        }

        let change = MedicationChange(
            id: "chg-dose",
            medicationId: "m-estrogel",
            nameSnapshot: doseMedName,
            field: .dose,
            previousValue: "1 pump",
            newValue: doseNewValue,
            effectiveDate: doseChangeDate,
            loggedAt: "t"
        )
        let change2 = MedicationChange(
            id: "chg-dose-2",
            medicationId: "m-estrogel",
            nameSnapshot: doseMedName,
            field: .dose,
            previousValue: doseNewValue,
            newValue: doseNewValue2,
            effectiveDate: doseChangeDate2,
            loggedAt: "t"
        )

        let medication = Medication(
            id: "m-estrogel",
            name: doseMedName,
            form: .CREAM,
            doseLabel: doseNewValue2,
            createdAt: "t"
        )
        let schedule = Schedule(
            id: "sch-estrogel",
            medicationId: medication.id,
            daysOfWeek: [],
            timeOfDay: "07:30",
            times: ["07:30"],
            active: true,
            startDate: olderStarts[0],
            cycleRule: .none
        )
        let day7Starts = olderStarts + [emptyStart, cycleA, cycleB, cycleC]
        var doseLogs = day7Starts.map { start in
            let date = DateKeys.addDaysKey(start, 6)
            let dose = start == cycleC ? doseNewValue : "1 pump"
            return DoseLog(
                id: "log-d7-\(start)",
                medicationId: medication.id,
                scheduleId: schedule.id,
                plannedFor: ScheduleLogic.plannedForIso(dateKey: date, timeOfDay: "07:30"),
                status: .taken,
                confirmedAt: "t",
                doseLabel: dose
            )
        }
        for start in [cycleA, cycleB, cycleC] {
            for offset in [1, 2, 4, 8] {
                let date = DateKeys.addDaysKey(start, offset)
                let dose = "1 pump"
                doseLogs.append(
                    DoseLog(
                        id: "log-\(start)-\(offset)",
                        medicationId: medication.id,
                        scheduleId: schedule.id,
                        plannedFor: ScheduleLogic.plannedForIso(dateKey: date, timeOfDay: "07:30"),
                        status: .taken,
                        confirmedAt: "t",
                        doseLabel: dose
                    )
                )
            }
        }
        doseLogs.append(
            DoseLog(
                id: "log-unreadable",
                medicationId: medication.id,
                scheduleId: schedule.id,
                plannedFor: ScheduleLogic.plannedForIso(dateKey: "2026-03-04", timeOfDay: "07:30"),
                status: .taken,
                confirmedAt: "t",
                doseLabel: "as directed"
            )
        )

        return ExportPayload(
            version: 1,
            exportedAt: "t",
            medications: [medication],
            schedules: [schedule],
            doseLogs: doseLogs,
            remarks: [],
            cycleSettings: CycleSettings(averageCycleLength: 28, averagePeriodLength: 5),
            periods: periods,
            symptomScores: scores,
            medicationChanges: [change, change2]
        )
    }

    public static func noScoresPayload() -> ExportPayload {
        ExportPayload(
            version: 1,
            exportedAt: "t",
            medications: [],
            schedules: [],
            doseLogs: [],
            remarks: [],
            cycleSettings: CycleSettings(averageCycleLength: 28, averagePeriodLength: 5),
            periods: [
                Period(id: "p-a", startDate: cycleA, endDate: "2026-01-08"),
                Period(id: "p-b", startDate: cycleB, endDate: "2026-02-05"),
            ],
            symptomScores: [],
            medicationChanges: []
        )
    }

    private static func days(
        _ start: String,
        count: Int,
        id: SymptomId,
        severity: Int,
        firstCount: Int? = nil
    ) -> [SymptomScore] {
        (0..<count).map { offset in
            score(
                id,
                date: DateKeys.addDaysKey(start, offset),
                severity: severity,
                count: offset == 0 ? firstCount : nil
            )
        }
    }

    private static func score(
        _ id: SymptomId,
        date: String,
        severity: Int,
        count: Int? = nil
    ) -> SymptomScore {
        SymptomScore(id: id.rawValue, date: date, severity: severity, count: count, loggedAt: "t")
    }
}
