import SwiftUI
import PeriMediDomain
import PeriDesign

struct TrendsView: View {
    @EnvironmentObject private var app: AppModel
    @EnvironmentObject private var store: Store
    @AppStorage(TrendsSelectionStorage.selectedKey) private var selectedStorage = ""
    @AppStorage(TrendsSelectionStorage.cycleCountKey) private var cycleCountStorage = ""
    @State private var selected: SelectedDay?

    private struct SelectedDay: Equatable {
        var symptomId: String
        var cycleStart: String
        var day: Int
    }

    private enum StripMetrics {
        static var markerLane: CGFloat { PeriSpace.pad }
        static var barArea: CGFloat { PeriSpace.pad + PeriSpace.row }
        static var height: CGFloat { markerLane + barArea }
        static var tickRow: CGFloat { PeriSpace.pad + PeriSpace.row }
        static var barWidthRatio: CGFloat { 0.55 }
    }

    var body: some View {
        let storedIds = TrendsSelectionStorage.parse(selectedStorage)
        let result = SymptomTrendLogic.summarize(
            today: DateKeys.todayKey(),
            periods: store.periods,
            settings: store.settings,
            scores: store.symptomScores,
            changes: store.medicationChanges,
            directory: store.symptomDirectory,
            selectedIds: storedIds,
            cycleCount: TrendsSelectionStorage.cycleCount(from: cycleCountStorage)
        )
        ScrollView {
            GlassCard {
                VStack(alignment: .leading, spacing: PeriSpace.row) {
                    switch result.kind {
                    case .hidden, .needCycles:
                        emptyCopy("need-cycles", key: "trends.needCycles")
                    case .noScores:
                        emptyCopy("no-scores", key: "trends.noScores")
                    case .chart(let chart):
                        chartBody(chart)
                    }
                    Text(containerValue(result))
                        .font(.caption2)
                        .foregroundStyle(.clear)
                        .accessibilityIdentifier(A11yID.trendsStatus)
                        .accessibilityValue(containerValue(result))
                }
                .padding(PeriSpace.pad)
                .frame(maxWidth: .infinity, alignment: .topLeading)
                .accessibilityElement(children: .contain)
            }
            .accessibilityIdentifier(A11yID.trendsScreen)
            .accessibilityElement(children: .contain)
            .padding(.horizontal, PeriSpace.pad)
            .padding(.top, PeriSpace.row)
            .padding(.bottom, PeriSpace.pad)
            .transaction { $0.animation = nil }
        }
        .scrollIndicators(.hidden)
    }

    private func emptyCopy(_ value: String, key: String) -> some View {
        VStack(alignment: .leading, spacing: PeriSpace.row) {
            Text(app.t("\(key)Title"))
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(PeriColor.ink)
            Text(app.t(key))
                .font(.caption)
                .foregroundStyle(PeriColor.inkSoft)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier(A11yID.trendsEmpty)
                .accessibilityValue(value)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func chartBody(_ chart: SymptomTrendChart) -> some View {
        VStack(alignment: .leading, spacing: PeriSpace.row) {
            HStack(alignment: .center, spacing: PeriSpace.row) {
                cycleMenu(chart.cycleCount)
                Spacer(minLength: 0)
                PillButton(
                    title: app.t("trends.change"),
                    kind: .secondary,
                    identifier: A11yID.trendsChange
                ) {
                    app.showTrendsPicker = true
                }
            }
            cues()
            VStack(alignment: .leading, spacing: PeriSpace.pad) {
                ForEach(Array(chart.charts.enumerated()), id: \.element.id) { index, symptom in
                    symptomBlock(chart, symptom: symptom, exposeCycleLabels: index == 0)
                }
            }
            .frame(minHeight: PeriSpace.row, alignment: .topLeading)
            .accessibilityIdentifier(A11yID.trendsPlot)
            .accessibilityElement(children: .contain)
        }
    }

    private func cues() -> some View {
        VStack(alignment: .leading, spacing: PeriSpace.row) {
            Text(app.t("trends.axis"))
                .font(.caption.weight(.semibold))
                .foregroundStyle(PeriColor.ink)
                .accessibilityIdentifier(A11yID.trendsAxis)
                .accessibilityValue("strength")
            markKey()
        }
        .accessibilityElement(children: .contain)
    }

    private func symptomBlock(
        _ chart: SymptomTrendChart,
        symptom: SymptomDayChart,
        exposeCycleLabels: Bool
    ) -> some View {
        VStack(alignment: .leading, spacing: PeriSpace.row) {
            Text(app.symptomTitle(symptom.id))
                .font(.caption.weight(.semibold))
                .foregroundStyle(PeriColor.ink)
                .accessibilityIdentifier(A11yID.trendsSeries(symptom.id))
                .accessibilityValue("on")
            stripBoard(chart, symptom: symptom, exposeCycleLabels: exposeCycleLabels)
            readout(for: symptom)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .contain)
    }

    private func stripBoard(
        _ chart: SymptomTrendChart,
        symptom: SymptomDayChart,
        exposeCycleLabels: Bool
    ) -> some View {
        let spansYears = spansYears(chart.cycles)
        let labelW = TrendsStyle.periodLabelWidth(spansYears: spansYears)
        let newestFirst = Array(chart.cycles.reversed())
        return GeometryReader { geo in
            let plotW = max(PeriSpace.row, geo.size.width - labelW)
            let slot = plotW / CGFloat(max(chart.maxCycleDay, 1))
            VStack(alignment: .leading, spacing: PeriSpace.row) {
                ForEach(Array(newestFirst.enumerated()), id: \.element.start) { age, cycle in
                    stripRow(
                        symptom: symptom,
                        cycle: cycle,
                        age: age,
                        spansYears: spansYears,
                        exposeCycleLabels: exposeCycleLabels,
                        labelW: labelW,
                        plotW: plotW,
                        maxDay: chart.maxCycleDay,
                        slot: slot
                    )
                }
                dayTicks(maxDay: chart.maxCycleDay, labelW: labelW, plotW: plotW, slot: slot)
            }
        }
        .frame(height: boardHeight(chart.cycles.count))
        .accessibilityElement(children: .contain)
    }

    private func boardHeight(_ cycles: Int) -> CGFloat {
        let rows = CGFloat(max(cycles, 0))
        return rows * StripMetrics.height + rows * PeriSpace.row + StripMetrics.tickRow
    }

    private func stripRow(
        symptom: SymptomDayChart,
        cycle: TrendCycle,
        age: Int,
        spansYears: Bool,
        exposeCycleLabels: Bool,
        labelW: CGFloat,
        plotW: CGFloat,
        maxDay: Int,
        slot: CGFloat
    ) -> some View {
        HStack(alignment: .top, spacing: 0) {
            periodTitle(cycle.start, spansYears: spansYears, exposeId: exposeCycleLabels)
                .frame(width: labelW, height: StripMetrics.height, alignment: .leading)
            stripPlot(
                symptom: symptom,
                cycle: cycle,
                age: age,
                plotW: plotW,
                maxDay: maxDay,
                slot: slot
            )
            .frame(width: plotW, height: StripMetrics.height)
        }
        .accessibilityElement(children: .contain)
    }

    private func stripPlot(
        symptom: SymptomDayChart,
        cycle: TrendCycle,
        age: Int,
        plotW: CGFloat,
        maxDay: Int,
        slot: CGFloat
    ) -> some View {
        let strip = symptom.strips.first { $0.cycleStart == cycle.start }
        var points: [Int: SymptomCyclePoint] = [:]
        for point in strip?.points ?? [] {
            points[point.cycleDay] = point
        }
        let cycleMarks = symptom.marks.filter { $0.cycleStart == cycle.start }
        let opacity = TrendsStyle.barOpacity(age: age)
        let days = max(maxDay, 1)
        return ZStack(alignment: .topLeading) {
            cycleTrack(dayCount: min(cycle.dayCount, days), slot: slot)
            HStack(spacing: 0) {
                ForEach(1...days, id: \.self) { day in
                    dayColumn(
                        symptom: symptom,
                        cycle: cycle,
                        day: day,
                        point: points[day],
                        marks: cycleMarks.filter { $0.cycleDay == day },
                        slot: slot,
                        opacity: opacity
                    )
                }
            }
            .frame(width: plotW, alignment: .leading)
        }
        .frame(width: plotW, height: StripMetrics.height, alignment: .topLeading)
        .accessibilityElement(children: .contain)
    }

    private func dayColumn(
        symptom: SymptomDayChart,
        cycle: TrendCycle,
        day: Int,
        point: SymptomCyclePoint?,
        marks: [SymptomChangeMark],
        slot: CGFloat,
        opacity: Double
    ) -> some View {
        let highlighted = selected?.symptomId == symptom.id
            && selected?.cycleStart == cycle.start
            && selected?.day == day
        return ZStack(alignment: .top) {
            if highlighted {
                RoundedRectangle(cornerRadius: PeriSpace.hairline, style: .continuous)
                    .fill(PeriColor.blush200)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
            if let point {
                dayButton(
                    symptom: symptom,
                    cycleStart: cycle.start,
                    day: day,
                    severity: point.severity,
                    slot: slot,
                    opacity: opacity
                )
                ForEach(Array(marks.enumerated()), id: \.element.id) { index, mark in
                    changeButton(symptom: symptom, mark: mark, fullHeight: false, stack: index)
                }
            } else if !marks.isEmpty {
                ForEach(Array(marks.enumerated()), id: \.element.id) { index, mark in
                    changeButton(symptom: symptom, mark: mark, fullHeight: true, stack: index)
                }
            } else {
                Color.clear
                    .contentShape(Rectangle())
                    .onTapGesture { selected = nil }
                    .accessibilityHidden(true)
            }
        }
        .frame(width: slot, height: StripMetrics.height)
    }

    private func cycleTrack(dayCount: Int, slot: CGFloat) -> some View {
        RoundedRectangle(cornerRadius: PeriSpace.hairline, style: .continuous)
            .fill(PeriColor.blush100)
            .frame(width: slot * CGFloat(max(dayCount, 1)), height: StripMetrics.barArea)
            .offset(y: StripMetrics.markerLane)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }

    private func dayButton(
        symptom: SymptomDayChart,
        cycleStart: String,
        day: Int,
        severity: Int,
        slot: CGFloat,
        opacity: Double
    ) -> some View {
        Button {
            select(symptom: symptom.id, cycleStart: cycleStart, day: day)
        } label: {
            VStack(spacing: 0) {
                Color.clear.frame(height: StripMetrics.markerLane)
                ZStack(alignment: .bottom) {
                    Color.clear
                    strengthBar(severity: severity, width: barWidth(slot: slot), opacity: opacity)
                }
                .frame(maxHeight: .infinity)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(PlotPointButtonStyle())
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .accessibilityLabel(app.symptomTitle(symptom.id))
        .accessibilityIdentifier(A11yID.trendsDot(symptom.id, cycleStart, day))
        .accessibilityValue("day:\(day),strength:\(severity)")
    }

    private func changeButton(
        symptom: SymptomDayChart,
        mark: SymptomChangeMark,
        fullHeight: Bool,
        stack: Int
    ) -> some View {
        Button {
            select(symptom: symptom.id, cycleStart: mark.cycleStart, day: mark.cycleDay)
        } label: {
            VStack(spacing: 0) {
                changeTriangle()
                    .frame(maxWidth: .infinity)
                    .frame(height: StripMetrics.markerLane)
                if fullHeight {
                    Color.clear.frame(maxHeight: .infinity)
                }
            }
            .frame(maxWidth: .infinity)
            .frame(height: fullHeight ? StripMetrics.height : StripMetrics.markerLane, alignment: .top)
            .contentShape(Rectangle())
        }
        .buttonStyle(PlotPointButtonStyle())
        .offset(x: CGFloat(stack) * PeriSpace.hairline * 2)
        .zIndex(1)
        .accessibilityLabel(mark.nameSnapshot)
        .accessibilityIdentifier(A11yID.trendsTick(symptom.id, mark.id))
        .accessibilityValue("\(mark.nameSnapshot):\(mark.newValue)")
    }

    private func strengthBar(severity: Int, width: CGFloat, opacity: Double) -> some View {
        let steps = CGFloat(min(4, max(1, severity)))
        return RoundedRectangle(cornerRadius: PeriSpace.hairline, style: .continuous)
            .fill(PeriColor.symptom.opacity(opacity))
            .frame(width: width, height: StripMetrics.barArea * steps / 4)
    }

    private func barWidth(slot: CGFloat) -> CGFloat {
        min(PeriSpace.pad, max(PeriSpace.hairline * 2, slot * StripMetrics.barWidthRatio))
    }

    private func dayTicks(maxDay: Int, labelW: CGFloat, plotW: CGFloat, slot: CGFloat) -> some View {
        ZStack(alignment: .topLeading) {
            ForEach(xLabels(max(maxDay, 1)), id: \.self) { day in
                Text("\(day)")
                    .font(.caption2)
                    .foregroundStyle(PeriColor.inkMuted)
                    .position(
                        x: labelW + slot * (CGFloat(day) - 0.5),
                        y: StripMetrics.tickRow / 2
                    )
                    .allowsHitTesting(false)
            }
        }
        .frame(width: labelW + plotW, height: StripMetrics.tickRow, alignment: .topLeading)
        .allowsHitTesting(false)
    }

    @ViewBuilder
    private func periodTitle(_ start: String, spansYears: Bool, exposeId: Bool) -> some View {
        let title = Text(periodLabel(start, spansYears: spansYears))
            .font(.caption)
            .foregroundStyle(PeriColor.ink)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
        if exposeId {
            title.accessibilityIdentifier(A11yID.trendsCycleLabel(start))
        } else {
            title
        }
    }

    @ViewBuilder
    private func readout(for symptom: SymptomDayChart) -> some View {
        if let selected, selected.symptomId == symptom.id {
            let marks = symptom.marks.filter {
                $0.cycleStart == selected.cycleStart && $0.cycleDay == selected.day
            }
            let point = symptom.strips.first { $0.cycleStart == selected.cycleStart }?
                .points.first { $0.cycleDay == selected.day }
            if let point {
                readoutLine(
                    detailCopy(selected, day: point.cycleDay, strength: point.severity),
                    value: "id:\(selected.symptomId),start:\(selected.cycleStart),day:\(point.cycleDay),strength:\(point.severity)"
                )
            } else if !marks.isEmpty {
                readoutLine(
                    gapCopy(selected),
                    value: "id:\(selected.symptomId),start:\(selected.cycleStart),day:\(selected.day)"
                )
            }
            if !marks.isEmpty {
                tickCopy(marks)
            }
        }
    }

    private func readoutLine(_ text: String, value: String) -> some View {
        Text(text)
            .font(.caption)
            .foregroundStyle(PeriColor.inkSoft)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityIdentifier(A11yID.trendsDetail)
            .accessibilityValue(value)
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
            .accessibilityIdentifier(A11yID.trendsTickCopy)
            .accessibilityValue(value)
    }

    private func detailCopy(_ selected: SelectedDay, day: Int, strength: Int) -> String {
        app.t("trends.detail", [
            "name": app.symptomTitle(selected.symptomId),
            "start": DateCopy.day(selected.cycleStart, locale: app.locale.language.locale),
            "day": "\(day)",
            "strength": "\(strength)",
        ])
    }

    private func gapCopy(_ selected: SelectedDay) -> String {
        app.t("trends.detail.gap", [
            "name": app.symptomTitle(selected.symptomId),
            "start": DateCopy.day(selected.cycleStart, locale: app.locale.language.locale),
            "day": "\(selected.day)",
        ])
    }

    private func select(symptom: String, cycleStart: String, day: Int) {
        selected = SelectedDay(symptomId: symptom, cycleStart: cycleStart, day: day)
    }

    private func cycleMenu(_ count: Int) -> some View {
        Menu {
            ForEach(SymptomTrendLogic.minCycleCount...SymptomTrendLogic.maxCycleCount, id: \.self) { option in
                Button(cycleLabel(option)) {
                    cycleCountStorage = String(option)
                }
                .accessibilityIdentifier(A11yID.trendsCycleOption(option))
            }
        } label: {
            Text(cycleLabel(count))
                .font(.caption.weight(.semibold))
                .foregroundStyle(PeriColor.ink)
                .padding(.horizontal, PeriSpace.pad)
                .frame(minHeight: PeriSpace.minControl)
                .background(Capsule().fill(PeriColor.blush50))
                .overlay(Capsule().stroke(PeriColor.blush200, lineWidth: PeriSpace.hairline))
        }
        .accessibilityIdentifier(A11yID.trendsCycles)
        .accessibilityValue("\(count)")
    }

    private func cycleLabel(_ count: Int) -> String {
        if count == 1 {
            return app.t("trends.cycles.one")
        }
        return app.t("trends.cycles.many", ["count": "\(count)"])
    }

    private func containerValue(_ result: SymptomTrendResult) -> String {
        switch result.kind {
        case .hidden, .needCycles:
            return "need-cycles"
        case .noScores:
            return "no-scores"
        case .chart(let chart):
            return "ids:" + chart.charts.map(\.id).joined(separator: ",")
        }
    }

    private func markKey() -> some View {
        let title = app.t("trends.markKey")
        return HStack(spacing: PeriSpace.row) {
            changeTriangle()
            Text(title)
                .font(.caption)
                .foregroundStyle(PeriColor.ink)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title)
        .accessibilityIdentifier(A11yID.trendsMarkKey)
    }

    private func changeTriangle() -> some View {
        ZStack {
            DownTriangle()
                .stroke(
                    Color.white,
                    style: StrokeStyle(lineWidth: PeriSpace.hairline * 2, lineJoin: .round)
                )
            DownTriangle()
                .fill(PeriColor.ink)
        }
        .frame(width: PeriSpace.row + PeriSpace.row / 2, height: PeriSpace.row)
    }

    private func periodLabel(_ start: String, spansYears: Bool) -> String {
        let locale = app.locale.language.locale
        if spansYears {
            return DateCopy.day(start, locale: locale)
        }
        return DateCopy.shortDay(start, locale: locale)
    }

    private func spansYears(_ cycles: [TrendCycle]) -> Bool {
        Set(cycles.map { String($0.start.prefix(4)) }).count > 1
    }

    private func xLabels(_ maxDay: Int) -> [Int] {
        if maxDay <= 1 { return [1] }
        var days = [1]
        var day = 7
        while day < maxDay {
            if maxDay - day >= 4 { days.append(day) }
            day += 7
        }
        days.append(maxDay)
        return days
    }

    /// Daily columns sit inside the page scroll view. A plain button that small
    /// loses the tap to scrolling. This style claims the tap.
    private struct PlotPointButtonStyle: PrimitiveButtonStyle {
        func makeBody(configuration: Configuration) -> some View {
            configuration.label
                .contentShape(Rectangle())
                .highPriorityGesture(TapGesture().onEnded { configuration.trigger() })
        }
    }

    private struct DownTriangle: Shape {
        func path(in rect: CGRect) -> Path {
            var path = Path()
            path.move(to: CGPoint(x: rect.midX, y: rect.maxY))
            path.addLine(to: CGPoint(x: rect.minX, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
            path.closeSubpath()
            return path
        }
    }
}
