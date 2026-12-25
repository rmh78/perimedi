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
                        .foregroundStyle(PeriColor.blush800)
                        .lineLimit(1)
                        .padding(.horizontal, PeriSpace.row)
                        .padding(.vertical, PeriSpace.hairline * 3)
                        .background(Capsule().fill(PeriColor.blush50))
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier(A11yID.trendsInspectorAll)
                Button(action: onClear) {
                    Image(systemName: "xmark")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(PeriColor.blush800)
                        .frame(width: PeriSpace.minControl, height: PeriSpace.minControl)
                        .background(Circle().fill(PeriColor.blush50))
                        .contentShape(Rectangle().inset(by: -4))
                }
                .buttonStyle(.plain)
                .accessibilityLabel(app.t("trends.inspector.clear"))
                .accessibilityIdentifier(A11yID.trendsInspectorClear)
            }
            Text(medications)
                .font(.caption)
                .foregroundStyle(PeriColor.ink)
                .lineLimit(1, reservesSpace: true)
                .truncationMode(.tail)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityIdentifier(A11yID.trendsInspectorMeds)
                .accessibilityValue(medications)
            Rectangle()
                .fill(PeriColor.blush100)
                .frame(height: PeriSpace.hairline)
            symptomsBlock(tallies, lineLimit: symptomLines, accessibilityValue: symptoms)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
        .onTapGesture(perform: onOpen)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(A11yID.trendsInspector)
        .accessibilityValue([header, medications, symptoms].joined(separator: "\n"))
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

    private func symptomsBlock(
        _ tallies: [TrendsDaySymptomTally],
        lineLimit: Int,
        accessibilityValue: String
    ) -> some View {
        reservedSymptomLines(lineLimit)
            .frame(maxWidth: .infinity, alignment: .topLeading)
            .hidden()
            .overlay(alignment: .topLeading) {
                TrendsSymptomChipLayout(
                    spacing: PeriSpace.row,
                    lineSpacing: PeriSpace.row / 2,
                    lineLimit: lineLimit,
                    chipCount: tallies.count
                ) {
                    ForEach(tallies, id: \.symptomId) { tally in
                        symptomChip(tally)
                    }
                    if !tallies.isEmpty {
                        ForEach(1...tallies.count, id: \.self) { hidden in
                            overflowBadge(hidden)
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .clipped()
            .accessibilityElement(children: .ignore)
            .accessibilityIdentifier(A11yID.trendsInspectorSymptoms)
            .accessibilityValue(accessibilityValue)
    }

    private func reservedSymptomLines(_ lineLimit: Int) -> some View {
        VStack(alignment: .leading, spacing: PeriSpace.row / 2) {
            ForEach(0..<lineLimit, id: \.self) { _ in
                symptomChip(slotTally)
            }
        }
    }

    private func symptomChip(_ tally: TrendsDaySymptomTally) -> some View {
        let scored = tally.minStrength != nil
        let strength = TrendsDayInspectorLogic.strengthCopy(
            min: tally.minStrength,
            max: tally.maxStrength
        )
        return HStack(alignment: .center, spacing: PeriSpace.row / 2) {
            Text(tally.name)
                .font(.caption)
                .foregroundStyle(PeriColor.ink)
                .lineLimit(1)
            Text(strength)
                .font(.caption.weight(.semibold))
                .foregroundStyle(scored ? PeriColor.blush800 : PeriColor.inkMuted)
                .lineLimit(1)
                .fixedSize()
                .padding(.horizontal, PeriSpace.row)
                .padding(.vertical, 3)
                .background(Capsule().fill(scored ? PeriColor.blush100 : Color.clear))
            Text("(\(tally.loggedCount)/\(tally.reachingCount))")
                .font(.caption)
                .foregroundStyle(PeriColor.inkMuted)
                .lineLimit(1)
                .fixedSize()
        }
        .fixedSize()
    }

    private func overflowBadge(_ hidden: Int) -> some View {
        Text("+\(hidden)")
            .font(.caption.weight(.semibold))
            .foregroundStyle(PeriColor.inkMuted)
            .lineLimit(1)
            .fixedSize()
    }

    private var slotTally: TrendsDaySymptomTally {
        TrendsDaySymptomTally(
            symptomId: "slot",
            name: "Slot",
            strengths: [1, 2],
            reachingCount: 3
        )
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

private struct TrendsSymptomChipLayout: Layout {
    var spacing: CGFloat
    var lineSpacing: CGFloat
    var lineLimit: Int
    var chipCount: Int

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        arrange(in: proposal.width ?? .infinity, subviews: subviews).size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let arranged = arrange(in: bounds.width, subviews: subviews)
        for (index, subview) in subviews.enumerated() {
            if let frame = arranged.frames[index] {
                subview.place(
                    at: CGPoint(x: bounds.minX + frame.minX, y: bounds.minY + frame.minY),
                    proposal: ProposedViewSize(frame.size)
                )
            } else {
                subview.place(
                    at: CGPoint(x: bounds.minX - 1000, y: bounds.minY),
                    proposal: .zero
                )
            }
        }
    }

    private func arrange(in maxWidth: CGFloat, subviews: Subviews) -> (frames: [CGRect?], size: CGSize) {
        let chips = Array(subviews.prefix(chipCount))
        let badges = Array(subviews.dropFirst(chipCount))
        let chipWidths = chips.map { Double($0.sizeThatFits(.unspecified).width) }
        let overflowWidths = badges.map { Double($0.sizeThatFits(.unspecified).width) }
        let visible = TrendsDayInspectorLogic.visibleSymptomChipCount(
            chipWidths: chipWidths,
            overflowWidths: overflowWidths,
            availableWidth: Double(maxWidth),
            spacing: Double(spacing),
            lineLimit: lineLimit
        )
        let hidden = chipCount - visible
        var frames: [CGRect?] = Array(repeating: nil, count: subviews.count)
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowHeight: CGFloat = 0
        var usedWidth: CGFloat = 0
        for index in 0..<visible {
            place(
                chips[index],
                at: &x,
                y: &y,
                rowHeight: &rowHeight,
                usedWidth: &usedWidth,
                maxWidth: maxWidth,
                into: &frames,
                index: index
            )
        }
        if hidden > 0, hidden <= badges.count {
            place(
                badges[hidden - 1],
                at: &x,
                y: &y,
                rowHeight: &rowHeight,
                usedWidth: &usedWidth,
                maxWidth: maxWidth,
                into: &frames,
                index: chipCount + hidden - 1
            )
        }
        return (frames, CGSize(width: min(usedWidth, maxWidth), height: y + rowHeight))
    }

    private func place(
        _ subview: LayoutSubview,
        at x: inout CGFloat,
        y: inout CGFloat,
        rowHeight: inout CGFloat,
        usedWidth: inout CGFloat,
        maxWidth: CGFloat,
        into frames: inout [CGRect?],
        index: Int
    ) {
        let size = subview.sizeThatFits(.unspecified)
        if x > 0, x + size.width > maxWidth {
            x = 0
            y += rowHeight + lineSpacing
            rowHeight = 0
        }
        frames[index] = CGRect(origin: CGPoint(x: x, y: y), size: size)
        x += size.width + spacing
        rowHeight = max(rowHeight, size.height)
        usedWidth = max(usedWidth, x - spacing)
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
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    var chart: SymptomTrendChart
    var day: Int
    var summary: TakenMedsOnDaySummary

    var body: some View {
        DialogChrome(
            title: app.t("trends.dayBadge", ["day": "\(day)"]),
            identifier: A11yID.sheetTrendsDay,
            onClose: { dialogClose() }
        ) {
            VStack(alignment: .leading, spacing: 0) {
                medicationsSection()
                symptomsSection()
            }
        }
    }

    private func medicationsSection() -> some View {
        let marks = TrendsDayInspectorLogic.changeMarks(day: day, charts: chart.charts)
        return VStack(alignment: .leading, spacing: 6) {
            sectionKicker(app.t("trends.inspector.meds"))
            insetCard {
                VStack(alignment: .leading, spacing: PeriSpace.row) {
                    cycleGrid(ids: summary.cycleLines.map(\.cycleStart)) { start in
                        if let line = summary.cycleLines.first(where: { $0.cycleStart == start }) {
                            Text(TrendsTakenMedsCopy.cycleValue(line, app: app, doseLogs: store.doseLogs))
                                .font(.footnote)
                                .foregroundStyle(PeriColor.ink)
                                .fixedSize(horizontal: false, vertical: true)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                    if !marks.isEmpty {
                        Rectangle()
                            .fill(PeriColor.blush100)
                            .frame(height: PeriSpace.hairline)
                        tickCopy(marks)
                    }
                }
            }
        }
        .padding(.bottom, PeriSpace.pad + 6)
    }

    private func symptomsSection() -> some View {
        VStack(alignment: .leading, spacing: 6) {
            sectionKicker(app.t("trends.inspector.symptoms"))
            VStack(alignment: .leading, spacing: 10) {
                ForEach(chart.charts, id: \.id) { symptom in
                    symptomCard(symptom)
                }
            }
        }
    }

    private func symptomCard(_ symptom: SymptomDayChart) -> some View {
        let rows = TrendsDayInspectorLogic.symptomCycleRows(
            day: day,
            symptom: symptom,
            cycles: chart.cycles
        )
        let value = rows.map { rowValue($0, symptomId: symptom.id) }.joined(separator: "\n")
        return insetCard {
            VStack(alignment: .leading, spacing: PeriSpace.row) {
                Text(app.symptomTitle(symptom.id))
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(PeriColor.ink)
                    .fixedSize(horizontal: false, vertical: true)
                if TrendsDayInspectorLogic.symptomHasNoEntries(rows) {
                    Text(app.t("trends.detail.empty"))
                        .font(.caption)
                        .foregroundStyle(PeriColor.inkMuted)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading)
                } else {
                    cycleGrid(ids: rows.map(\.cycleStart)) { start in
                        if let row = rows.first(where: { $0.cycleStart == start }) {
                            symptomValue(row)
                        }
                    }
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(app.symptomTitle(symptom.id))
        .accessibilityValue(value)
        .accessibilityIdentifier(A11yID.trendsDetail(symptom.id))
    }

    @ViewBuilder
    private func symptomValue(_ row: TrendsDaySymptomCycleRow) -> some View {
        if let strength = row.strength {
            Text(app.t("trends.detail.strength", ["strength": "\(strength)"]))
                .font(.caption.weight(.semibold))
                .foregroundStyle(PeriColor.blush800)
                .padding(.horizontal, PeriSpace.row)
                .padding(.vertical, 3)
                .background(Capsule().fill(PeriColor.blush100))
        } else {
            Text(app.t("trends.detail.none"))
                .font(.caption)
                .foregroundStyle(PeriColor.inkMuted)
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
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityIdentifier(A11yID.trendsTickCopy(chart.charts.first?.id ?? "change"))
            .accessibilityValue(value)
    }

    private func sectionKicker(_ title: String) -> some View {
        Text(title.uppercased(with: app.locale.language.locale))
            .font(.caption2.weight(.semibold))
            .foregroundStyle(PeriColor.inkMuted)
            .tracking(0.6)
    }

    private func insetCard<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        content()
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(PeriColor.blush25)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(PeriColor.blush200, lineWidth: PeriSpace.hairline)
            )
    }

    @ViewBuilder
    private func cycleGrid<Value: View>(
        ids: [String],
        @ViewBuilder value: @escaping (String) -> Value
    ) -> some View {
        if dynamicTypeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: 6) {
                ForEach(ids, id: \.self) { start in
                    VStack(alignment: .leading, spacing: 2) {
                        cycleDate(start)
                        value(start)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        } else {
            Grid(alignment: .leading, horizontalSpacing: PeriSpace.row, verticalSpacing: 6) {
                ForEach(ids, id: \.self) { start in
                    GridRow(alignment: .firstTextBaseline) {
                        cycleDate(start)
                        value(start)
                    }
                }
            }
        }
    }

    private func cycleDate(_ start: String) -> some View {
        Text(TrendsTakenMedsCopy.cycleDate(start, app: app))
            .font(.caption)
            .foregroundStyle(PeriColor.inkMuted)
            .monospacedDigit()
            .gridColumnAlignment(.leading)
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
        let date = cycleDate(line.cycleStart, app: app)
        if line.items.isEmpty {
            return app.t("trends.takenMeds.cycleEmpty", ["date": date])
        }
        return app.t("trends.takenMeds.group", [
            "dates": date,
            "list": itemList(line.items, app: app, doseLogs: doseLogs),
        ])
    }

    static func cycleDate(_ start: String, app: AppModel) -> String {
        DateCopy.shortDay(start, locale: app.locale.language.locale)
    }

    static func cycleValue(_ line: TakenMedsCycleLine, app: AppModel, doseLogs: [DoseLog]? = nil) -> String {
        if line.items.isEmpty {
            return app.t("trends.takenMeds.none")
        }
        return itemList(line.items, app: app, doseLogs: doseLogs)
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
