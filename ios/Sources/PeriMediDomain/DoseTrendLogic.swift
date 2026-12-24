import Foundation

public enum DoseDayKind: Equatable, Sendable {
    case amount(Double)
    case unreadable
}

public struct DoseCyclePoint: Equatable, Sendable {
    public var cycleDay: Int
    public var date: String
    public var kind: DoseDayKind

    public init(cycleDay: Int, date: String, kind: DoseDayKind) {
        self.cycleDay = cycleDay
        self.date = date
        self.kind = kind
    }
}

public struct DoseCycleStrip: Equatable, Sendable {
    public var cycleStart: String
    public var points: [DoseCyclePoint]

    public init(cycleStart: String, points: [DoseCyclePoint]) {
        self.cycleStart = cycleStart
        self.points = points
    }
}

public struct DoseMedChart: Equatable, Sendable {
    public var medicationId: String
    public var name: String
    public var color: String
    public var scaleUnit: DoseUnit
    public var scaleMax: Double
    public var strips: [DoseCycleStrip]
    public var marks: [SymptomChangeMark]
    public var hasLoggedDose: Bool

    public init(
        medicationId: String,
        name: String,
        color: String,
        scaleUnit: DoseUnit,
        scaleMax: Double,
        strips: [DoseCycleStrip],
        marks: [SymptomChangeMark],
        hasLoggedDose: Bool
    ) {
        self.medicationId = medicationId
        self.name = name
        self.color = color
        self.scaleUnit = scaleUnit
        self.scaleMax = scaleMax
        self.strips = strips
        self.marks = marks
        self.hasLoggedDose = hasLoggedDose
    }
}

public enum DoseTrendLogic {
    public static func charts(
        cycles: [TrendCycle],
        medications: [Medication],
        doseLogs: [DoseLog],
        changes: [MedicationChange],
        selectedIds: [String]
    ) -> [DoseMedChart] {
        let byId = Dictionary(uniqueKeysWithValues: medications.map { ($0.id, $0) })
        let visibleChanges = visibleChanges(changes)
        return selectedIds.compactMap { id in
            guard let medication = byId[id] else { return nil }
            return chart(
                medication: medication,
                cycles: cycles,
                doseLogs: doseLogs,
                changes: visibleChanges
            )
        }
    }

    public static func visibleChanges(_ changes: [MedicationChange]) -> [MedicationChange] {
        changes.filter { change in
            if change.field != .dose { return true }
            return !DoseParse.isClarification(from: change.previousValue, to: change.newValue)
        }
    }

    public static func toggling(_ id: String, in current: [String], medications: [Medication]) -> [String] {
        let known = Set(medications.map(\.id))
        var next = current.filter { known.contains($0) }
        if let index = next.firstIndex(of: id) {
            next.remove(at: index)
            return next
        }
        guard known.contains(id) else { return next }
        next.append(id)
        return next
    }

    private static func chart(
        medication: Medication,
        cycles: [TrendCycle],
        doseLogs: [DoseLog],
        changes: [MedicationChange]
    ) -> DoseMedChart {
        let resolved = resolvedLogs(for: medication, doseLogs: doseLogs)
        let scale = scaleUnit(resolved)
        var strips: [DoseCycleStrip] = []
        var peak = 0.0
        var hasLogged = false
        for cycle in cycles {
            var byDay: [Int: DoseDayKind] = [:]
            for item in resolved {
                if item.date < cycle.start || item.date > cycle.end { continue }
                let day = DateKeys.differenceInCalendarDays(fromKey: cycle.start, toKey: item.date) + 1
                guard day >= 1 else { continue }
                hasLogged = true
                switch plotted(item, scale: scale) {
                case .unreadable:
                    if case .amount = byDay[day] { continue }
                    byDay[day] = .unreadable
                case .amount(let value):
                    switch byDay[day] {
                    case .amount(let current):
                        byDay[day] = .amount(current + value)
                    default:
                        byDay[day] = .amount(value)
                    }
                }
            }
            let points = byDay.keys.sorted().map { day in
                let date = DateKeys.addDaysKey(cycle.start, day - 1)
                let kind = byDay[day] ?? .unreadable
                if case .amount(let value) = kind {
                    peak = max(peak, value)
                }
                return DoseCyclePoint(cycleDay: day, date: date, kind: kind)
            }
            strips.append(DoseCycleStrip(cycleStart: cycle.start, points: points))
        }
        let marks = marks(for: medication.id, changes: changes, cycles: cycles)
        return DoseMedChart(
            medicationId: medication.id,
            name: medication.name,
            color: MedColors.resolve(form: medication.form, color: medication.color),
            scaleUnit: scale,
            scaleMax: max(peak, 0),
            strips: strips,
            marks: marks,
            hasLoggedDose: hasLogged
        )
    }

    private struct ResolvedLog {
        var date: String
        var parsed: ParsedDose?
        var stored: String
    }

    private static func resolvedLogs(for medication: Medication, doseLogs: [DoseLog]) -> [ResolvedLog] {
        var rows: [ResolvedLog] = []
        for log in doseLogs where log.status == .taken && log.medicationId == medication.id {
            let stored = (log.doseLabel ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            if stored.isEmpty {
                rows.append(ResolvedLog(date: DateKeys.toDateKey(log.plannedFor), parsed: nil, stored: stored))
                continue
            }
            rows.append(
                ResolvedLog(
                    date: DateKeys.toDateKey(log.plannedFor),
                    parsed: DoseParse.parsedDose(stored),
                    stored: stored
                )
            )
        }
        return applyClarifications(rows)
    }

    private static func applyClarifications(_ rows: [ResolvedLog]) -> [ResolvedLog] {
        var strengthsByAmount: [AmountKey: [DoseStrength]] = [:]
        var perUnit: [DoseUnit: [Double]] = [:]
        for row in rows {
            guard let parsed = row.parsed, let strength = parsed.strength else { continue }
            let key = AmountKey(unit: parsed.unit, amount: parsed.amount)
            strengthsByAmount[key, default: []].append(strength)
            if parsed.unit.isCount, parsed.amount > 0, let mg = DoseParse.milligrams(strength) {
                perUnit[parsed.unit, default: []].append(mg / parsed.amount)
            } else if parsed.unit.isCount, parsed.amount > 0 {
                perUnit[parsed.unit, default: []].append(strength.amount / parsed.amount)
            }
        }

        var uniqueStrength: [AmountKey: DoseStrength] = [:]
        var conflicted = Set<AmountKey>()
        for (key, values) in strengthsByAmount {
            if let first = values.first, values.allSatisfy({ DoseParse.strengthsEqual($0, first) }) {
                uniqueStrength[key] = first
            } else {
                conflicted.insert(key)
            }
        }

        var uniquePerUnit: [DoseUnit: (amount: Double, unit: DoseUnit)] = [:]
        var conflictedUnits = Set<DoseUnit>()
        for (unit, values) in perUnit {
            guard let first = values.first else { continue }
            if values.allSatisfy({ DoseParse.amountsEqual($0, first) }) {
                let sample = rows.compactMap(\.parsed).first { $0.unit == unit && $0.strength != nil }?.strength
                if let sample {
                    uniquePerUnit[unit] = (first, sample.unit.isMass ? .mg : sample.unit)
                }
            } else {
                conflictedUnits.insert(unit)
            }
        }

        return rows.map { row in
            guard var parsed = row.parsed else { return row }
            if parsed.strength != nil { return row }
            let key = AmountKey(unit: parsed.unit, amount: parsed.amount)
            if conflicted.contains(key) { return row }
            if let strength = uniqueStrength[key] {
                parsed.strength = strength
                return ResolvedLog(date: row.date, parsed: parsed, stored: row.stored)
            }
            if parsed.unit.isCount,
               !conflictedUnits.contains(parsed.unit),
               let scaled = uniquePerUnit[parsed.unit]
            {
                parsed.strength = DoseStrength(amount: scaled.amount * parsed.amount, unit: scaled.unit)
                return ResolvedLog(date: row.date, parsed: parsed, stored: row.stored)
            }
            return row
        }
    }

    private struct AmountKey: Hashable {
        var unit: DoseUnit
        var amountKey: String

        init(unit: DoseUnit, amount: Double) {
            self.unit = unit
            self.amountKey = String(format: "%.6f", amount)
        }
    }

    private static func scaleUnit(_ rows: [ResolvedLog]) -> DoseUnit {
        var sawMass = false
        var countUnit: DoseUnit?
        var measure: DoseUnit?
        for row in rows {
            guard let parsed = row.parsed else { continue }
            if parsed.strength?.unit.isMass == true || parsed.unit.isMass {
                sawMass = true
            }
            if parsed.unit.isCount {
                countUnit = countUnit ?? parsed.unit
            } else {
                measure = measure ?? parsed.unit
            }
        }
        if sawMass { return .mg }
        if let countUnit { return countUnit }
        return measure ?? .mg
    }

    private static func plotted(_ row: ResolvedLog, scale: DoseUnit) -> DoseDayKind {
        guard let parsed = row.parsed else { return .unreadable }
        if scale.isMass {
            if let strength = parsed.strength, let mg = DoseParse.milligrams(strength) {
                return .amount(mg)
            }
            if parsed.unit.isMass, let mg = DoseParse.milligrams(DoseStrength(amount: parsed.amount, unit: parsed.unit)) {
                return .amount(mg)
            }
            return .unreadable
        }
        if parsed.unit == scale {
            return .amount(parsed.amount)
        }
        if scale == .iu, parsed.strength?.unit == .iu, let strength = parsed.strength {
            return .amount(strength.amount)
        }
        if parsed.unit == .iu, scale == .iu {
            return .amount(parsed.amount)
        }
        if parsed.unit == .ml, scale == .ml {
            return .amount(parsed.amount)
        }
        return .unreadable
    }

    private static func marks(
        for medicationId: String,
        changes: [MedicationChange],
        cycles: [TrendCycle]
    ) -> [SymptomChangeMark] {
        var out: [SymptomChangeMark] = []
        for cycle in cycles {
            for change in changes where change.medicationId == medicationId {
                let date = DateKeys.toDateKey(change.effectiveDate)
                if date < cycle.start || date > cycle.end { continue }
                let day = DateKeys.differenceInCalendarDays(fromKey: cycle.start, toKey: date) + 1
                guard day >= 1 else { continue }
                out.append(
                    SymptomChangeMark(
                        id: change.id,
                        cycleStart: cycle.start,
                        cycleDay: day,
                        effectiveDate: date,
                        nameSnapshot: change.nameSnapshot,
                        newValue: change.newValue,
                        field: change.field
                    )
                )
            }
        }
        return out
    }
}
