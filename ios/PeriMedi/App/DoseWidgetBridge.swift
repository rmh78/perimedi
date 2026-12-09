import WidgetKit
import PeriMediDomain

@MainActor
enum DoseWidgetBridge {
    private static weak var store: Store?
    private static weak var locale: LocaleController?
    private static var stagedAck: DoseWidgetAck?
    private static var suppressSnapshot = false

    static func install(store: Store, locale: LocaleController) {
        self.store = store
        self.locale = locale
        store.addAfterChange { publish() }
        locale.addOnLanguageChange { publish() }
        MarkTodayMedicationTakenRuntime.run = { medicationId in
            try takeFromWidget(medicationId)
        }
        TakeTrace.record("bridge install")
        applyInbox()
        publish()
    }

    static func applyInbox() {
        let day = DateKeys.todayKey()
        let due = WidgetTakeHandoff.due(WidgetTakeInbox.load(), on: day)
        TakeTrace.record("applyInbox day=\(day) due=\(due.count)")
        var failed: [WidgetTakeReceipt] = []
        for receipt in due {
            do {
                let result = try DoseReminderCenter.shared.markMedicationTaken(medicationId: receipt.medicationId)
                TakeTrace.record("applyInbox \(receipt.medicationId) \(trace(result))")
            } catch {
                TakeTrace.record("applyInbox \(receipt.medicationId) error \(error)")
                failed.append(receipt)
            }
        }
        WidgetTakeInbox.store(failed)
    }

    private static func trace(_ result: MarkMedicationTakenResult) -> String {
        switch result {
        case .taken: return "taken"
        case .alreadyTaken: return "alreadyTaken"
        case .notPlanned: return "notPlanned"
        }
    }

    static func takeFromWidget(_ medicationId: String) throws -> MarkMedicationTakenResult {
        suppressSnapshot = true
        defer {
            suppressSnapshot = false
            publish()
        }
        let before = pendingToday()
        let result = try DoseReminderCenter.shared.markMedicationTaken(medicationId: medicationId)
        WidgetTakeInbox.drop(medicationId: medicationId, day: DateKeys.todayKey())
        guard result == .taken,
              let index = before.firstIndex(where: { $0.medication.id == medicationId }),
              let row = DoseWidgetSnapshot.rows(from: [before[index]]).first
        else {
            return result
        }
        stagedAck = DoseWidgetAck(
            row: row,
            index: index,
            until: Date().addingTimeInterval(DoseWidgetAck.duration)
        )
        return result
    }

    static func publish() {
        guard !suppressSnapshot else { return }
        guard let store, let locale else { return }
        let today = DateKeys.todayKey()
        guard let todayDate = DateKeys.parseDateKey(today) else { return }
        let tomorrowDate = DateKeys.addDays(todayDate, 1)
        let chrome = DoseWidgetChrome.make(t: locale.t)
        let todayMeds = pending(now: todayDate, store: store)
        var snapshot = DoseWidgetSnapshot.make(
            chrome: chrome,
            date: today,
            meds: todayMeds,
            nextDate: DateKeys.toDateKey(tomorrowDate),
            nextMeds: pending(now: tomorrowDate, store: store)
        )
        snapshot.finishedToday = todayMeds.isEmpty && TodayPendingMeds.hasPlanned(
            now: todayDate,
            medications: store.medications,
            schedules: store.schedules,
            doseLogs: store.doseLogs,
            periods: store.periods,
            settings: store.settings
        )
        let staged = stagedAck
        stagedAck = nil
        if let candidate = staged ?? DoseWidgetSnapshotFile.read().ack {
            snapshot.ack = candidate
            if !snapshot.face(at: Date()).showsCheck {
                snapshot.ack = nil
            }
        }
        guard case .visible(let stored) = DoseWidgetSnapshotFile.write(snapshot) else {
            return
        }
        reloadOffMain(after: stored)
    }

    // reloadAllTimelines talks to the widget daemon. Calling it on the
    // main actor froze the app for about 190s after Taken while XCTest
    // waited for the run loop to go idle.
    static var runOffMain: (@escaping () -> Void) -> Void = { body in
        DispatchQueue.global(qos: .utility).async(execute: body)
    }

    private static func reloadOffMain(after _: VisibleSnapshot) {
        let kind = DoseWidgetKind.id
        runOffMain {
            WidgetCenter.shared.reloadTimelines(ofKind: kind)
            WidgetCenter.shared.reloadAllTimelines()
        }
    }

    private static func pendingToday() -> [TodayPendingMedication] {
        guard let store, let today = DateKeys.parseDateKey(DateKeys.todayKey()) else { return [] }
        return pending(now: today, store: store)
    }

    private static func pending(now: Date, store: Store) -> [TodayPendingMedication] {
        TodayPendingMeds.list(
            now: now,
            medications: store.medications,
            schedules: store.schedules,
            doseLogs: store.doseLogs,
            periods: store.periods,
            settings: store.settings
        )
    }
}
