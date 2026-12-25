import Foundation

public struct TakenMedItem: Equatable, Hashable, Sendable {
    public var medicationId: String
    public var name: String
    public var doseLabel: String
    public var count: Int

    public init(medicationId: String, name: String, doseLabel: String, count: Int) {
        self.medicationId = medicationId
        self.name = name
        self.doseLabel = doseLabel
        self.count = count
    }
}

public struct TakenMedsGroup: Equatable, Sendable {
    public var cycleStarts: [String]
    public var items: [TakenMedItem]

    public init(cycleStarts: [String], items: [TakenMedItem]) {
        self.cycleStarts = cycleStarts
        self.items = items
    }
}

public struct TakenMedsCycleLine: Equatable, Sendable {
    public var cycleStart: String
    public var items: [TakenMedItem]

    public init(cycleStart: String, items: [TakenMedItem]) {
        self.cycleStart = cycleStart
        self.items = items
    }
}

public struct TakenMedsOnDaySummary: Equatable, Sendable {
    public var day: Int
    public var remainingCycleStarts: [String]
    public var groups: [TakenMedsGroup]
    public var inlineGroups: [TakenMedsGroup]
    public var cycleLines: [TakenMedsCycleLine]
    public var noneTaken: Bool
    public var allMatch: Bool
    public var hasChangeOnDay: Bool
    public var showAllButton: Bool

    public init(
        day: Int,
        remainingCycleStarts: [String],
        groups: [TakenMedsGroup],
        inlineGroups: [TakenMedsGroup],
        cycleLines: [TakenMedsCycleLine],
        noneTaken: Bool,
        allMatch: Bool,
        hasChangeOnDay: Bool,
        showAllButton: Bool
    ) {
        self.day = day
        self.remainingCycleStarts = remainingCycleStarts
        self.groups = groups
        self.inlineGroups = inlineGroups
        self.cycleLines = cycleLines
        self.noneTaken = noneTaken
        self.allMatch = allMatch
        self.hasChangeOnDay = hasChangeOnDay
        self.showAllButton = showAllButton
    }
}

public enum TakenMedsOnDayLogic {
    public static let inlineGroupLimit = 3

    public static func summarize(
        day: Int,
        cycles: [TrendCycle],
        doseLogs: [DoseLog],
        medications: [Medication],
        medicationChanges: [MedicationChange]
    ) -> TakenMedsOnDaySummary {
        let remaining = cycles
            .filter { $0.dayCount >= day && day >= 1 }
            .sorted { $0.start > $1.start }
        let medById = Dictionary(uniqueKeysWithValues: medications.map { ($0.id, $0) })
        let takenByDate = takenLogsByDate(doseLogs)

        var lines: [TakenMedsCycleLine] = []
        for cycle in remaining {
            let date = DateKeys.addDaysKey(cycle.start, day - 1)
            let items = collapsedItems(
                logs: takenByDate[date] ?? [],
                medications: medById,
                medicationChanges: medicationChanges
            )
            lines.append(TakenMedsCycleLine(cycleStart: cycle.start, items: items))
        }

        let groups = grouped(lines)
        let noneTaken = lines.allSatisfy(\.items.isEmpty)
        let allMatch = Set(lines.map { signature($0.items) }).count <= 1
        let visible = DoseTrendLogic.visibleChanges(medicationChanges)
        let hasChangeOnDay = visible.contains { change in
            remaining.contains { cycle in
                DateKeys.addDaysKey(cycle.start, day - 1) == DateKeys.toDateKey(change.effectiveDate)
            }
        }

        return TakenMedsOnDaySummary(
            day: day,
            remainingCycleStarts: remaining.map(\.start),
            groups: groups,
            inlineGroups: Array(groups.prefix(inlineGroupLimit)),
            cycleLines: lines,
            noneTaken: noneTaken,
            allMatch: allMatch,
            hasChangeOnDay: hasChangeOnDay,
            showAllButton: remaining.count > 1 || groups.count > inlineGroupLimit
        )
    }

    private static func takenLogsByDate(_ doseLogs: [DoseLog]) -> [String: [DoseLog]] {
        var byDate: [String: [DoseLog]] = [:]
        for log in doseLogs where log.status == .taken {
            let date = DateKeys.toDateKey(log.plannedFor)
            byDate[date, default: []].append(log)
        }
        return byDate
    }

    private static func collapsedItems(
        logs: [DoseLog],
        medications: [String: Medication],
        medicationChanges: [MedicationChange]
    ) -> [TakenMedItem] {
        struct Key: Hashable {
            var medicationId: String
            var doseLabel: String
        }
        var counts: [Key: (name: String, count: Int)] = [:]
        for log in logs {
            guard let medication = medications[log.medicationId] else { continue }
            let dose = HistoricalDoseLogic.resolvedLabel(
                log: log,
                medication: medication,
                changes: medicationChanges
            )
            let key = Key(medicationId: medication.id, doseLabel: dose)
            let current = counts[key]
            counts[key] = (medication.name, (current?.count ?? 0) + 1)
        }
        return counts.map { key, value in
            TakenMedItem(
                medicationId: key.medicationId,
                name: value.name,
                doseLabel: key.doseLabel,
                count: value.count
            )
        }
        .sorted {
            if $0.name != $1.name { return $0.name < $1.name }
            if $0.doseLabel != $1.doseLabel { return $0.doseLabel < $1.doseLabel }
            return $0.medicationId < $1.medicationId
        }
    }

    private static func grouped(_ lines: [TakenMedsCycleLine]) -> [TakenMedsGroup] {
        var order: [String] = []
        var startsBySignature: [String: [String]] = [:]
        var itemsBySignature: [String: [TakenMedItem]] = [:]
        for line in lines {
            let key = signature(line.items)
            if startsBySignature[key] == nil {
                order.append(key)
                itemsBySignature[key] = line.items
            }
            startsBySignature[key, default: []].append(line.cycleStart)
        }
        return order.compactMap { key in
            guard let starts = startsBySignature[key], let items = itemsBySignature[key] else {
                return nil
            }
            return TakenMedsGroup(cycleStarts: starts, items: items)
        }
        .sorted { ($0.cycleStarts.first ?? "") > ($1.cycleStarts.first ?? "") }
    }

    private static func signature(_ items: [TakenMedItem]) -> String {
        items.map { "\($0.medicationId)\u{1e}\($0.doseLabel)\u{1e}\($0.count)" }.joined(separator: "\u{1f}")
    }
}
