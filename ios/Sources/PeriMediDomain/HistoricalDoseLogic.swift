import Foundation

public enum HistoricalDoseLogic {
    public static func resolvedLabel(
        log: DoseLog,
        medication: Medication,
        changes: [MedicationChange]
    ) -> String {
        let stored = (log.doseLabel ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        if !stored.isEmpty {
            return stored
        }
        return fallbackLabel(
            logDate: DateKeys.toDateKey(log.plannedFor),
            medication: medication,
            doseChanges: orderedDoseChanges(for: medication.id, changes: changes)
        )
    }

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
                if left.element.loggedAt != right.element.loggedAt {
                    return left.element.loggedAt < right.element.loggedAt
                }
                return left.offset < right.offset
            }
            .map(\.element)
    }

    private static func fallbackLabel(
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
}
