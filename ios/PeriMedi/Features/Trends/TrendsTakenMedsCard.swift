import SwiftUI
import PeriMediDomain
import PeriDesign

struct TrendsTakenMedsCard: View {
    @EnvironmentObject private var app: AppModel
    @EnvironmentObject private var store: Store
    var chart: SymptomTrendChart
    var selection: TrendsDaySelection
    @Binding var showAllCycles: Bool

    var body: some View {
        let shown = selection.shown(chartCount: chart.charts.count, maxDay: chart.maxCycleDay)
        if let day = shown {
            let summary = TakenMedsOnDayLogic.summarize(
                day: day,
                cycles: Array(chart.cycles.reversed()),
                doseLogs: store.doseLogs,
                medications: store.medications,
                medicationChanges: store.medicationChanges
            )
            card(summary)
        }
    }

    private func card(_ summary: TakenMedsOnDaySummary) -> some View {
        let lines = TrendsTakenMedsCopy.inlineLines(summary, app: app)
        return VStack(alignment: .leading, spacing: PeriSpace.row) {
            Button {
                if summary.showAllButton {
                    showAllCycles = true
                }
            } label: {
                VStack(alignment: .leading, spacing: PeriSpace.row) {
                    Text(app.t("trends.takenMeds.title", ["day": "\(summary.day)"]))
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(PeriColor.ink)
                    ForEach(Array(lines.enumerated()), id: \.offset) { _, line in
                        Text(line)
                            .font(.caption)
                            .foregroundStyle(PeriColor.inkSoft)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    if summary.hasChangeOnDay {
                        Text(app.t("trends.takenMeds.change", ["day": "\(summary.day)"]))
                            .font(.caption)
                            .foregroundStyle(PeriColor.inkMuted)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier(A11yID.trendsTakenMeds)
            .accessibilityValue(lines.joined(separator: "\n"))
            if summary.showAllButton {
                PillButton(
                    title: app.t("trends.takenMeds.all"),
                    kind: .secondary,
                    identifier: A11yID.trendsTakenMedsAll
                ) {
                    showAllCycles = true
                }
            }
        }
        .padding(.horizontal, PeriSpace.pad)
        .padding(.vertical, PeriSpace.pad)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: PeriRadius.card, style: .continuous)
                .fill(Color.white)
        )
        .overlay(
            RoundedRectangle(cornerRadius: PeriRadius.card, style: .continuous)
                .strokeBorder(PeriColor.blush200, lineWidth: PeriSpace.hairline)
        )
        .accessibilityElement(children: .contain)
    }
}

struct TrendsTakenMedsSheetLayer: View {
    @EnvironmentObject private var store: Store
    var chart: SymptomTrendChart?
    var selection: TrendsDaySelection
    @Binding var isPresented: Bool

    var body: some View {
        if isPresented,
           let chart,
           let day = selection.shown(chartCount: chart.charts.count, maxDay: chart.maxCycleDay)
        {
            let summary = TakenMedsOnDayLogic.summarize(
                day: day,
                cycles: Array(chart.cycles.reversed()),
                doseLogs: store.doseLogs,
                medications: store.medications,
                medicationChanges: store.medicationChanges
            )
            TrendsTakenMedsSheet(summary: summary)
                .periDialog(onClose: { isPresented = false })
        }
    }
}

struct TrendsTakenMedsSheet: View {
    @EnvironmentObject private var app: AppModel
    @Environment(\.dialogClose) private var dialogClose
    var summary: TakenMedsOnDaySummary

    var body: some View {
        DialogChrome(
            title: app.t("trends.takenMeds.title", ["day": "\(summary.day)"]),
            identifier: A11yID.sheetTrendsTakenMeds,
            onClose: { dialogClose() }
        ) {
            VStack(alignment: .leading, spacing: PeriSpace.row) {
                ForEach(summary.cycleLines, id: \.cycleStart) { line in
                    Text(TrendsTakenMedsCopy.cycleLine(line, app: app))
                        .font(.caption)
                        .foregroundStyle(PeriColor.inkSoft)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
    }
}

@MainActor
enum TrendsTakenMedsCopy {
    static func inlineLines(_ summary: TakenMedsOnDaySummary, app: AppModel) -> [String] {
        if summary.noneTaken {
            return [app.t("trends.takenMeds.empty", ["day": "\(summary.day)"])]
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
        return summary.inlineGroups.map { group in
            app.t("trends.takenMeds.group", [
                "dates": dates(group.cycleStarts, app: app),
                "list": itemList(group.items, app: app),
            ])
        }
    }

    static func cycleLine(_ line: TakenMedsCycleLine, app: AppModel) -> String {
        let date = DateCopy.shortDay(line.cycleStart, locale: app.locale.language.locale)
        if line.items.isEmpty {
            return app.t("trends.takenMeds.cycleEmpty", ["date": date])
        }
        return app.t("trends.takenMeds.group", [
            "dates": date,
            "list": itemList(line.items, app: app),
        ])
    }

    static func itemList(_ items: [TakenMedItem], app: AppModel) -> String {
        items.map { itemCopy($0, app: app) }.joined(separator: ", ")
    }

    static func itemCopy(_ item: TakenMedItem, app: AppModel) -> String {
        let dose = DoseUnitCopy.display(item.doseLabel, languageCode: app.locale.language.rawValue)
        let base = app.t("trends.takenMeds.item", ["name": item.name, "dose": dose])
        if item.count > 1 {
            return base + app.t("trends.takenMeds.count", ["count": "\(item.count)"])
        }
        return base
    }

    private static func dates(_ starts: [String], app: AppModel) -> String {
        starts.map { DateCopy.shortDay($0, locale: app.locale.language.locale) }.joined(separator: ", ")
    }
}
