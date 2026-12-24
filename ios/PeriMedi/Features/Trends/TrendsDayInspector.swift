import SwiftUI
import PeriMediDomain
import PeriDesign

struct TrendsDayInspectorBar: View {
    @EnvironmentObject private var app: AppModel
    @EnvironmentObject private var store: Store
    var chart: SymptomTrendChart
    var cardCount: Int
    var selection: TrendsDaySelection
    var onOpen: () -> Void
    var onClear: () -> Void

    var body: some View {
        let shown = selection.shown(chartCount: cardCount, maxDay: chart.maxCycleDay)
        if let day = shown {
            bar(day: day)
        }
    }

    private func bar(day: Int) -> some View {
        let summary = medsSummary(day: day)
        let tallies = symptomTallies(day: day)
        let symptoms = TrendsDayInspectorLogic.symptomsLine(tallies)
        let medications = TrendsTakenMedsCopy.barLine(summary, app: app)
        let header = headerCopy(day: day, hasChange: summary.hasChangeOnDay)
        let symptomLines = TrendsDayInspectorLogic.symptomLineLimit(selectedCount: chart.charts.count)
        return VStack(alignment: .leading, spacing: PeriSpace.row / 2) {
            HStack(alignment: .center, spacing: PeriSpace.row) {
                Text(header)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(PeriColor.ink)
                    .lineLimit(1)
                Spacer(minLength: PeriSpace.row)
                Button(action: onOpen) {
                    Text(app.t("trends.inspector.all"))
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(PeriColor.ink)
                        .lineLimit(1)
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier(A11yID.trendsInspectorAll)
                Button(action: onClear) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.caption)
                        .foregroundStyle(PeriColor.inkMuted)
                        .frame(minWidth: PeriSpace.minControl, minHeight: PeriSpace.row)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(app.t("trends.inspector.clear"))
                .accessibilityIdentifier(A11yID.trendsInspectorClear)
            }
            Text(symptoms)
                .font(.caption)
                .foregroundStyle(PeriColor.inkSoft)
                .lineLimit(symptomLines, reservesSpace: true)
                .truncationMode(.tail)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityIdentifier(A11yID.trendsInspectorSymptoms)
                .accessibilityValue(symptoms)
            Text(medications)
                .font(.caption)
                .foregroundStyle(PeriColor.inkSoft)
                .lineLimit(1, reservesSpace: true)
                .truncationMode(.tail)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityIdentifier(A11yID.trendsInspectorMeds)
                .accessibilityValue(medications)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
        .onTapGesture(perform: onOpen)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(A11yID.trendsInspector)
        .accessibilityValue([header, symptoms, medications].joined(separator: "\n"))
        .accessibilityAddTraits(.isButton)
        .accessibilityAction(.default, onOpen)
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(
            RoundedRectangle(cornerRadius: PeriRadius.card, style: .continuous)
                .fill(Color.white)
                .shadow(color: PeriColor.ink.opacity(0.12), radius: PeriSpace.row, y: PeriSpace.hairline * 2)
        )
        .overlay(
            RoundedRectangle(cornerRadius: PeriRadius.card, style: .continuous)
                .strokeBorder(PeriColor.blush200, lineWidth: PeriSpace.hairline)
        )
        .padding(.horizontal, PeriSpace.pad)
        .padding(.top, PeriSpace.row)
        .padding(.bottom, PeriSpace.row)
        .background(PeriColor.cream)
    }

    private func headerCopy(day: Int, hasChange: Bool) -> String {
        let dayCopy = app.t("trends.dayBadge", ["day": "\(day)"])
        guard hasChange else { return dayCopy }
        return dayCopy + " · " + app.t("trends.inspector.change")
    }

    private func symptomTallies(day: Int) -> [TrendsDaySymptomTally] {
        chart.charts.map { symptom in
            TrendsDayInspectorLogic.tally(
                day: day,
                symptom: symptom,
                cycles: chart.cycles,
                name: app.symptomTitle(symptom.id)
            )
        }
    }

    private func medsSummary(day: Int) -> TakenMedsOnDaySummary {
        TakenMedsOnDayLogic.summarize(
            day: day,
            cycles: Array(chart.cycles.reversed()),
            doseLogs: store.doseLogs,
            medications: store.medications,
            medicationChanges: store.medicationChanges
        )
    }
}

struct TrendsDayDetailSheetLayer: View {
    @EnvironmentObject private var store: Store
    var chart: SymptomTrendChart?
    var cardCount: Int
    var selection: TrendsDaySelection
    @Binding var isPresented: Bool

    var body: some View {
        if isPresented,
           let chart,
           let day = selection.shown(chartCount: cardCount, maxDay: chart.maxCycleDay)
        {
            let summary = TakenMedsOnDayLogic.summarize(
                day: day,
                cycles: Array(chart.cycles.reversed()),
                doseLogs: store.doseLogs,
                medications: store.medications,
                medicationChanges: store.medicationChanges
            )
            TrendsDayDetailSheet(chart: chart, day: day, summary: summary)
                .periDialog(onClose: { isPresented = false })
        }
    }
}

struct TrendsDayDetailSheet: View {
    @EnvironmentObject private var app: AppModel
    @EnvironmentObject private var store: Store
    @Environment(\.dialogClose) private var dialogClose
    var chart: SymptomTrendChart
    var day: Int
    var summary: TakenMedsOnDaySummary

    var body: some View {
        DialogChrome(
            title: app.t("trends.dayBadge", ["day": "\(day)"]),
            identifier: A11yID.sheetTrendsDay,
            onClose: { dialogClose() }
        ) {
            VStack(alignment: .leading, spacing: PeriSpace.pad) {
                medicationsSection()
                symptomsSection()
            }
        }
    }

    private func medicationsSection() -> some View {
        let marks = TrendsDayInspectorLogic.changeMarks(day: day, charts: chart.charts)
        return VStack(alignment: .leading, spacing: PeriSpace.row) {
            Text(app.t("trends.inspector.meds"))
                .font(.caption.weight(.semibold))
                .foregroundStyle(PeriColor.ink)
            ForEach(summary.cycleLines, id: \.cycleStart) { line in
                Text(TrendsTakenMedsCopy.cycleLine(line, app: app, doseLogs: store.doseLogs))
                    .font(.caption)
                    .foregroundStyle(PeriColor.inkSoft)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            if !marks.isEmpty {
                tickCopy(marks)
            }
        }
    }

    private func symptomsSection() -> some View {
        VStack(alignment: .leading, spacing: PeriSpace.pad) {
            Text(app.t("trends.inspector.symptoms"))
                .font(.caption.weight(.semibold))
                .foregroundStyle(PeriColor.ink)
            ForEach(chart.charts, id: \.id) { symptom in
                symptomBlock(symptom)
            }
        }
    }

    private func symptomBlock(_ symptom: SymptomDayChart) -> some View {
        let rows = TrendsDayInspectorLogic.symptomCycleRows(
            day: day,
            symptom: symptom,
            cycles: chart.cycles
        )
        return VStack(alignment: .leading, spacing: PeriSpace.row) {
            Text(app.symptomTitle(symptom.id))
                .font(.caption.weight(.semibold))
                .foregroundStyle(PeriColor.ink)
            Text(rows.map { rowCopy($0) }.joined(separator: "\n"))
                .font(.caption)
                .foregroundStyle(PeriColor.inkSoft)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityIdentifier(A11yID.trendsDetail(symptom.id))
                .accessibilityValue(rows.map { rowValue($0, symptomId: symptom.id) }.joined(separator: "\n"))
        }
    }

    private func tickCopy(_ marks: [SymptomChangeMark]) -> some View {
        let lines = marks.map { mark -> String in
            let key = mark.field == .dose ? "trends.tick.dose" : "trends.tick.schedule"
            return app.t(key, [
                "name": mark.nameSnapshot,
                "value": DoseUnitCopy.display(mark.newValue, languageCode: app.locale.language.rawValue),
                "date": DateCopy.shortDay(mark.effectiveDate, locale: app.locale.language.locale),
            ])
        }
        let value = marks.map { "\($0.nameSnapshot):\($0.newValue)" }.joined(separator: "\n")
        return Text(lines.joined(separator: "\n"))
            .font(.caption)
            .foregroundStyle(PeriColor.inkMuted)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityIdentifier(A11yID.trendsTickCopy(chart.charts.first?.id ?? "change"))
            .accessibilityValue(value)
    }

    private func rowCopy(_ row: TrendsDaySymptomCycleRow) -> String {
        let date = DateCopy.shortDay(row.cycleStart, locale: app.locale.language.locale)
        let value: String
        if let strength = row.strength {
            value = app.t("trends.detail.strength", ["strength": "\(strength)"])
        } else {
            value = app.t("trends.detail.none")
        }
        return app.t("trends.detail.row", ["date": date, "value": value])
    }

    private func rowValue(_ row: TrendsDaySymptomCycleRow, symptomId: String) -> String {
        if let strength = row.strength {
            return "id:\(symptomId),start:\(row.cycleStart),day:\(day),strength:\(strength)"
        }
        return "id:\(symptomId),start:\(row.cycleStart),day:\(day)"
    }
}

@MainActor
enum TrendsTakenMedsCopy {
    static func inlineLines(_ summary: TakenMedsOnDaySummary, app: AppModel) -> [String] {
        if summary.noneTaken {
            return [app.t("trends.takenMeds.none")]
        }
        if summary.remainingCycleStarts.count == 1, let line = summary.cycleLines.first {
            return [cycleLine(line, app: app)]
        }
        if summary.allMatch {
            let list = itemList(summary.groups.first?.items ?? [], app: app)
            return [
                app.t("trends.takenMeds.allMatch", [
                    "count": "\(summary.remainingCycleStarts.count)",
                    "list": list,
                ]),
            ]
        }
        return summary.groups.map { group in
            groupLine(group, app: app)
        }
    }

    static func barLine(_ summary: TakenMedsOnDaySummary, app: AppModel) -> String {
        inlineLines(summary, app: app).joined(separator: " · ")
    }

    static func cycleLine(_ line: TakenMedsCycleLine, app: AppModel, doseLogs: [DoseLog]? = nil) -> String {
        let date = DateCopy.shortDay(line.cycleStart, locale: app.locale.language.locale)
        if line.items.isEmpty {
            return app.t("trends.takenMeds.cycleEmpty", ["date": date])
        }
        return app.t("trends.takenMeds.group", [
            "dates": date,
            "list": itemList(line.items, app: app, doseLogs: doseLogs),
        ])
    }

    static func itemList(_ items: [TakenMedItem], app: AppModel, doseLogs: [DoseLog]? = nil) -> String {
        items.map { itemCopy($0, app: app, doseLogs: doseLogs) }.joined(separator: ", ")
    }

    static func itemCopy(_ item: TakenMedItem, app: AppModel, doseLogs: [DoseLog]? = nil) -> String {
        let language = app.locale.language.rawValue
        let dose: String
        if let doseLogs {
            dose = DoseTrendLogic.displayDose(
                stored: item.doseLabel,
                medicationId: item.medicationId,
                doseLogs: doseLogs,
                languageCode: language
            )
        } else {
            dose = DoseUnitCopy.display(item.doseLabel, languageCode: language)
        }
        let base = app.t("trends.takenMeds.item", ["name": item.name, "dose": dose])
        if item.count > 1 {
            return base + app.t("trends.takenMeds.count", ["count": "\(item.count)"])
        }
        return base
    }

    private static func groupLine(_ group: TakenMedsGroup, app: AppModel) -> String {
        let dates = dates(group.cycleStarts, app: app)
        if group.items.isEmpty {
            return app.t("trends.takenMeds.groupEmpty", ["dates": dates])
        }
        return app.t("trends.takenMeds.group", [
            "dates": dates,
            "list": itemList(group.items, app: app),
        ])
    }

    private static func dates(_ starts: [String], app: AppModel) -> String {
        starts.map { DateCopy.shortDay($0, locale: app.locale.language.locale) }.joined(separator: ", ")
    }
}
