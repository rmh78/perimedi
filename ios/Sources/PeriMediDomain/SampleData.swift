import Foundation

/// Fictional perimenopause demo for a woman about 40 (range 35–45).
/// Not medical advice — typical HRT + irregular cycles for the UI, not a protocol.
public enum SampleData {
    public static func payload(now: Date = Date()) -> ExportPayload {
        let today = DateKeys.calendar.startOfDay(for: now)
        let isoNow = ISO8601DateFormatter().string(from: now)

        func key(_ daysAgo: Int) -> String {
            DateKeys.toDateKey(DateKeys.addDays(today, -daysAgo))
        }
        func endKey(startAgo: Int, length: Int) -> String {
            key(startAgo - (length - 1))
        }

        // Irregular starts (peri): ~29d, ~33d, ~24d, then current cycle day 18.
        let periods: [Period] = [
            Period(
                id: createId(),
                startDate: key(103),
                endDate: endKey(startAgo: 103, length: 5),
                flowNote: .medium
            ),
            Period(
                id: createId(),
                startDate: key(74),
                endDate: endKey(startAgo: 74, length: 7),
                flowNote: .heavy
            ),
            Period(
                id: createId(),
                startDate: key(41),
                endDate: endKey(startAgo: 41, length: 3),
                flowNote: .light
            ),
            Period(
                id: createId(),
                startDate: key(17),
                endDate: endKey(startAgo: 17, length: 5),
                flowNote: .medium
            ),
        ]

        let hrtStart = key(90)
        let progAnchor = key(17 - 14)

        let estradiol = Medication(
            id: createId(), name: "Estradiol gel", form: .CREAM, doseLabel: "1 pump",
            instructions: "Apply to clean dry skin in the morning",
            color: "#9b6fc9", createdAt: isoNow
        )
        let progesterone = Medication(
            id: createId(), name: "Micronized progesterone", form: .PILL, doseLabel: "100 mg",
            instructions: "At bedtime; 14 days on, 14 days off",
            color: "#d43d6c", createdAt: isoNow
        )
        let vaginalE2 = Medication(
            id: createId(), name: "Vaginal estradiol", form: .CREAM, doseLabel: "10 mcg",
            instructions: "Monday and Thursday evenings",
            color: "#5b8fd9", createdAt: isoNow
        )
        let magnesium = Medication(
            id: createId(), name: "Magnesium glycinate", form: .PILL, doseLabel: "200 mg",
            instructions: "Evening — sleep and muscle tension",
            color: "#0d9488", createdAt: isoNow
        )
        let vitaminD = Medication(
            id: createId(), name: "Vitamin D3", form: .PILL, doseLabel: "2000 IU",
            instructions: "With breakfast",
            color: "#c97b3a", createdAt: isoNow
        )

        let meds = [estradiol, progesterone, vaginalE2, magnesium, vitaminD]
        let settings = CycleSettings(averageCycleLength: 30, averagePeriodLength: 5)

        func sched(
            med: Medication,
            time: String,
            days: [Int] = [],
            start: String,
            therapy: TherapyCycle? = nil,
            doseLabel: String? = nil
        ) -> Schedule {
            Schedule(
                id: createId(),
                medicationId: med.id,
                daysOfWeek: days,
                timeOfDay: time,
                times: [time],
                doseLabel: doseLabel,
                active: true,
                startDate: start,
                cycleRule: .none,
                therapyCycle: therapy
            )
        }

        let schedules: [Schedule] = [
            sched(med: estradiol, time: "07:30", start: hrtStart),
            sched(
                med: progesterone,
                time: "21:00",
                start: hrtStart,
                therapy: TherapyCycle(
                    enabled: true,
                    mode: .on_off_days,
                    anchorDate: progAnchor,
                    onDays: 14,
                    offDays: 14
                ),
                doseLabel: "100 mg"
            ),
            sched(med: vaginalE2, time: "21:30", days: [1, 4], start: hrtStart),
            sched(med: magnesium, time: "21:45", start: hrtStart),
            sched(med: vitaminD, time: "08:00", start: hrtStart),
        ]

        var doseLogs: [DoseLog] = []
        // The visit PDF uses the last two completed cycles (day 74 through day 18
        // when today is the sample anchor). Logs only on the open cycle read as
        // 0 taken for every planned dose in that window.
        let visitPlanned = ScheduleLogic.expandPlannedDoses(
            from: key(74),
            to: key(18),
            medications: meds,
            schedules: schedules,
            doseLogs: [],
            periods: periods,
            settings: settings
        )
        var estradiolIndex = 0
        var estradiolSkipped = 0
        for dose in visitPlanned {
            if dose.medication.id == estradiol.id {
                let skip = estradiolSkipped < 7 && estradiolIndex % 8 == 0
                estradiolIndex += 1
                if skip {
                    estradiolSkipped += 1
                    continue
                }
            }
            let snapshot = dose.medication.id == estradiol.id
                ? estradiolDose(on: dose.date, firstChange: key(55), secondChange: key(10), current: estradiol.doseLabel)
                : dose.doseLabel
            doseLogs.append(
                log(
                    med: dose.medication,
                    schedule: dose.schedule,
                    date: dose.date,
                    time: dose.timeOfDay,
                    taken: true,
                    doseLabel: snapshot
                )
            )
        }
        for daysAgo in stride(from: 6, through: 0, by: -1) {
            let date = key(daysAgo)
            doseLogs.append(log(
                med: estradiol,
                schedule: schedules[0],
                date: date,
                time: "07:30",
                taken: daysAgo != 4,
                doseLabel: estradiolDose(on: date, firstChange: key(55), secondChange: key(10), current: estradiol.doseLabel)
            ))
            doseLogs.append(log(med: vitaminD, schedule: schedules[4], date: date, time: "08:00", taken: daysAgo != 2))
            doseLogs.append(log(med: magnesium, schedule: schedules[3], date: date, time: "21:45", taken: daysAgo != 1))
            doseLogs.append(log(med: progesterone, schedule: schedules[1], date: date, time: "21:00", taken: daysAgo != 3))
        }

        func score(_ id: SymptomId, daysAgo: Int, severity: Int) -> SymptomScore {
            SymptomScore(
                id: id.rawValue,
                date: key(daysAgo),
                severity: severity,
                loggedAt: isoNow,
                higherIsWorse: true
            )
        }

        // Cluster around the recent bleed and typical peri nights/days.
        let symptomScores: [SymptomScore] = [
            score(.hot_flash, daysAgo: 0, severity: 3),
            score(.sleep, daysAgo: 0, severity: 3),
            score(.heart, daysAgo: 0, severity: 1),
            score(.exhaustion, daysAgo: 0, severity: 2),
            score(.sexual, daysAgo: 0, severity: 2),
            score(.vaginal_dryness, daysAgo: 0, severity: 2),
            score(.hot_flash, daysAgo: 1, severity: 2),
            score(.sleep, daysAgo: 1, severity: 2),
            score(.mood, daysAgo: 1, severity: 2),
            score(.joints, daysAgo: 2, severity: 2),
            score(.irritability, daysAgo: 2, severity: 1),
            score(.hot_flash, daysAgo: 3, severity: 2),
            score(.sleep, daysAgo: 4, severity: 3),
            score(.anxiety, daysAgo: 5, severity: 2),
            score(.exhaustion, daysAgo: 6, severity: 2),
            score(.bladder, daysAgo: 8, severity: 1),
            score(.hot_flash, daysAgo: 12, severity: 3),
            score(.sleep, daysAgo: 13, severity: 3),
            score(.mood, daysAgo: 14, severity: 3),
            score(.joints, daysAgo: 16, severity: 2),
            score(.hot_flash, daysAgo: 17, severity: 2),
            // Previous cycle (days 1–18 of the cycle that started 41 days ago).
            score(.hot_flash, daysAgo: 41, severity: 4),
            score(.hot_flash, daysAgo: 35, severity: 4),
            score(.hot_flash, daysAgo: 28, severity: 3),
            score(.sleep, daysAgo: 40, severity: 1),
            score(.sleep, daysAgo: 32, severity: 1),
            score(.sleep, daysAgo: 25, severity: 2),
            score(.mood, daysAgo: 38, severity: 2),
            score(.mood, daysAgo: 30, severity: 3),
            score(.vaginal_dryness, daysAgo: 36, severity: 2),
            score(.vaginal_dryness, daysAgo: 27, severity: 3),
            // Cycle that started 74 days ago.
            score(.hot_flash, daysAgo: 74, severity: 3),
            score(.hot_flash, daysAgo: 70, severity: 3),
            score(.hot_flash, daysAgo: 66, severity: 2),
            score(.hot_flash, daysAgo: 55, severity: 3),
            score(.sleep, daysAgo: 73, severity: 2),
            score(.sleep, daysAgo: 68, severity: 2),
            score(.sleep, daysAgo: 61, severity: 3),
            score(.mood, daysAgo: 72, severity: 2),
            score(.mood, daysAgo: 52, severity: 2),
            score(.vaginal_dryness, daysAgo: 69, severity: 2),
            score(.vaginal_dryness, daysAgo: 48, severity: 2),
            // Oldest logged cycle (103 days ago).
            score(.hot_flash, daysAgo: 103, severity: 2),
            score(.hot_flash, daysAgo: 97, severity: 2),
            score(.hot_flash, daysAgo: 90, severity: 3),
            score(.hot_flash, daysAgo: 86, severity: 2),
            score(.sleep, daysAgo: 102, severity: 2),
            score(.sleep, daysAgo: 95, severity: 1),
            score(.sleep, daysAgo: 88, severity: 2),
            score(.mood, daysAgo: 101, severity: 1),
            score(.mood, daysAgo: 92, severity: 2),
            score(.vaginal_dryness, daysAgo: 99, severity: 1),
            score(.vaginal_dryness, daysAgo: 87, severity: 2),
        ]

        let medicationChanges = [
            MedicationChange(
                id: createId(),
                medicationId: estradiol.id,
                nameSnapshot: estradiol.name,
                field: .dose,
                previousValue: "0.25 pump",
                newValue: "0.5 pump",
                effectiveDate: key(55),
                loggedAt: isoNow
            ),
            MedicationChange(
                id: createId(),
                medicationId: estradiol.id,
                nameSnapshot: estradiol.name,
                field: .dose,
                previousValue: "0.5 pump",
                newValue: estradiol.doseLabel,
                effectiveDate: key(10),
                loggedAt: isoNow
            ),
        ]

        return ExportPayload(
            version: 1,
            exportedAt: isoNow,
            medications: meds,
            schedules: schedules,
            doseLogs: doseLogs,
            remarks: [],
            cycleSettings: settings,
            periods: periods,
            symptomScores: symptomScores,
            medicationChanges: medicationChanges
        )
    }

    private static func estradiolDose(
        on date: String,
        firstChange: String,
        secondChange: String,
        current: String
    ) -> String {
        if date < firstChange { return "0.25 pump" }
        if date < secondChange { return "0.5 pump" }
        return current
    }

    private static func log(
        med: Medication,
        schedule: Schedule,
        date: String,
        time: String,
        taken: Bool,
        doseLabel: String? = nil
    ) -> DoseLog {
        let snapshot = taken
            ? (doseLabel ?? ScheduleLogic.effectiveDoseLabel(medication: med, schedule: schedule, dateKey: date))
            : nil
        return DoseLog(
            id: createId(),
            medicationId: med.id,
            scheduleId: schedule.id,
            plannedFor: ScheduleLogic.plannedForIso(dateKey: date, timeOfDay: time),
            status: taken ? .taken : .pending,
            confirmedAt: taken ? ISO8601DateFormatter().string(from: Date()) : nil,
            doseLabel: snapshot
        )
    }
}
