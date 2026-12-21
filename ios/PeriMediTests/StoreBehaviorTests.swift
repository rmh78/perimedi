import SwiftData
import XCTest
import PeriMediDomain
@testable import PeriMedi

@MainActor
final class StoreBehaviorTests: XCTestCase {
    func testBackupV1RoundTripMatchesFixtureAfterWipe() throws {
        let fixtureURL = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appendingPathComponent("Tests/PeriMediDomainTests/Fixtures/export-v1.json")
        let fixture = try BackupCodec.decode(Data(contentsOf: fixtureURL))
        let suite = "perimedi.backup-v1-round-trip"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defaults.removePersistentDomain(forName: suite)
        defer { defaults.removePersistentDomain(forName: suite) }

        let container = try Self.memoryContainer(name: "backup-v1-round-trip")
        let store = Store(container: container, foldDefaults: defaults)
        try store.replaceAll(with: fixture)
        let exported = store.exportPayload()
        XCTAssertEqual(Self.aligned(exported, exportedAt: fixture.exportedAt), Self.aligned(fixture, exportedAt: fixture.exportedAt))

        try store.clearAll()
        XCTAssertEqual(store.medications, [])
        XCTAssertEqual(store.schedules, [])
        XCTAssertEqual(store.doseLogs, [])
        XCTAssertEqual(store.remarks, [])
        XCTAssertEqual(store.periods, [])
        XCTAssertEqual(store.symptomScores, [])

        try store.replaceAll(with: exported)
        let again = store.exportPayload()
        XCTAssertEqual(Self.aligned(again, exportedAt: exported.exportedAt), Self.aligned(exported, exportedAt: exported.exportedAt))
        XCTAssertNil(store.lastError)
    }

    func testRefreshAfterTheCallerReleasesTheContainer() async throws {
        let suite = "perimedi.drop-container"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defaults.removePersistentDomain(forName: suite)
        defer { defaults.removePersistentDomain(forName: suite) }
        let store: Store? = autoreleasepool {
            var container: ModelContainer? = try? Self.memoryContainer(name: "drop-\(UUID().uuidString)")
            guard let created = container else { return nil }
            let store = Store(container: created, foldDefaults: defaults)
            container = nil
            return store
        }
        let kept = try XCTUnwrap(store)
        NotificationCenter.default.post(name: .NSPersistentStoreRemoteChange, object: nil)
        try await Task.sleep(nanoseconds: 400_000_000)
        kept.refresh()
        XCTAssertEqual(kept.medications, [])
        XCTAssertNil(kept.lastError)
    }

    func testPreviousSchemaOpensAndRowsSurvive() throws {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("perimedi-previous-schema-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }
        let storeURL = root.appendingPathComponent("Previous.store")
        let previous = Schema([
            SDMedication.self,
            SDSchedule.self,
            SDDoseLog.self,
            SDRemark.self,
            SDSymptomScore.self,
            SDPeriod.self,
            SDCycleSettings.self,
        ])
        try Self.writePreviousStore(schema: previous, url: storeURL)

        let current = ModelConfiguration(
            "current",
            schema: PersistenceController.schema,
            url: storeURL,
            cloudKitDatabase: .none
        )
        let container = try ModelContainer(for: PersistenceController.schema, configurations: [current])
        let suite = "perimedi.previous-schema"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defaults.removePersistentDomain(forName: suite)
        defer { defaults.removePersistentDomain(forName: suite) }
        let store = Store(container: container, foldDefaults: defaults)
        XCTAssertEqual(store.medications.map(\.name), ["Estradiol gel"])
        XCTAssertEqual(store.periods.map(\.startDate), ["2026-07-29"])
        XCTAssertEqual(store.customSymptoms, [])
        XCTAssertEqual(store.medicationChanges, [])
        XCTAssertNil(store.lastError)
    }

    func testTakenDoseKeepsSnapshotAfterLaterDoseChange() throws {
        let store = try Self.seedDoseStore(name: "dose-snapshot")
        try store.setDoseStatus(
            medicationId: "snap-med",
            scheduleId: "snap-sched",
            date: "2026-03-07",
            timeOfDay: "07:30",
            status: .taken,
            existingLogId: nil
        )
        XCTAssertEqual(store.doseLogs.map(\.doseLabel), ["1 pump"])

        try store.setDoseStatus(
            medicationId: "snap-med",
            scheduleId: "snap-sched",
            date: "2026-03-07",
            timeOfDay: "07:30",
            status: .taken,
            existingLogId: store.doseLogs.first?.id
        )
        XCTAssertEqual(store.doseLogs.map(\.doseLabel), ["1 pump"])

        try store.upsertMedication(
            Medication(
                id: "snap-med",
                name: "Estrogel",
                form: .CREAM,
                doseLabel: "2 pumps",
                createdAt: "t"
            )
        )
        XCTAssertEqual(store.doseLogs.map(\.doseLabel), ["1 pump"])
        XCTAssertEqual(store.medications.first?.doseLabel, "2 pumps")

        try store.setDoseStatus(
            medicationId: "snap-med",
            scheduleId: "snap-sched",
            date: "2026-03-07",
            timeOfDay: "07:30",
            status: .pending,
            existingLogId: store.doseLogs.first?.id
        )
        XCTAssertEqual(store.doseLogs.map(\.status), [.pending])
        XCTAssertEqual(store.doseLogs.map(\.doseLabel), [nil])
    }

    func testExportImportKeepsDoseLabelAndLegacyImportDecodesNil() throws {
        let store = try Self.seedDoseStore(name: "dose-export")
        try store.setDoseStatus(
            medicationId: "snap-med",
            scheduleId: "snap-sched",
            date: "2026-03-07",
            timeOfDay: "07:30",
            status: .taken,
            existingLogId: nil
        )
        let exported = store.exportPayload()
        XCTAssertEqual(exported.doseLogs.first?.doseLabel, "1 pump")
        try store.clearAll()
        try store.replaceAll(with: exported)
        XCTAssertEqual(store.doseLogs.first?.doseLabel, "1 pump")

        let legacy = """
        {"version":1,"exportedAt":"t","medications":[{"id":"snap-med","name":"Estrogel","form":"CREAM","doseLabel":"2 pumps","createdAt":"t"}],"schedules":[{"id":"snap-sched","medicationId":"snap-med","daysOfWeek":[],"timeOfDay":"07:30","times":["07:30"],"active":true,"cycleRule":"none"}],"doseLogs":[{"id":"legacy-log","medicationId":"snap-med","scheduleId":"snap-sched","plannedFor":"2026-03-07T07:30:00","status":"taken"}],"remarks":[],"cycleSettings":{"id":"default","averageCycleLength":28,"averagePeriodLength":5},"periods":[]}
        """
        try store.replaceAll(with: try BackupCodec.decode(Data(legacy.utf8)))
        XCTAssertEqual(store.doseLogs.map(\.id), ["legacy-log"])
        XCTAssertNil(store.doseLogs.first?.doseLabel)
    }

    func testStaleLaneTapAfterNotificationTakeKeepsOneLog() throws {
        let container = try Self.memoryContainer(name: "stale-lane-\(UUID().uuidString)")
        let store = Store(container: container)
        let medicationId = "stale-lane-med"
        let scheduleId = "stale-lane-schedule"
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
                timeOfDay: "09:00",
                times: ["09:00"],
                active: true,
                cycleRule: .none
            )
        )
        let identity = PlannedSlotIdentity(
            medicationId: medicationId,
            scheduleId: scheduleId,
            date: DateKeys.todayKey(),
            timeOfDay: "09:00"
        )
        let center = DoseReminderCenter.shared
        let savedStore = center.store
        ReminderDelivery.installForTest(
            add: { _, done in done() },
            remove: { _ in },
            pending: { [] },
            auth: { .authorized }
        )
        center.store = store
        defer {
            center.store = savedStore
            ReminderDelivery.resetForTest()
        }

        let taken = try center.markSlotTaken(identity)
        let afterNotification = Self.slotLogs(store, identity: identity)
        XCTAssertEqual(taken, .taken)
        XCTAssertEqual(
            afterNotification.map(\.status),
            [.taken],
            "notification take logs \(afterNotification.map { "\($0.id) \($0.status)" })"
        )

        center.setSlotStatuses(
            medicationId: medicationId,
            slots: [
                SlotStatusWrite(
                    scheduleId: identity.scheduleId,
                    date: identity.date,
                    timeOfDay: identity.timeOfDay,
                    existingLogId: nil
                ),
            ],
            status: .taken
        )

        let afterLane = Self.slotLogs(store, identity: identity)
        XCTAssertEqual(
            afterLane.map(\.status),
            [.taken],
            "stale lane tap logs \(afterLane.map { "\($0.id) \($0.status)" })"
        )
    }

    private static func slotLogs(_ store: Store, identity: PlannedSlotIdentity) -> [DoseLog] {
        let planned = ScheduleLogic.plannedForIso(dateKey: identity.date, timeOfDay: identity.timeOfDay)
        return store.doseLogs.filter {
            $0.scheduleId == identity.scheduleId && $0.plannedFor == planned
        }
    }

    private static func writePreviousStore(schema: Schema, url: URL) throws {
        let config = ModelConfiguration(
            "previous",
            schema: schema,
            url: url,
            cloudKitDatabase: .none
        )
        let container = try ModelContainer(for: schema, configurations: [config])
        let context = container.mainContext
        let medication = SDMedication()
        medication.apply(Medication(
            id: "med-e2",
            name: "Estradiol gel",
            form: .CREAM,
            doseLabel: "1 pump",
            createdAt: "2026-08-07T12:00:00.000Z"
        ))
        context.insert(medication)
        let period = SDPeriod()
        period.apply(Period(id: "per-1", startDate: "2026-07-29", endDate: "2026-08-02", flowNote: .light))
        context.insert(period)
        let settings = SDCycleSettings()
        settings.apply(.default)
        context.insert(settings)
        try context.save()
    }

    private static func seedDoseStore(name: String) throws -> Store {
        let container = try memoryContainer(name: "\(name)-\(UUID().uuidString)")
        let store = Store(container: container)
        try store.upsertMedication(
            Medication(
                id: "snap-med",
                name: "Estrogel",
                form: .CREAM,
                doseLabel: "1 pump",
                createdAt: "t"
            )
        )
        try store.upsertSchedule(
            Schedule(
                id: "snap-sched",
                medicationId: "snap-med",
                daysOfWeek: [],
                timeOfDay: "07:30",
                times: ["07:30"],
                active: true,
                cycleRule: .none
            )
        )
        return store
    }

    private static func memoryContainer(name: String) throws -> ModelContainer {
        try ModelContainer(
            for: PersistenceController.schema,
            configurations: [
                ModelConfiguration(
                    name,
                    schema: PersistenceController.schema,
                    isStoredInMemoryOnly: true,
                    cloudKitDatabase: .none
                ),
            ]
        )
    }

    private static func aligned(_ payload: ExportPayload, exportedAt: String) -> ExportPayload {
        var copy = payload
        copy.exportedAt = exportedAt
        copy.medications.sort { $0.id < $1.id }
        copy.schedules.sort { $0.id < $1.id }
        copy.doseLogs.sort { $0.id < $1.id }
        copy.remarks.sort { $0.id < $1.id }
        copy.periods.sort { $0.id < $1.id }
        copy.symptomScores.sort { $0.date < $1.date }
        copy.medicationChanges.sort { $0.id < $1.id }
        copy.customSymptoms.sort { $0.id.rawValue < $1.id.rawValue }
        return copy
    }
}
