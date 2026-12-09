import WidgetKit
import PeriMediDomain

private func postedWidgetTake(
    _: CFNotificationCenter?,
    _: UnsafeMutableRawPointer?,
    _: CFNotificationName?,
    _: UnsafeRawPointer?,
    _: CFDictionary?
) {
    Task { @MainActor in
        DoseWidgetBridge.applyInbox()
    }
}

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
        watchInbox()
        applyInbox()
        publish()
    }

    private static var watchingInbox = false
    private static var applyingInbox = false

    static func watchInbox() {
        guard !watchingInbox else { return }
        watchingInbox = true
        CFNotificationCenterAddObserver(
            CFNotificationCenterGetDarwinNotifyCenter(),
            nil,
            postedWidgetTake,
            WidgetTakeInbox.signal,
            nil,
            .deliverImmediately
        )
    }

    static func applyInbox() {
        guard !applyingInbox else { return }
        applyingInbox = true
        defer { applyingInbox = false }
        let due = WidgetTakeHandoff.due(WidgetTakeInbox.load(), on: DateKeys.todayKey())
        var failed: [WidgetTakeReceipt] = []
        for receipt in due {
            do {
                _ = try DoseReminderCenter.shared.markMedicationTaken(medicationId: receipt.medicationId)
            } catch {
                failed.append(receipt)
            }
        }
        WidgetTakeInbox.store(failed)
    }

    static func takeFromWidget(_ medicationId: String) throws -> MarkMedicationTakenResult {
        WidgetTakeInbox.commit(medicationId: medicationId, day: DateKeys.todayKey(), at: Date())
        suppressSnapshot = true
        defer {
            suppressSnapshot = false
            publish()
        }
        let before = pendingToday()
        let result = try DoseReminderCenter.shared.markMedicationTaken(medicationId: medicationId)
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
