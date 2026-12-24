import CoreData
import Foundation
import SwiftData
import PeriMediDomain

struct StoreSnapshot: Equatable {
    var medications: [Medication] = []
    var schedules: [Schedule] = []
    var doseLogs: [DoseLog] = []
    var remarks: [Remark] = []
    var symptomScores: [SymptomScore] = []
    var customSymptoms: [CustomSymptom] = []
    var periods: [Period] = []
    var settings: CycleSettings = .default
    var medicationChanges: [MedicationChange] = []
}

enum PersistenceError: Error, Equatable {
    case saveFailed
    case fetchFailed
}

@MainActor
final class Store: ObservableObject {
    /// Single published bag so a refresh invalidates SwiftUI once, not six times.
    @Published private(set) var snapshot = StoreSnapshot()
    @Published private(set) var lastError: PersistenceError?

    var medications: [Medication] { snapshot.medications }
    var schedules: [Schedule] { snapshot.schedules }
    var doseLogs: [DoseLog] { snapshot.doseLogs }
    var remarks: [Remark] { snapshot.remarks }
    var symptomScores: [SymptomScore] { snapshot.symptomScores }
    var customSymptoms: [CustomSymptom] { snapshot.customSymptoms }
    var symptomDirectory: SymptomDirectory { SymptomDirectory.restored(customSymptoms) }
    var periods: [Period] { snapshot.periods }
    var settings: CycleSettings { snapshot.settings }
    var medicationChanges: [MedicationChange] { snapshot.medicationChanges }

    private let container: ModelContainer
    private let context: ModelContext
    private let foldDefaults: UserDefaults
    private var afterChangeHandlers: [() -> Void] = []
    private var observerTokens: [NSObjectProtocol] = []
    private var remoteRefreshTask: Task<Void, Never>?

    init(container: ModelContainer, foldDefaults: UserDefaults = .standard) {
        self.container = container
        self.context = self.container.mainContext
        self.foldDefaults = foldDefaults
        refresh()
        ensureSettings()
        startObservingRemoteChanges()
    }

    func dismissError() {
        lastError = nil
    }

    func addAfterChange(_ handler: @escaping () -> Void) {
        afterChangeHandlers.append(handler)
    }

    func refresh() {
        do {
            var next = try fetchFrame()
            let customModels = try fetchAll(SDCustomSymptom.self)
            let scoreModels = try fetchAll(SDSymptomScore.self)
            let rows = customModels.compactMap { $0.toDomain() }
            let preImageScores = scoreModels.map { $0.toDomain() }
            let records = zip(scoreModels, preImageScores).map { model, score in
                ScoredRecord(id: ScoreRecordId(rawValue: model.recordId), score: score)
            }
            let memory = SymptomFoldDefaults.load(foldDefaults)
            let plan = SymptomDirectory.synced(rows: rows, records: records, memory: memory)
            if plan.memory != memory {
                SymptomFoldDefaults.saveSnapshot(plan.memory, replacing: memory, in: foldDefaults)
            }
            let stored = zip(scoreModels, preImageScores).map { model, score in
                (
                    model: model,
                    stored: StoredScoreRow(
                        recordId: ScoreRecordId(rawValue: model.recordId),
                        score: score
                    )
                )
            }
            let changed = apply(plan.repair, customs: customModels, scores: stored)
            if changed {
                do {
                    try context.save()
                    next.symptomScores = plan.scores
                    next.customSymptoms = plan.directory.customs
                } catch {
                    context.rollback()
                    lastError = .saveFailed
                    let disk = SymptomDirectory.synced(rows: rows, scores: preImageScores)
                    next.symptomScores = disk.scores
                    next.customSymptoms = disk.directory.customs
                }
            } else {
                next.symptomScores = plan.scores
                next.customSymptoms = plan.directory.customs
            }
            if next != snapshot {
                snapshot = next
                afterChangeHandlers.forEach { $0() }
            }
        } catch {
            lastError = .fetchFailed
        }
    }

    private func fetchFrame() throws -> StoreSnapshot {
        var next = StoreSnapshot()
        next.medications = try fetchAll(SDMedication.self).map { $0.toDomain() }
            .sorted { $0.createdAt < $1.createdAt }
        next.schedules = try fetchAll(SDSchedule.self).map { $0.toDomain() }
        next.doseLogs = try fetchAll(SDDoseLog.self).map { $0.toDomain() }
        next.remarks = try fetchAll(SDRemark.self).map { $0.toDomain() }
        next.periods = try fetchAll(SDPeriod.self).map { $0.toDomain() }
            .sorted { $0.startDate > $1.startDate }
        var settingsDesc = FetchDescriptor<SDCycleSettings>()
        settingsDesc.fetchLimit = 1
        if let row = try context.fetch(settingsDesc).first {
            next.settings = row.toDomain()
        } else {
            next.settings = .default
        }
        next.medicationChanges = try fetchAll(SDMedicationChange.self).map { $0.toDomain() }
            .sorted { $0.loggedAt < $1.loggedAt }
        return next
    }

    private func apply(
        _ repair: DiskRepair,
        customs: [SDCustomSymptom],
        scores: [(model: SDSymptomScore, stored: StoredScoreRow)]
    ) -> Bool {
        let deleteCustom = Set(repair.deleteCustoms.map(\.rawValue))
        var changed = false
        for model in customs where deleteCustom.contains(model.id) {
            context.delete(model)
            changed = true
        }
        let mutations = repair.mutations(for: scores.map(\.stored))
        for (pair, mutation) in zip(scores, mutations) {
            switch mutation {
            case nil:
                break
            case .delete?:
                context.delete(pair.model)
                changed = true
            case .write(let row)?:
                if pair.model.recordId != row.recordId.rawValue {
                    pair.model.recordId = row.recordId.rawValue
                    changed = true
                }
                if pair.model.toDomain() != row.score {
                    pair.model.apply(row.score)
                    changed = true
                }
            }
        }
        return changed
    }

    private func save() throws {
        do {
            try context.save()
        } catch {
            context.rollback()
            lastError = .saveFailed
            throw PersistenceError.saveFailed
        }
        lastError = nil
        refresh()
    }

    private func ensureSettings() {
        do {
            var descriptor = FetchDescriptor<SDCycleSettings>()
            descriptor.fetchLimit = 1
            if try context.fetch(descriptor).isEmpty {
                let row = SDCycleSettings()
                row.apply(.default)
                context.insert(row)
                try save()
            }
        } catch {
            if lastError == nil {
                lastError = (error as? PersistenceError) ?? .saveFailed
            }
        }
    }

    private func startObservingRemoteChanges() {
        let center = NotificationCenter.default
        let names: [Notification.Name] = [
            .NSPersistentStoreRemoteChange,
            NSPersistentCloudKitContainer.eventChangedNotification,
        ]
        for name in names {
            let token = center.addObserver(forName: name, object: nil, queue: nil) { [weak self] note in
                Task { @MainActor in
                    self?.handleRemoteStoreEvent(name: name, note: note)
                }
            }
            observerTokens.append(token)
        }
    }

    private func handleRemoteStoreEvent(name: Notification.Name, note: Notification) {
        if name == NSPersistentCloudKitContainer.eventChangedNotification {
            guard
                let event = note.userInfo?[NSPersistentCloudKitContainer.eventNotificationUserInfoKey]
                    as? NSPersistentCloudKitContainer.Event,
                event.succeeded,
                event.type == .import || event.type == .setup
            else { return }
        }
        scheduleRemoteRefresh()
    }

    private func scheduleRemoteRefresh() {
        remoteRefreshTask?.cancel()
        remoteRefreshTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 250_000_000)
            guard !Task.isCancelled else { return }
            refresh()
        }
    }

    private func fetchAll<T: PersistentModel>(_: T.Type) throws -> [T] {
        try context.fetch(FetchDescriptor<T>())
    }

    private func fetchWhere<T: PersistentModel>(_: T.Type, _ predicate: Predicate<T>) throws -> [T] {
        try context.fetch(FetchDescriptor<T>(predicate: predicate))
    }

    private func fetchOne<T: PersistentModel>(_: T.Type, _ predicate: Predicate<T>) throws -> T? {
        var descriptor = FetchDescriptor<T>(predicate: predicate)
        descriptor.fetchLimit = 1
        return try context.fetch(descriptor).first
    }

    private func commitWrite(_ work: () throws -> Void) throws {
        do {
            try work()
            try save()
        } catch let error as PersistenceError {
            throw error
        } catch {
            context.rollback()
            lastError = .fetchFailed
            throw PersistenceError.fetchFailed
        }
    }

    func upsertMedication(_ med: Medication) throws {
        try commitWrite {
            let id = med.id
            let row = try fetchOne(SDMedication.self, #Predicate { $0.id == id }) ?? {
                let created = SDMedication()
                context.insert(created)
                return created
            }()
            row.apply(med)
        }
    }

    func deleteMedication(id: String) throws {
        try commitWrite {
            let medId = id
            let optionalMedId: String? = medId
            for row in try fetchWhere(SDMedication.self, #Predicate { $0.id == medId }) {
                context.delete(row)
            }
            for row in try fetchWhere(SDSchedule.self, #Predicate { $0.medicationId == medId }) {
                context.delete(row)
            }
            for row in try fetchWhere(SDDoseLog.self, #Predicate { $0.medicationId == medId }) {
                context.delete(row)
            }
            for row in try fetchWhere(SDRemark.self, #Predicate { $0.medicationId == optionalMedId }) {
                row.medicationId = nil
            }
            // Keep SDMedicationChange rows: name snapshot is Effect context after the med is gone.
        }
        dropTrendMedication(id)
    }

    private func dropTrendMedication(_ id: String) {
        let raw = UserDefaults.standard.string(forKey: TrendsSelectionStorage.medicationKey) ?? ""
        guard var ids = TrendsSelectionStorage.parse(raw), ids.contains(id) else { return }
        ids.removeAll { $0 == id }
        let next = ids.isEmpty ? "-" : ids.joined(separator: ",")
        UserDefaults.standard.set(next, forKey: TrendsSelectionStorage.medicationKey)
    }

    func upsertSchedule(_ schedule: Schedule) throws {
        try commitWrite {
            let id = schedule.id
            let row = try fetchOne(SDSchedule.self, #Predicate { $0.id == id }) ?? {
                let created = SDSchedule()
                context.insert(created)
                return created
            }()
            row.apply(schedule)
        }
    }

    func setDoseStatus(
        medicationId: String,
        scheduleId: String,
        date: String,
        timeOfDay: String,
        status: DoseStatus,
        existingLogId: String?
    ) throws {
        try commitWrite {
            let plannedFor = ScheduleLogic.plannedForIso(dateKey: date, timeOfDay: timeOfDay)
            let id: String
            let row: SDDoseLog
            if let existingLogId {
                let logId = existingLogId
                id = logId
                row = try fetchOne(SDDoseLog.self, #Predicate { $0.id == logId }) ?? {
                    let created = SDDoseLog()
                    context.insert(created)
                    return created
                }()
            } else {
                let slotScheduleId: String? = scheduleId
                if let found = try fetchOne(SDDoseLog.self, #Predicate {
                    $0.scheduleId == slotScheduleId && $0.plannedFor == plannedFor
                }) {
                    id = found.id
                    row = found
                } else {
                    id = createId()
                    let created = SDDoseLog()
                    context.insert(created)
                    row = created
                }
            }
            let previous = row.toDomain()
            let doseLabel: String?
            if status == .taken {
                if previous.status == .taken, let kept = previous.doseLabel, !kept.isEmpty {
                    doseLabel = kept
                } else {
                    doseLabel = try snapshotDoseLabel(
                        medicationId: medicationId,
                        scheduleId: scheduleId,
                        date: date
                    )
                }
            } else {
                doseLabel = nil
            }
            let log = DoseLog(
                id: id,
                medicationId: medicationId,
                scheduleId: scheduleId,
                plannedFor: plannedFor,
                status: status,
                confirmedAt: status == .pending ? nil : ISO8601DateFormatter().string(from: Date()),
                doseLabel: doseLabel
            )
            row.apply(log)
        }
    }

    private func snapshotDoseLabel(
        medicationId: String,
        scheduleId: String,
        date: String
    ) throws -> String? {
        let medId = medicationId
        let schedId = scheduleId
        guard let medication = try fetchOne(SDMedication.self, #Predicate { $0.id == medId })?.toDomain()
        else { return nil }
        guard let schedule = try fetchOne(SDSchedule.self, #Predicate { $0.id == schedId })?.toDomain()
        else { return medication.doseLabel }
        return ScheduleLogic.effectiveDoseLabel(
            medication: medication,
            schedule: schedule,
            dateKey: date
        )
    }

    func addRemark(_ remark: Remark) throws {
        try commitWrite {
            let row = SDRemark()
            row.apply(remark)
            context.insert(row)
        }
    }

    func updateRemark(id: String, kind: RemarkKind?, body: String?) throws {
        try commitWrite {
            let rowId = id
            guard let row = try fetchOne(SDRemark.self, #Predicate { $0.id == rowId }) else { return }
            if let kind { row.kindRaw = kind.rawValue }
            if let body { row.body = body.trimmingCharacters(in: .whitespacesAndNewlines) }
        }
    }

    func deleteRemark(id: String) throws {
        try commitWrite {
            let rowId = id
            for row in try fetchWhere(SDRemark.self, #Predicate { $0.id == rowId }) {
                context.delete(row)
            }
        }
    }

    func addCustomSymptom(name: String) throws -> CustomSymptom {
        let created = try symptomDirectory.adding(name).get().1
        try commitWrite {
            let raw = created.id.rawValue
            let row = try fetchOne(SDCustomSymptom.self, #Predicate { $0.id == raw }) ?? {
                let made = SDCustomSymptom()
                context.insert(made)
                return made
            }()
            row.apply(created)
        }
        return created
    }

    func renameCustomSymptom(id: CustomSymptomId, name: String) throws {
        let next = try symptomDirectory.renaming(id, to: name).get()
        guard let updated = next.customs.first(where: { $0.id == id }) else { return }
        try commitWrite {
            let raw = id.rawValue
            guard let row = try fetchOne(SDCustomSymptom.self, #Predicate { $0.id == raw }) else { return }
            row.apply(updated)
        }
    }

    func deleteCustomSymptom(id: CustomSymptomId) throws {
        let raw = id.rawValue
        try commitWrite {
            for row in try fetchWhere(SDCustomSymptom.self, #Predicate { $0.id == raw }) {
                context.delete(row)
            }
            for row in try fetchWhere(SDSymptomScore.self, #Predicate { $0.symptomId == raw }) {
                context.delete(row)
            }
        }
        dropTrendSelection(raw)
    }

    /// The Trends choice lives in UserDefaults, not the backup. A deleted custom symptom leaves that list quietly.
    private func dropTrendSelection(_ id: String) {
        let raw = UserDefaults.standard.string(forKey: TrendsSelectionStorage.selectedKey) ?? ""
        guard var ids = TrendsSelectionStorage.parse(raw), ids.contains(id) else { return }
        ids.removeAll { $0 == id }
        let next = ids.isEmpty ? "-" : ids.joined(separator: ",")
        UserDefaults.standard.set(next, forKey: TrendsSelectionStorage.selectedKey)
    }

    func setDaySeverity(date: String, ref: SymptomRef, severity: Int?) throws {
        let decision = SymptomDay.write(
            date: date,
            ref: ref,
            severity: severity,
            scores: symptomScores,
            directory: symptomDirectory,
            loggedAt: ISO8601DateFormatter().string(from: Date())
        )
        guard case .rewrite(let mark) = decision else { return }
        let storageId = ref.storageId
        try commitWrite {
            let day = date
            let symptom = storageId
            for stored in try fetchWhere(SDSymptomScore.self, #Predicate { $0.date == day && $0.symptomId == symptom }) {
                context.delete(stored)
            }
            if let mark {
                let row = SymptomLog.normalized(mark.score)
                let stored = SDSymptomScore()
                stored.recordId = row.rowId
                stored.apply(row)
                context.insert(stored)
            }
        }
    }

    func saveSettings(_ next: CycleSettings) throws {
        try commitWrite {
            var descriptor = FetchDescriptor<SDCycleSettings>()
            descriptor.fetchLimit = 1
            let row = try context.fetch(descriptor).first ?? {
                let created = SDCycleSettings()
                context.insert(created)
                return created
            }()
            row.apply(next)
        }
    }

    func upsertPeriod(_ period: Period) throws {
        try commitWrite {
            let id = period.id
            let row = try fetchOne(SDPeriod.self, #Predicate { $0.id == id }) ?? {
                let created = SDPeriod()
                context.insert(created)
                return created
            }()
            row.apply(period)
        }
    }

    func appendMedicationChanges(_ changes: [MedicationChange]) throws {
        guard !changes.isEmpty else { return }
        try commitWrite {
            for item in changes {
                let row = SDMedicationChange()
                row.apply(item)
                context.insert(row)
            }
        }
    }

    func deletePeriod(id: String) throws {
        try commitWrite {
            let rowId = id
            for row in try fetchWhere(SDPeriod.self, #Predicate { $0.id == rowId }) {
                context.delete(row)
            }
        }
    }

    func replaceAll(with payload: ExportPayload) throws {
        guard payload.version == 1 else { throw BackupError.unsupportedVersion(payload.version) }
        do {
            try wipeDomain(restoreDefaultSettings: false)
            for item in payload.medications {
                let row = SDMedication(); row.apply(item); context.insert(row)
            }
            for item in payload.schedules {
                let row = SDSchedule(); row.apply(item); context.insert(row)
            }
            for item in payload.doseLogs {
                let row = SDDoseLog(); row.apply(item); context.insert(row)
            }
            for item in payload.remarks {
                let row = SDRemark(); row.apply(item); context.insert(row)
            }
            let plan = SymptomDirectory.synced(rows: payload.customSymptoms, scores: payload.symptomScores)
            for item in plan.scores {
                let row = SDSymptomScore()
                row.recordId = item.rowId
                row.apply(SymptomLog.normalized(item))
                context.insert(row)
            }
            for item in payload.periods {
                let row = SDPeriod(); row.apply(item); context.insert(row)
            }
            for item in payload.medicationChanges {
                let row = SDMedicationChange(); row.apply(item); context.insert(row)
            }
            for item in plan.directory.customs {
                let row = SDCustomSymptom()
                row.apply(item)
                context.insert(row)
            }
            let settingsRow = SDCycleSettings()
            settingsRow.apply(payload.cycleSettings)
            context.insert(settingsRow)
            try context.save()
            SymptomFoldDefaults.mergeFresh(
                plan.memory,
                kept: Set(plan.directory.customs.map(\.id)),
                into: foldDefaults
            )
        } catch let error as BackupError {
            throw error
        } catch {
            context.rollback()
            lastError = .saveFailed
            throw PersistenceError.saveFailed
        }
        lastError = nil
        refresh()
    }

    func exportPayload() -> ExportPayload {
        BackupCodec.makeExport(
            medications: medications,
            schedules: schedules,
            doseLogs: doseLogs,
            remarks: remarks,
            cycleSettings: settings,
            periods: periods,
            symptomScores: symptomScores,
            medicationChanges: medicationChanges,
            customSymptoms: customSymptoms
        )
    }

    func loadSample() throws {
        let now = DateKeys.parseDateKey(DateKeys.todayKey()) ?? Date()
        try replaceAll(with: SampleData.payload(now: now))
    }

    func loadTrendsFixture() throws {
        try replaceAll(with: TrendsFixture.payload())
    }

    func loadTrendsNoScoresFixture() throws {
        try replaceAll(with: TrendsFixture.noScoresPayload())
    }

    func clearAll() throws {
        try commitWrite {
            try wipeDomain(restoreDefaultSettings: true)
        }
    }

    private func wipeDomain(restoreDefaultSettings: Bool) throws {
        let medications = try fetchAll(SDMedication.self)
        let schedules = try fetchAll(SDSchedule.self)
        let doseLogs = try fetchAll(SDDoseLog.self)
        let remarks = try fetchAll(SDRemark.self)
        let scores = try fetchAll(SDSymptomScore.self)
        let customs = try fetchAll(SDCustomSymptom.self)
        let periods = try fetchAll(SDPeriod.self)
        let changes = try fetchAll(SDMedicationChange.self)
        let settingsRows = try fetchAll(SDCycleSettings.self)
        medications.forEach { context.delete($0) }
        schedules.forEach { context.delete($0) }
        doseLogs.forEach { context.delete($0) }
        remarks.forEach { context.delete($0) }
        scores.forEach { context.delete($0) }
        customs.forEach { context.delete($0) }
        periods.forEach { context.delete($0) }
        changes.forEach { context.delete($0) }
        settingsRows.forEach { context.delete($0) }
        if restoreDefaultSettings {
            let row = SDCycleSettings()
            row.apply(.default)
            context.insert(row)
        }
    }
}

private enum SymptomFoldDefaults {
    static let key = "perimedi.rememberedScoreRewrites"

    static func load(_ defaults: UserDefaults = .standard) -> RememberedScoreRewrites {
        guard let raw = defaults.object(forKey: key) else { return .none }
        guard let dictionary = raw as? [String: Any] else { return .none }
        var wire: [String: String] = [:]
        wire.reserveCapacity(dictionary.count)
        for (key, value) in dictionary {
            guard let value = value as? String else { return .none }
            wire[key] = value
        }
        return RememberedScoreRewrites(wire: wire)
    }

    static func saveSnapshot(
        _ snapshot: RememberedScoreRewrites,
        replacing loaded: RememberedScoreRewrites,
        in defaults: UserDefaults
    ) {
        guard snapshot != loaded else { return }
        defaults.set(snapshot.wire, forKey: key)
    }

    static func mergeFresh(
        _ fresh: RememberedScoreRewrites,
        kept: Set<CustomSymptomId>,
        into defaults: UserDefaults
    ) {
        let existing = load(defaults)
        let merged = existing.remembering(fresh.pairs, stoppingAt: kept)
        guard merged != existing else { return }
        defaults.set(merged.wire, forKey: key)
    }
}
