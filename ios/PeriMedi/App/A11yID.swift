import Foundation
import SwiftUI

extension View {
    @ViewBuilder
    func a11y(_ id: String?) -> some View {
        if let id, !id.isEmpty {
            accessibilityIdentifier(id)
        } else {
            self
        }
    }
}

/// Language-independent accessibility identifiers. UI tests use the same string literals.
enum A11yID {
    static let tabCycle = "tab.cycle"
    static let tabTrends = "tab.trends"
    static let tabMonth = "tab.month"
    static let tabMore = "tab.more"

    static let pagerPrev = "cycle.pager.prev"
    static let pagerNext = "cycle.pager.next"
    static let pagerToday = "cycle.pager.today"
    static let pagerLabel = "cycle.pager.label"
    static let monthPagerPrev = "month.pager.prev"
    static let monthPagerNext = "month.pager.next"

    static let actionMed = "cycle.action.med"
    static let actionPeriod = "cycle.action.period"
    static let actionSymptom = "cycle.action.symptom"

    static let emptyMeds = "cycle.empty.meds"
    static let intro = "cycle.intro"
    static let chipPeriod = "cycle.chip.period"
    static let cycleEffect = "cycle.effect"
    static let trendsScreen = "trends.screen"
    static let trendsStatus = "trends.status"
    static let trendsEmpty = "trends.empty"
    static let trendsIntro = "trends.intro"
    static func trendsDetail(_ symptomId: String) -> String {
        "trends.detail.\(symptomId)"
    }
    static let trendsPlot = "trends.plot"
    static let trendsAxis = "trends.axis"
    static let trendsDoseAxis = "trends.doseAxis"
    static let trendsMarkKey = "trends.markKey"
    static let trendsCycles = "trends.cycles"
    static let trendsChange = "trends.change"
    static func trendsTickCopy(_ symptomId: String) -> String {
        "trends.tickCopy.\(symptomId)"
    }

    static let sheetMed = "sheet.med"
    static let sheetPeriod = "sheet.period"
    static let sheetSymptom = "sheet.symptom"
    static let sheetTrends = "sheet.trends"
    static let sheetTrendsDay = "sheet.trendsDay"
    static let sheetClose = "sheet.close"

    static let medName = "med.name"
    static let medForm = "med.form"
    static let medDose = "med.dose"
    static let medDoseRecognized = "med.doseRecognized"
    static let medMode = "med.mode"
    static let medModeEveryday = "med.mode.everyday"
    static let medModeCyclic = "med.mode.cyclic"
    static let medPreset = "med.preset"
    static let medStart = "med.start"
    static let medSince = "med.since"
    static let medSave = "med.save"
    static let medDelete = "med.delete"
    static let medRemind = "med.remind"
    static let medRemindAppOff = "med.remind.appOff"
    static let medRemindTurnOn = "med.remind.turnOn"
    static let medRemindIosDenied = "med.remind.iosDenied"
    static let medRemindIosSettings = "med.remind.iosSettings"
    static let moreReminders = "more.reminders"
    static let moreReminderSound = "more.reminderSound"
    static let moreReminderFollowUps = "more.reminderFollowUps"
    static let moreLangEn = "more.lang.en"
    static let moreLangDe = "more.lang.de"
    static let moreReminderSoundPreview = "more.reminderSoundPreview"
    static let moreRemindersSettings = "more.remindersSettings"
    static let morePrivacyPolicy = "more.privacyPolicy"
    static let moreSharePdf = "more.sharePdf"
    static let visitRange = "visit.range"
    static let visitRangeContinue = "visit.range.continue"
    static let visitRangePrevious = "visit.range.previous"
    static let visitPdfPreview = "visit.pdf.preview"
    static let visitPdfShare = "visit.pdf.share"
    static let visitPdfBack = "visit.pdf.back"
    static func visitRangeCycle(_ start: String) -> String {
        "visit.range.cycle.\(start)"
    }
    static let moreSample = "more.sample"
    static let moreExport = "more.export"
    static let moreImport = "more.import"
    static let moreClear = "more.clear"

    static let periodCycleDays = "period.cycleDays"
    static let periodPeriodDays = "period.periodDays"
    static let periodAdd = "period.add"
    static let periodStart = "period.start"
    static let periodEnd = "period.end"
    static let periodSave = "period.save"
    static let periodDelete = "period.delete"

    static func periodHistory(_ id: String) -> String {
        "period.history.\(id)"
    }

    static let dateDone = "date.done"
    static let timeDone = "time.done"

    static let symptomBody = "symptom.body"
    static let symptomSave = "symptom.save"
    static let symptomCustomAdd = "symptom.custom.add"
    static let symptomCustomCreate = "symptom.custom.create"
    static let symptomCustomCap = "symptom.custom.cap"

    static func symptomCustomName(_ id: String) -> String {
        "symptom.custom.name.\(id)"
    }

    static func symptomCustomSave(_ id: String) -> String {
        "symptom.custom.save.\(id)"
    }

    static func symptomCustomDelete(_ id: String) -> String {
        "symptom.custom.delete.\(id)"
    }

    static func symptomScore(_ id: String, _ value: Int) -> String {
        "symptom.score.\(id).\(value)"
    }
    static func chipScore(_ id: String) -> String {
        "cycle.chip.score.\(id)"
    }
    static func trendsSeries(_ id: String) -> String {
        "trends.series.\(id)"
    }
    static func trendsDot(_ id: String, _ cycleStart: String, _ day: Int) -> String {
        "trends.dot.\(id).\(cycleStart).\(day)"
    }
    static func trendsCycleLabel(_ start: String) -> String {
        "trends.cycle.\(start)"
    }
    static func trendsCycleOption(_ count: Int) -> String {
        "trends.cycles.\(count)"
    }
    static func trendsGroup(_ id: String) -> String {
        "trends.group.\(id)"
    }
    static func trendsTick(_ symptomId: String, _ changeId: String) -> String {
        "trends.tick.\(symptomId).\(changeId)"
    }
    static func trendsDose(_ medicationId: String) -> String {
        "trends.dose.\(medicationId)"
    }
    static func trendsDoseScale(_ medicationId: String) -> String {
        "trends.doseScale.\(medicationId)"
    }
    static func trendsDoseEmpty(_ medicationId: String) -> String {
        "trends.doseEmpty.\(medicationId)"
    }
    static func trendsDoseBar(_ medicationId: String, _ cycleStart: String, _ day: Int) -> String {
        "trends.doseBar.\(medicationId).\(cycleStart).\(day)"
    }
    static func trendsDoseMark(_ medicationId: String, _ cycleStart: String, _ day: Int) -> String {
        "trends.doseMark.\(medicationId).\(cycleStart).\(day)"
    }
    static func trendsDoseTick(_ medicationId: String, _ changeId: String) -> String {
        "trends.doseTick.\(medicationId).\(changeId)"
    }
    static func trendsMed(_ medicationId: String) -> String {
        "trends.med.\(medicationId)"
    }
    static let trendsRuler = "trends.ruler"
    static let trendsInspector = "trends.inspector"
    static let trendsInspectorSymptoms = "trends.inspector.symptoms"
    static let trendsInspectorMeds = "trends.inspector.meds"
    static let trendsInspectorAll = "trends.inspector.all"
    static let trendsInspectorClear = "trends.inspector.clear"
    static let widgetTakeTrace = "widget.take.trace"
    static let confirmDelete = "confirm.delete"
    static let confirmCancel = "confirm.cancel"
    static let confirmAction = "confirm.action"
    static let reminderBanner = "reminder.banner"
    static let reminderTaken = "reminder.taken"
    static let reminderSnooze = "reminder.snooze"

    static func slug(_ name: String) -> String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
            .split { $0.isWhitespace || $0 == "_" }
            .joined(separator: "-")
    }

    static func lane(_ name: String) -> String { "cycle.lane.\(slug(name))" }
    static func laneStatus(_ name: String) -> String { "cycle.lane.\(slug(name)).status" }
    static func laneEdit(_ name: String) -> String { "cycle.lane.\(slug(name)).edit" }
    static func stripDay(_ dateKey: String) -> String { "cycle.strip.day.\(dateKey)" }
    static func monthDay(_ dateKey: String) -> String { "month.day.\(dateKey)" }
}
