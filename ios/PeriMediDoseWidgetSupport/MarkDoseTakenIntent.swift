import AppIntents
import PeriMediDomain

enum MarkSlotTakenResult: Equatable, Sendable {
    case taken
    case alreadyTaken
    case notPlanned
}

enum MarkMedicationTakenResult: Equatable, Sendable {
    case taken
    case alreadyTaken
    case notPlanned
}

enum MarkDoseTakenError: Error, Equatable {
    case notHostedByApp
    case saveFailed
}

enum MarkTodayMedicationTakenRuntime {
    static var run: ((String) throws -> MarkMedicationTakenResult)?
}

struct MarkTodayMedicationTakenIntent: AppIntent {
    static var title: LocalizedStringResource = "Mark medication taken"
    static var openAppWhenRun = false
    static var isDiscoverable = false

    #if compiler(>=6.4)
    @available(iOS 27.0, *)
    static var allowedExecutionTargets: IntentExecutionTargets { .main }
    #endif

    @Parameter(title: "Medication")
    var medicationId: String

    init() {
        medicationId = ""
    }

    init(medicationId: String) {
        self.medicationId = medicationId
    }

    @MainActor
    func perform() async throws -> some IntentResult {
        let hosted = MarkTodayMedicationTakenRuntime.run != nil
        TakeTrace.record("perform enter hosted=\(hosted) medication=\(medicationId)")
        if let run = MarkTodayMedicationTakenRuntime.run {
            do {
                let result = try run(medicationId)
                TakeTrace.record("perform app \(Self.trace(result)) medication=\(medicationId)")
                return .result()
            } catch {
                TakeTrace.record("perform app error \(error) medication=\(medicationId)")
                throw error
            }
        }
        TakeTrace.record("perform extension no-store medication=\(medicationId)")
        WidgetTakeInbox.commit(medicationId: medicationId, day: DateKeys.todayKey(), at: Date())
        return .result()
    }

    private static func trace(_ result: MarkMedicationTakenResult) -> String {
        switch result {
        case .taken: return "taken"
        case .alreadyTaken: return "alreadyTaken"
        case .notPlanned: return "notPlanned"
        }
    }
}

#if PERIMEDI_APP
@available(iOSApplicationExtension, unavailable)
extension MarkTodayMedicationTakenIntent: ForegroundContinuableIntent {}
#endif
