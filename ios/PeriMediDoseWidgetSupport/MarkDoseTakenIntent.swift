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
        if let run = MarkTodayMedicationTakenRuntime.run {
            WidgetTakeTrace.recordStart(medicationId: medicationId, hosted: true)
            do {
                let result = try run(medicationId)
                WidgetTakeTrace.recordFinish(medicationId: medicationId, hosted: true, result: result)
                return .result()
            } catch {
                WidgetTakeTrace.recordFailure(medicationId: medicationId, hosted: true, error: error)
                throw error
            }
        }
        WidgetTakeTrace.recordStart(medicationId: medicationId, hosted: false)
        WidgetTakeInbox.commit(medicationId: medicationId, day: DateKeys.todayKey(), at: Date())
        WidgetTakeTrace.recordReceipt(medicationId: medicationId, hosted: false)
        return .result()
    }
}

#if PERIMEDI_APP
@available(iOSApplicationExtension, unavailable)
extension MarkTodayMedicationTakenIntent: ForegroundContinuableIntent {}
#endif
