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
    public var scaleMin: Double
    public var scaleMax: Double
    public var strips: [DoseCycleStrip]
    public var marks: [SymptomChangeMark]
    public var hasLoggedDose: Bool

    public init(
        medicationId: String,
        name: String,
        color: String,
        scaleUnit: DoseUnit,
        scaleMin: Double,
        scaleMax: Double,
        strips: [DoseCycleStrip],
        marks: [SymptomChangeMark],
        hasLoggedDose: Bool
    ) {
        self.medicationId = medicationId
        self.name = name
        self.color = color
        self.scaleUnit = scaleUnit
        self.scaleMin = scaleMin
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
        let visible = visibleChanges(changes)
        return selectedIds.compactMap { id in
            guard let medication = byId[id] else { return nil }
            return chart(
                medication: medication,
                cycles: cycles,
                doseLogs: doseLogs,
                changes: changes,
                visibleChanges: visible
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
        changes: [MedicationChange],
        visibleChanges: [MedicationChange]
    ) -> DoseMedChart {
        let resolved = resolvedLogs(
            for: medication,
            doseLogs: doseLogs,
            changes: changes,
            resolveMissingDose: true
        )
        let scale = scaleUnit(resolved, cycles: cycles)
        var strips: [DoseCycleStrip] = []
        var peak = 0.0
        var floor: Double?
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
                    floor = min(floor ?? value, value)
                }
                return DoseCyclePoint(cycleDay: day, date: date, kind: kind)
            }
            strips.append(DoseCycleStrip(cycleStart: cycle.start, points: points))
        }
        let marks = marks(for: medication.id, changes: visibleChanges, cycles: cycles)
        return DoseMedChart(
            medicationId: medication.id,
            name: medication.name,
            color: MedColors.resolve(form: medication.form, color: medication.color),
            scaleUnit: scale,
            scaleMin: floor ?? 0,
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

    private static func resolvedLogs(
        for medication: Medication,
        doseLogs: [DoseLog],
        changes: [MedicationChange] = [],
        resolveMissingDose: Bool = false
    ) -> [ResolvedLog] {
        let doseChanges = orderedDoseChanges(for: medication.id, changes: changes)
        var rows: [ResolvedLog] = []
        for log in doseLogs where log.status == .taken && log.medicationId == medication.id {
            let date = DateKeys.toDateKey(log.plannedFor)
            let stored = (log.doseLabel ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            let label: String
            if !stored.isEmpty {
                label = stored
            } else if resolveMissingDose {
                label = fallbackDoseLabel(
                    logDate: date,
                    medication: medication,
                    doseChanges: doseChanges
                )
            } else {
                label = stored
            }
            if label.isEmpty {
                rows.append(ResolvedLog(date: date, parsed: nil, stored: label))
                continue
            }
            rows.append(
                ResolvedLog(
                    date: date,
                    parsed: DoseParse.parsedDose(label),
                    stored: label
                )
            )
        }
        return applyClarifications(rows)
    }

    /// Dose edits for one medication, oldest first. Same-day rows keep input order so the last edit wins.
    private static func orderedDoseChanges(
        for medicationId: String,
        changes: [MedicationChange]
    ) -> [MedicationChange] {
        changes.enumerated()
            .filter { $0.element.medicationId == medicationId && $0.element.field == .dose }
            .sorted { left, right in
                let leftDate = DateKeys.toDateKey(left.element.effectiveDate)
                let rightDate = DateKeys.toDateKey(right.element.effectiveDate)
                if leftDate != rightDate { return leftDate < rightDate }
                return left.offset < right.offset
            }
            .map(\.element)
    }

    private static func fallbackDoseLabel(
        logDate: String,
        medication: Medication,
        doseChanges: [MedicationChange]
    ) -> String {
        if let latest = doseChanges.last(where: { DateKeys.toDateKey($0.effectiveDate) <= logDate }) {
            let newValue = latest.newValue.trimmingCharacters(in: .whitespacesAndNewlines)
            if !newValue.isEmpty { return newValue }
        } else if let earliest = doseChanges.first,
                  logDate < DateKeys.toDateKey(earliest.effectiveDate)
        {
            let previous = earliest.previousValue.trimmingCharacters(in: .whitespacesAndNewlines)
            if !previous.isEmpty { return previous }
        }
        return medication.doseLabel.trimmingCharacters(in: .whitespacesAndNewlines)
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

    public static func scaleLabel(
        unit: DoseUnit,
        min: Double,
        max: Double,
        languageCode: String
    ) -> String {
        let name = DoseParse.unitName(unit, amount: max == 0 ? 2 : max, languageCode: languageCode)
        if max > 0, !DoseParse.amountsEqual(min, max) {
            let low = DoseParse.formatAmount(min, languageCode: languageCode)
            let high = DoseParse.formatAmount(max, languageCode: languageCode)
            return "\(low)–\(high) \(name)"
        }
        return name
    }

    public static func displayDose(
        stored: String,
        medicationId: String,
        doseLogs: [DoseLog],
        languageCode: String
    ) -> String {
        let trimmed = stored.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let parsed = DoseParse.parsedDose(trimmed), parsed.strength == nil else {
            return DoseUnitCopy.display(trimmed, languageCode: languageCode)
        }
        let rows = resolvedLogs(
            for: Medication(id: medicationId, name: "", form: .OTHER, doseLabel: trimmed, createdAt: ""),
            doseLogs: doseLogs
        )
        if let filled = rows.first(where: {
            $0.stored.trimmingCharacters(in: .whitespacesAndNewlines) == trimmed
                && $0.parsed?.strength != nil
                && $0.parsed?.unit == parsed.unit
                && DoseParse.amountsEqual($0.parsed?.amount ?? -1, parsed.amount)
        })?.parsed {
            return DoseParse.format(filled, languageCode: languageCode)
        }
        return DoseUnitCopy.display(trimmed, languageCode: languageCode)
    }

    private static func scaleUnit(_ rows: [ResolvedLog], cycles: [TrendCycle]) -> DoseUnit {
        var counts: [DoseUnit: Int] = [:]
        var latest: [DoseUnit: String] = [:]
        for row in rows {
            guard cycles.contains(where: { row.date >= $0.start && row.date <= $0.end }) else { continue }
            guard let unit = row.parsed?.unit else { continue }
            counts[unit, default: 0] += 1
            if let seen = latest[unit] {
                if row.date > seen { latest[unit] = row.date }
            } else {
                latest[unit] = row.date
            }
        }
        let ranked = counts.keys.sorted { left, right in
            let leftCount = counts[left] ?? 0
            let rightCount = counts[right] ?? 0
            if leftCount != rightCount { return leftCount > rightCount }
            return (latest[left] ?? "") > (latest[right] ?? "")
        }
        return ranked.first ?? .mg
    }

    private static func plotted(_ row: ResolvedLog, scale: DoseUnit) -> DoseDayKind {
        guard let parsed = row.parsed else { return .unreadable }
        if parsed.unit == scale {
            return .amount(parsed.amount)
        }
        if scale.isMass, parsed.unit.isMass,
           let mg = DoseParse.milligrams(DoseStrength(amount: parsed.amount, unit: parsed.unit)),
           let amount = amount(mg, in: scale)
        {
            return .amount(amount)
        }
        return .unreadable
    }

    private static func amount(_ milligrams: Double, in unit: DoseUnit) -> Double? {
        switch unit {
        case .mg:
            return milligrams
        case .mcg:
            return milligrams * 1000
        case .g:
            return milligrams / 1000
        default:
            return nil
        }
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
