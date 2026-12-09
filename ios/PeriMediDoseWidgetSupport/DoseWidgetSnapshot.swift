import Foundation
import PeriMediDomain

enum DoseWidgetKind {
    static let id = "app.perimedi.ios.today"
}

#if PERIMEDI_APP
struct VisibleSnapshot: Equatable, Sendable {
    fileprivate init() {}
}

enum WidgetSnapshotCommit: Equatable, Sendable {
    case visible(VisibleSnapshot)
    case held
}
#endif

enum DoseWidgetSnapshotFile {
    static let appGroupId = "group.app.perimedi.ios"
    static let fileName = "next-dose.json"

    static func containerURL() -> URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroupId)
    }

    static func suite() -> UserDefaults? {
        UserDefaults(suiteName: appGroupId)
    }

    static func read() -> DoseWidgetSnapshot {
        let snapshot: DoseWidgetSnapshot
        if let data = suite()?.data(forKey: fileName),
           let decoded = try? JSONDecoder().decode(DoseWidgetSnapshot.self, from: data),
           decoded.version == DoseWidgetSnapshot.schemaVersion
        {
            snapshot = decoded
        } else if
            let url = containerURL()?.appendingPathComponent(fileName),
            let data = try? Data(contentsOf: url),
            let decoded = try? JSONDecoder().decode(DoseWidgetSnapshot.self, from: data),
            decoded.version == DoseWidgetSnapshot.schemaVersion
        {
            snapshot = decoded
        } else {
            snapshot = .missingFileFallback
        }
        return snapshot
    }

    static func storeSnapshot(_ snapshot: DoseWidgetSnapshot) -> Bool {
        guard let data = try? JSONEncoder().encode(snapshot), let suite = suite() else {
            return false
        }
        suite.set(data, forKey: fileName)
        suite.synchronize()
        guard let dir = containerURL() else { return true }
        do {
            try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
            let dest = dir.appendingPathComponent(fileName)
            let tmp = dir.appendingPathComponent("\(fileName).tmp")
            try data.write(to: tmp, options: .atomic)
            if FileManager.default.fileExists(atPath: dest.path) {
                _ = try FileManager.default.replaceItemAt(dest, withItemAt: tmp)
            } else {
                try FileManager.default.moveItem(at: tmp, to: dest)
            }
        } catch {
            return true
        }
        return true
    }

#if PERIMEDI_APP
    static var refuseNextWrite = false

    static func write(_ snapshot: DoseWidgetSnapshot) -> WidgetSnapshotCommit {
        if refuseNextWrite {
            refuseNextWrite = false
            return .held
        }
        return storeSnapshot(snapshot) ? .visible(VisibleSnapshot()) : .held
    }
#endif
}

enum TakeTrace {
    static func record(_ step: String) {
        #if DEBUG
        let stamp = ISO8601DateFormatter().string(from: Date())
        let proc = Bundle.main.bundleIdentifier ?? "unknown"
        let line = "\(stamp) \(proc) \(step)\n"
        guard let dir = DoseWidgetSnapshotFile.containerURL() else { return }
        let url = dir.appendingPathComponent("take-trace.log")
        let data = Data(line.utf8)
        if FileManager.default.fileExists(atPath: url.path),
           let handle = try? FileHandle(forWritingTo: url) {
            defer { try? handle.close() }
            handle.seekToEndOfFile()
            handle.write(data)
        } else {
            try? data.write(to: url)
        }
        #endif
    }
}

enum WidgetTakeInbox {
    private static let key = "widget-take-inbox"

    static func load() -> [WidgetTakeReceipt] {
        guard
            let data = DoseWidgetSnapshotFile.suite()?.data(forKey: key),
            let queued = try? JSONDecoder().decode([WidgetTakeReceipt].self, from: data)
        else {
            TakeTrace.record("inbox read empty")
            return []
        }
        TakeTrace.record("inbox read \(Self.describe(queued))")
        return queued
    }

    static func store(_ queued: [WidgetTakeReceipt]) {
        TakeTrace.record("inbox write \(Self.describe(queued))")
        guard let suite = DoseWidgetSnapshotFile.suite() else {
            TakeTrace.record("inbox write no-suite")
            return
        }
        if queued.isEmpty {
            suite.removeObject(forKey: key)
        } else if let data = try? JSONEncoder().encode(queued) {
            suite.set(data, forKey: key)
        }
        suite.synchronize()
    }

    static func drop(medicationId: String, day: String) {
        let left = load().filter { $0.medicationId != medicationId || $0.day != day }
        store(left)
        TakeTrace.record("inbox drop \(medicationId) \(day)")
    }

    private static func describe(_ queued: [WidgetTakeReceipt]) -> String {
        if queued.isEmpty { return "empty" }
        return queued.map { "\($0.medicationId)@\($0.day)" }.joined(separator: ",")
    }

    static func commit(medicationId: String, day: String, at now: Date) {
        let receipt = WidgetTakeReceipt(medicationId: medicationId, day: day)
        store(WidgetTakeHandoff.enqueue(receipt, into: load()))
        let snapshot = DoseWidgetSnapshotFile.read()
        if snapshot.date == day, let updated = snapshot.markingTaken(medicationId: medicationId, at: now) {
            _ = DoseWidgetSnapshotFile.storeSnapshot(updated)
        }
    }
}
