import Foundation

public struct WidgetTakeReceipt: Codable, Equatable, Sendable {
    public var medicationId: String
    public var day: String

    public init(medicationId: String, day: String) {
        self.medicationId = medicationId
        self.day = day
    }
}

public enum WidgetTakeHandoff {
    public static func enqueue(
        _ receipt: WidgetTakeReceipt,
        into queued: [WidgetTakeReceipt]
    ) -> [WidgetTakeReceipt] {
        guard !receipt.medicationId.isEmpty, !receipt.day.isEmpty else { return queued }
        if queued.contains(where: {
            $0.medicationId == receipt.medicationId && $0.day == receipt.day
        }) {
            return queued
        }
        return queued + [receipt]
    }

    /// Receipts for `day` are applied once. Any other day is dropped.
    public static func due(_ queued: [WidgetTakeReceipt], on day: String) -> [WidgetTakeReceipt] {
        var seen = Set<String>()
        return queued.filter { receipt in
            guard receipt.day == day else { return false }
            return seen.insert(receipt.medicationId).inserted
        }
    }
}

extension DoseWidgetSnapshot {
    /// The widget face after Take, before the app store write finishes.
    /// Nil when this snapshot has no pending row for the medication.
    public func markingTaken(medicationId: String, at now: Date) -> DoseWidgetSnapshot? {
        guard let index = meds.firstIndex(where: { $0.medicationId == medicationId }) else { return nil }
        let row = meds[index]
        let remaining = meds.enumerated().compactMap { offset, med in
            offset == index ? nil : med
        }
        return DoseWidgetSnapshot(
            version: version,
            chrome: chrome,
            date: date,
            meds: remaining,
            nextDate: nextDate,
            nextMeds: nextMeds,
            ack: DoseWidgetAck(
                row: row,
                index: index,
                until: now.addingTimeInterval(DoseWidgetAck.duration)
            ),
            finishedToday: finishedToday || remaining.isEmpty
        )
    }
}
