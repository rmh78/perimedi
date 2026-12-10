import AppIntents
import SwiftData
import UIKit
import XCTest
import PeriMediDomain
@testable import PeriMedi

@MainActor
final class DoseWidgetBridgeTests: XCTestCase {
    private nonisolated static let foldSuiteName = "perimedi.widget-bridge"

    override func setUp() {
        super.setUp()
        WidgetTakeInbox.store([])
        WidgetTakeTrace.reset()
    }

    override func tearDown() {
        WidgetTakeInbox.store([])
        WidgetTakeTrace.reset()
        DoseWidgetSnapshotFile.refuseNextWrite = false
        DoseWidgetBridge.runOffMain = { body in
            DispatchQueue.global(qos: .utility).async(execute: body)
        }
        UserDefaults(suiteName: Self.foldSuiteName)?.removePersistentDomain(forName: Self.foldSuiteName)
        super.tearDown()
    }

    func testFailedTakeRepublishesTakeWithoutAck() throws {
        let prior = DoseWidgetSnapshotFile.read()
        defer { _ = DoseWidgetSnapshotFile.write(prior) }

        let container = try ModelContainer(
            for: PersistenceController.schema,
            configurations: [
                ModelConfiguration(
                    "widget-bridge",
                    schema: PersistenceController.schema,
                    isStoredInMemoryOnly: true,
                    cloudKitDatabase: .none
                ),
            ]
        )
        let defaults = try XCTUnwrap(UserDefaults(suiteName: Self.foldSuiteName))
        defaults.removePersistentDomain(forName: Self.foldSuiteName)
        let store = Store(container: container, foldDefaults: defaults)
        let medicationId = "bridge-fail"
        try store.upsertMedication(
            Medication(
                id: medicationId,
                name: "Estrogen",
                form: .PILL,
                doseLabel: "1 mg",
                createdAt: "t"
            )
        )
        try store.upsertSchedule(
            Schedule(
                id: "bridge-fail-schedule",
                medicationId: medicationId,
                daysOfWeek: [],
                timeOfDay: "08:00",
                times: ["08:00"],
                active: true,
                cycleRule: .none
            )
        )

        let locale = LocaleController()
        let today = DateKeys.todayKey()
        var blank = DoseWidgetSnapshot.make(
            chrome: DoseWidgetChrome.make(t: locale.t),
            date: today,
            meds: [],
            nextDate: DateKeys.addDaysKey(today, 1),
            nextMeds: []
        )
        blank.ack = nil
        guard case .visible = DoseWidgetSnapshotFile.write(blank) else {
            XCTFail("blank snapshot was not stored")
            return
        }

        DoseWidgetBridge.install(store: store, locale: locale)
        let reminder = DoseReminderCenter.shared
        let savedStore = reminder.store
        reminder.store = nil
        defer { reminder.store = savedStore }

        XCTAssertThrowsError(try DoseWidgetBridge.takeFromWidget(medicationId))

        let snapshot = DoseWidgetSnapshotFile.read()
        XCTAssertNil(snapshot.ack)
        let face = snapshot.face(at: Date())
        let row = try XCTUnwrap(face.rows.first { $0.medicationId == medicationId })
        guard case .take = row.control else {
            return XCTFail("failed take left \(row.control)")
        }
        XCTAssertFalse(face.showsCheck)
    }

    func testRefusedWidgetWriteAfterTakeDoesNotReload() throws {
        let prior = DoseWidgetSnapshotFile.read()
        defer { _ = DoseWidgetSnapshotFile.write(prior) }

        let container = try ModelContainer(
            for: PersistenceController.schema,
            configurations: [
                ModelConfiguration(
                    "widget-bridge-refuse",
                    schema: PersistenceController.schema,
                    isStoredInMemoryOnly: true,
                    cloudKitDatabase: .none
                ),
            ]
        )
        let defaults = try XCTUnwrap(UserDefaults(suiteName: Self.foldSuiteName))
        defaults.removePersistentDomain(forName: Self.foldSuiteName)
        let store = Store(container: container, foldDefaults: defaults)
        let medicationId = "bridge-refuse"
        try store.upsertMedication(
            Medication(
                id: medicationId,
                name: "Estrogen",
                form: .PILL,
                doseLabel: "1 mg",
                createdAt: "t"
            )
        )
        try store.upsertSchedule(
            Schedule(
                id: "bridge-refuse-schedule",
                medicationId: medicationId,
                daysOfWeek: [],
                timeOfDay: "08:00",
                times: ["08:00"],
                active: true,
                cycleRule: .none
            )
        )

        let reminder = DoseReminderCenter.shared
        let savedStore = reminder.store
        reminder.store = store
        defer { reminder.store = savedStore }

        let locale = LocaleController()
        DoseWidgetBridge.install(store: store, locale: locale)

        var hops = 0
        DoseWidgetBridge.runOffMain = { _ in hops += 1 }
        DoseWidgetBridge.publish()
        XCTAssertEqual(hops, 1)

        DoseWidgetSnapshotFile.refuseNextWrite = true
        XCTAssertEqual(try DoseWidgetBridge.takeFromWidget(medicationId), .taken)
        XCTAssertEqual(hops, 1)
    }

    func testQueuedWidgetTakeMarksOneDose() throws {
        let container = try ModelContainer(
            for: PersistenceController.schema,
            configurations: [
                ModelConfiguration(
                    "widget-bridge-queue",
                    schema: PersistenceController.schema,
                    isStoredInMemoryOnly: true,
                    cloudKitDatabase: .none
                ),
            ]
        )
        let defaults = try XCTUnwrap(UserDefaults(suiteName: Self.foldSuiteName))
        defaults.removePersistentDomain(forName: Self.foldSuiteName)
        let store = Store(container: container, foldDefaults: defaults)
        let medicationId = "bridge-queue"
        try store.upsertMedication(
            Medication(
                id: medicationId,
                name: "Estrogen",
                form: .PILL,
                doseLabel: "1 mg",
                createdAt: "t"
            )
        )
        try store.upsertSchedule(
            Schedule(
                id: "bridge-queue-schedule",
                medicationId: medicationId,
                daysOfWeek: [],
                timeOfDay: "08:00",
                times: ["08:00"],
                active: true,
                cycleRule: .none
            )
        )
        let reminder = DoseReminderCenter.shared
        let savedStore = reminder.store
        reminder.store = store
        defer { reminder.store = savedStore }

        let day = DateKeys.todayKey()
        WidgetTakeInbox.store([
            WidgetTakeReceipt(medicationId: medicationId, day: day),
            WidgetTakeReceipt(medicationId: medicationId, day: "2000-01-01"),
        ])
        DoseWidgetBridge.applyInbox()
        XCTAssertEqual(store.doseLogs.filter { $0.medicationId == medicationId && $0.status == .taken }.count, 1)
        DoseWidgetBridge.applyInbox()
        XCTAssertEqual(store.doseLogs.filter { $0.medicationId == medicationId && $0.status == .taken }.count, 1)
        XCTAssertTrue(WidgetTakeInbox.load().isEmpty)
    }

    func testWrittenTakeIsNotReappliedAfterUntake() throws {
        let container = try ModelContainer(
            for: PersistenceController.schema,
            configurations: [
                ModelConfiguration(
                    "widget-bridge-untake",
                    schema: PersistenceController.schema,
                    isStoredInMemoryOnly: true,
                    cloudKitDatabase: .none
                ),
            ]
        )
        let defaults = try XCTUnwrap(UserDefaults(suiteName: Self.foldSuiteName))
        defaults.removePersistentDomain(forName: Self.foldSuiteName)
        let store = Store(container: container, foldDefaults: defaults)
        let medicationId = "bridge-untake"
        let scheduleId = "bridge-untake-schedule"
        try store.upsertMedication(
            Medication(
                id: medicationId,
                name: "Estrogen",
                form: .PILL,
                doseLabel: "1 mg",
                createdAt: "t"
            )
        )
        try store.upsertSchedule(
            Schedule(
                id: scheduleId,
                medicationId: medicationId,
                daysOfWeek: [],
                timeOfDay: "08:00",
                times: ["08:00"],
                active: true,
                cycleRule: .none
            )
        )
        let reminder = DoseReminderCenter.shared
        let savedStore = reminder.store
        reminder.store = store
        defer { reminder.store = savedStore }
        let locale = LocaleController()
        DoseWidgetBridge.install(store: store, locale: locale)

        let day = DateKeys.todayKey()
        WidgetTakeInbox.store([WidgetTakeReceipt(medicationId: medicationId, day: day)])
        XCTAssertEqual(try DoseWidgetBridge.takeFromWidget(medicationId), .taken)
        XCTAssertTrue(WidgetTakeInbox.load().filter { $0.medicationId == medicationId }.isEmpty)

        try store.setDoseStatus(
            medicationId: medicationId,
            scheduleId: scheduleId,
            date: day,
            timeOfDay: "08:00",
            status: .pending,
            existingLogId: store.doseLogs.first { $0.medicationId == medicationId }?.id
        )
        DoseWidgetBridge.applyInbox()
        XCTAssertEqual(store.doseLogs.filter { $0.medicationId == medicationId && $0.status == .taken }.count, 0)
        XCTAssertEqual(store.doseLogs.filter { $0.medicationId == medicationId && $0.status == .pending }.count, 1)
    }

    #if compiler(>=6.4)
    func testHomeScreenTakeRunsInTheMainApp() {
        guard #available(iOS 27, *) else { return }
        XCTAssertEqual(MarkTodayMedicationTakenIntent.allowedExecutionTargets, .main)
    }
    #endif

    func testPerformRecordsTakenWithoutASecondCall() async throws {
        let previous = MarkTodayMedicationTakenRuntime.run
        defer { MarkTodayMedicationTakenRuntime.run = previous }
        var calls = 0
        MarkTodayMedicationTakenRuntime.run = { id in
            calls += 1
            XCTAssertEqual(id, "trace-taken")
            return .taken
        }
        _ = try await MarkTodayMedicationTakenIntent(medicationId: "trace-taken").perform()
        XCTAssertEqual(calls, 1)
        XCTAssertTrue(WidgetTakeInbox.load().isEmpty)
        let stored = WidgetTakeTrace.lines()
        XCTAssertEqual(stored.map(\.event), ["start", "finish"])
        XCTAssertEqual(stored.last?.doseWrite, true)
        XCTAssertEqual(stored.last?.result, "taken")
        XCTAssertEqual(stored.last?.hosted, true)
        XCTAssertNil(stored.last?.error)
        XCTAssertEqual(stored.first?.bundleId, Bundle.main.bundleIdentifier ?? "unknown")
        XCTAssertEqual(WidgetTakeTrace.pasteboardName, "perimedi.widget-take-trace")
        let board = UIPasteboard(name: UIPasteboard.Name(WidgetTakeTrace.pasteboardName), create: false)
        XCTAssertEqual(board?.string, WidgetTakeTrace.text())
    }

    func testPerformRecordsSaveFailedAndRethrows() async {
        let previous = MarkTodayMedicationTakenRuntime.run
        defer { MarkTodayMedicationTakenRuntime.run = previous }
        var calls = 0
        MarkTodayMedicationTakenRuntime.run = { _ in
            calls += 1
            throw MarkDoseTakenError.saveFailed
        }
        do {
            _ = try await MarkTodayMedicationTakenIntent(medicationId: "trace-fail").perform()
            XCTFail("expected saveFailed")
        } catch let error as MarkDoseTakenError {
            XCTAssertEqual(error, .saveFailed)
        } catch {
            XCTFail("unexpected \(error)")
        }
        XCTAssertEqual(calls, 1)
        let stored = WidgetTakeTrace.lines()
        XCTAssertEqual(stored.map(\.event), ["start", "finish"])
        XCTAssertEqual(stored.last?.doseWrite, false)
        XCTAssertEqual(stored.last?.error, "saveFailed")
        XCTAssertNil(stored.last?.result)
    }

    func testPerformWithoutHostRecordsReceiptAndNoDoseWrite() async throws {
        let previous = MarkTodayMedicationTakenRuntime.run
        let prior = DoseWidgetSnapshotFile.read()
        defer {
            MarkTodayMedicationTakenRuntime.run = previous
            _ = DoseWidgetSnapshotFile.write(prior)
            WidgetTakeInbox.store([])
        }
        MarkTodayMedicationTakenRuntime.run = nil
        _ = try await MarkTodayMedicationTakenIntent(medicationId: "trace-receipt").perform()
        XCTAssertTrue(WidgetTakeInbox.load().contains { $0.medicationId == "trace-receipt" })
        let stored = WidgetTakeTrace.lines()
        XCTAssertEqual(stored.map(\.event), ["start", "finish"])
        XCTAssertEqual(stored.last?.hosted, false)
        XCTAssertEqual(stored.last?.doseWrite, false)
        XCTAssertEqual(stored.last?.receipt, true)
        XCTAssertNil(stored.last?.error)
    }

    func testPerformAlreadyTakenRecordsNoDoseWrite() async throws {
        let previous = MarkTodayMedicationTakenRuntime.run
        defer { MarkTodayMedicationTakenRuntime.run = previous }
        MarkTodayMedicationTakenRuntime.run = { _ in .alreadyTaken }
        _ = try await MarkTodayMedicationTakenIntent(medicationId: "trace-already").perform()
        let finish = try XCTUnwrap(WidgetTakeTrace.lines().last)
        XCTAssertEqual(finish.event, "finish")
        XCTAssertEqual(finish.doseWrite, false)
        XCTAssertEqual(finish.result, "alreadyTaken")
        XCTAssertNil(finish.error)
        XCTAssertNil(finish.receipt)
    }

    func testTraceKeepsTheLatestLines() {
        for index in 0..<20 {
            WidgetTakeTrace.recordStart(medicationId: "m\(index)", hosted: true)
        }
        let stored = WidgetTakeTrace.lines()
        XCTAssertEqual(stored.count, WidgetTakeTrace.maxLines)
        XCTAssertEqual(stored.first?.medicationId, "m4")
        XCTAssertEqual(stored.last?.medicationId, "m19")
        XCTAssertEqual(stored.last?.event, "start")
    }

    func testTraceResetClearsTheLog() {
        WidgetTakeTrace.recordStart(medicationId: "gone", hosted: false)
        XCTAssertFalse(WidgetTakeTrace.text().isEmpty)
        WidgetTakeTrace.reset()
        XCTAssertEqual(WidgetTakeTrace.text(), "")
        XCTAssertTrue(WidgetTakeTrace.lines().isEmpty)
        let board = UIPasteboard(name: UIPasteboard.Name(WidgetTakeTrace.pasteboardName), create: false)
        XCTAssertNil(board?.string)
    }
}
