import Foundation
import UIKit

/// Lines written when a Home Screen Take intent starts and finishes.
/// The widget face does not read this, and a failed write does not change the take.
@MainActor
enum WidgetTakeTrace {
    static let pasteboardName = "perimedi.widget-take-trace"
    static let maxLines = 16

    struct Line: Codable, Equatable {
        var at: Int
        var bundleId: String
        var doseWrite: Bool?
        var error: String?
        var event: String
        var hosted: Bool
        var medicationId: String
        var receipt: Bool?
        var result: String?
    }

    private static let defaultsKey = "widget-take-trace"
    private static let fileName = "widget-take-trace.log"
    private static let lock = NSLock()
    private static var memory = ""
    private static let encoder: JSONEncoder = {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        return encoder
    }()

    static func recordStart(medicationId: String, hosted: Bool) {
        append(
            event: "start",
            medicationId: medicationId,
            hosted: hosted,
            doseWrite: nil,
            result: nil,
            error: nil,
            receipt: nil
        )
    }

    static func recordFinish(
        medicationId: String,
        hosted: Bool,
        result: MarkMedicationTakenResult
    ) {
        append(
            event: "finish",
            medicationId: medicationId,
            hosted: hosted,
            doseWrite: result == .taken,
            result: resultName(result),
            error: nil,
            receipt: nil
        )
    }

    static func recordFailure(medicationId: String, hosted: Bool, error: Error) {
        append(
            event: "finish",
            medicationId: medicationId,
            hosted: hosted,
            doseWrite: false,
            result: nil,
            error: errorName(error),
            receipt: nil
        )
    }

    static func recordReceipt(medicationId: String, hosted: Bool) {
        append(
            event: "finish",
            medicationId: medicationId,
            hosted: hosted,
            doseWrite: false,
            result: nil,
            error: nil,
            receipt: true
        )
    }

    static func text() -> String {
        lock.lock()
        defer { lock.unlock() }
        return unlockedText()
    }

    static func lines() -> [Line] {
        text().split(separator: "\n", omittingEmptySubsequences: true).compactMap { line in
            try? JSONDecoder().decode(Line.self, from: Data(line.utf8))
        }
    }

    static func reset() {
        lock.lock()
        memory = ""
        if let suite = DoseWidgetSnapshotFile.suite() {
            suite.removeObject(forKey: defaultsKey)
        }
        if let url = fileURL() {
            try? FileManager.default.removeItem(at: url)
        }
        lock.unlock()
        UIPasteboard.remove(withName: UIPasteboard.Name(pasteboardName))
    }

    private static func append(
        event: String,
        medicationId: String,
        hosted: Bool,
        doseWrite: Bool?,
        result: String?,
        error: String?,
        receipt: Bool?
    ) {
        let line = Line(
            at: Int(Date().timeIntervalSince1970 * 1000),
            bundleId: Bundle.main.bundleIdentifier ?? "unknown",
            doseWrite: doseWrite,
            error: error,
            event: event,
            hosted: hosted,
            medicationId: medicationId,
            receipt: receipt,
            result: result
        )
        guard let data = try? encoder.encode(line), let encoded = String(data: data, encoding: .utf8) else {
            return
        }
        lock.lock()
        var lines = unlockedText().split(separator: "\n", omittingEmptySubsequences: true).map(String.init)
        lines.append(encoded)
        if lines.count > maxLines {
            lines = Array(lines.suffix(maxLines))
        }
        let body = lines.joined(separator: "\n")
        memory = body
        if let suite = DoseWidgetSnapshotFile.suite() {
            suite.set(body, forKey: defaultsKey)
        }
        if let url = fileURL() {
            do {
                try FileManager.default.createDirectory(
                    at: url.deletingLastPathComponent(),
                    withIntermediateDirectories: true
                )
                try Data(body.utf8).write(to: url, options: .atomic)
            } catch {
                // The take still proceeds. The in-memory copy and the pasteboard remain.
            }
        }
        lock.unlock()
        if let board = UIPasteboard(name: UIPasteboard.Name(pasteboardName), create: true) {
            board.string = body
        }
    }

    private static func unlockedText() -> String {
        if let url = fileURL(),
           let data = try? Data(contentsOf: url),
           let stored = String(data: data, encoding: .utf8),
           !stored.isEmpty
        {
            return stored
        }
        if let stored = DoseWidgetSnapshotFile.suite()?.string(forKey: defaultsKey), !stored.isEmpty {
            return stored
        }
        return memory
    }

    private static func fileURL() -> URL? {
        DoseWidgetSnapshotFile.containerURL()?.appendingPathComponent(fileName)
    }

    private static func resultName(_ result: MarkMedicationTakenResult) -> String {
        switch result {
        case .taken: return "taken"
        case .alreadyTaken: return "alreadyTaken"
        case .notPlanned: return "notPlanned"
        }
    }

    private static func errorName(_ error: Error) -> String {
        switch error as? MarkDoseTakenError {
        case .notHostedByApp: return "notHostedByApp"
        case .saveFailed: return "saveFailed"
        case nil: return String(describing: type(of: error))
        }
    }
}
