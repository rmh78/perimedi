import SwiftUI
import UIKit
import PeriMediDomain
import PeriDesign

struct TrendsRulerPiece: Equatable {
    var minY: CGFloat? = nil
    var maxY: CGFloat? = nil
    var plotMaxY: CGFloat? = nil
    var clips: Bool? = nil

    func merged(with other: TrendsRulerPiece) -> TrendsRulerPiece {
        TrendsRulerPiece(
            minY: other.minY ?? minY,
            maxY: other.maxY ?? maxY,
            plotMaxY: other.plotMaxY ?? plotMaxY,
            clips: other.clips ?? clips
        )
    }
}

private struct TrendsRulerLayoutKey: PreferenceKey {
    static var defaultValue: [String: TrendsRulerPiece] = [:]

    static func reduce(
        value: inout [String: TrendsRulerPiece],
        nextValue: () -> [String: TrendsRulerPiece]
    ) {
        value.merge(nextValue(), uniquingKeysWith: { old, new in old.merged(with: new) })
    }
}

struct TrendsView: View {
    @EnvironmentObject private var app: AppModel
    @EnvironmentObject private var store: Store
    @AppStorage(TrendsSelectionStorage.selectedKey) private var selectedStorage = ""
    @AppStorage(TrendsSelectionStorage.cycleCountKey) private var cycleCountStorage = ""
    @State private var selectedDay: Int?

    private enum StripMetrics {
        static var height: CGFloat { PeriSpace.pad * 2 }
        static var barArea: CGFloat { PeriSpace.pad + PeriSpace.row }
        static var gap: CGFloat { (PeriSpace.pad + PeriSpace.row) / 2 }
        static var labelGap: CGFloat { PeriSpace.row / 2 }
        static var tickRow: CGFloat { PeriSpace.pad }
        static var barCorner: CGFloat { PeriSpace.hairline * 3 }
        static var selectionStroke: CGFloat { PeriSpace.hairline + PeriSpace.hairline / 2 }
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
            VStack(alignment: .leading, spacing: PeriSpace.row) {
                switch result.kind {
                case .hidden, .needCycles:
                    borderedCard { emptyCopy("need-cycles", key: "trends.needCycles") }
                case .noScores:
                    borderedCard { emptyCopy("no-scores", key: "trends.noScores") }
                case .chart(let chart):
                    chartBody(chart)
                }
                Text(containerValue(result))
                    .font(.caption2)
                    .foregroundStyle(.clear)
                    .accessibilityIdentifier(A11yID.trendsStatus)
                    .accessibilityValue(containerValue(result))
            }
            .padding(.horizontal, PeriSpace.pad)
            .padding(.top, PeriSpace.row)
            .padding(.bottom, PeriSpace.pad)
            .frame(maxWidth: .infinity, alignment: .topLeading)
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier(A11yID.trendsScreen)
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
            let shown = shownDay(in: chart)
            let labelW = TrendsStyle.periodLabelWidth(spansYears: spansYears(chart.cycles))
            VStack(alignment: .leading, spacing: PeriSpace.pad) {
                ForEach(Array(chart.charts.enumerated()), id: \.element.id) { index, symptom in
                    symptomBlock(
                        chart,
                        symptom: symptom,
                        exposeCycleLabels: index == 0,
                        selectedDay: shown
                    )
                }
            }
            .coordinateSpace(name: "trendsCards")
            .overlayPreferenceValue(TrendsRulerLayoutKey.self) { pieces in
                if let shown {
                    stackRuler(
                        day: shown,
                        maxDay: chart.maxCycleDay,
                        labelWidth: labelW,
                        spans: rulerSpans(chartCount: chart.charts.count, pieces: pieces)
                    )
                }
            }
            .onChange(of: selectionScope(chart)) { _, _ in
                selectedDay = shownDay(in: chart)
            }
            .frame(minHeight: PeriSpace.row, alignment: .topLeading)
            .accessibilityIdentifier(A11yID.trendsPlot)
            .accessibilityElement(children: .contain)
            .overlay {
                if let shown {
                    rulerBadge(day: shown, maxDay: chart.maxCycleDay, labelWidth: labelW)
                }
            }
        }
    }

    private func cues() -> some View {
        WrappingHStack(spacing: PeriSpace.pad, lineSpacing: PeriSpace.row) {
            Text(app.t("trends.axis"))
                .font(.caption)
                .foregroundStyle(PeriColor.inkSoft)
                .accessibilityIdentifier(A11yID.trendsAxis)
                .accessibilityValue("strength")
            markKey()
        }
        .accessibilityElement(children: .contain)
    }

    private func borderedCard<Content: View>(
        horizontal: CGFloat = PeriSpace.pad,
        @ViewBuilder content: () -> Content
    ) -> some View {
        content()
            .padding(.horizontal, horizontal)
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
    }

    private func symptomBlock(
        _ chart: SymptomTrendChart,
        symptom: SymptomDayChart,
        exposeCycleLabels: Bool,
        selectedDay: Int?
    ) -> some View {
        let lines = selectedDay.map {
            TrendsStyle.dayLines(day: $0, symptom: symptom, cycles: chart.cycles)
        } ?? []
        return borderedCard(horizontal: PeriSpace.row) {
            VStack(alignment: .leading, spacing: PeriSpace.row) {
                VStack(alignment: .leading, spacing: PeriSpace.row) {
                    Text(app.symptomTitle(symptom.id))
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(PeriColor.ink)
                        .accessibilityIdentifier(A11yID.trendsSeries(symptom.id))
                        .accessibilityValue("on")
                    stripBoard(
                        chart,
                        symptom: symptom,
                        exposeCycleLabels: exposeCycleLabels,
                        selectedDay: selectedDay
                    )
                }
                .background {
                    GeometryReader { geo in
                        Color.clear.preference(
                            key: TrendsRulerLayoutKey.self,
                            value: [
                                symptom.id: TrendsRulerPiece(
                                    plotMaxY: geo.frame(in: .named("trendsCards")).maxY
                                ),
                            ]
                        )
                    }
                }
                readout(symptom: symptom, lines: lines)
            }
            .accessibilityElement(children: .contain)
        }
        .background {
            GeometryReader { geo in
                let frame = geo.frame(in: .named("trendsCards"))
                Color.clear.preference(
                    key: TrendsRulerLayoutKey.self,
                    value: [
                        symptom.id: TrendsRulerPiece(
                            minY: frame.minY,
                            maxY: frame.maxY,
                            clips: !lines.isEmpty
                        ),
                    ]
                )
            }
        }
    }

    private func stripBoard(
        _ chart: SymptomTrendChart,
        symptom: SymptomDayChart,
        exposeCycleLabels: Bool,
        selectedDay: Int?
    ) -> some View {
        let spansYears = spansYears(chart.cycles)
        let labelW = TrendsStyle.periodLabelWidth(spansYears: spansYears)
        let newestFirst = Array(chart.cycles.reversed())
        return GeometryReader { geo in
            let lane = TrendsStyle.plotLane(
                containerWidth: geo.size.width,
                labelWidth: labelW,
                inset: 0,
                gap: StripMetrics.labelGap
            )
            let plotW = lane.width
            let slot = plotW / CGFloat(max(chart.maxCycleDay, 1))
            VStack(alignment: .leading, spacing: StripMetrics.gap) {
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
                        slot: slot,
                        selectedDay: selectedDay
                    )
                }
                dayTicks(
                    maxDay: chart.maxCycleDay,
                    labelW: labelW,
                    plotW: plotW,
                    slot: slot,
                    selectedDay: selectedDay
                )
            }
            .overlay {
                TrendsStripScrub(plotMinX: lane.minX) { point in
                    scrub(
                        point,
                        cycles: newestFirst,
                        plotMinX: lane.minX,
                        slot: slot,
                        maxDay: chart.maxCycleDay
                    )
                }
                .allowsHitTesting(false)
                .accessibilityHidden(true)
            }
        }
        .frame(height: boardHeight(chart.cycles.count))
        .accessibilityElement(children: .contain)
    }

    private func boardHeight(_ cycles: Int) -> CGFloat {
        let rows = CGFloat(max(cycles, 0))
        return rows * StripMetrics.height + rows * StripMetrics.gap + StripMetrics.tickRow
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
        slot: CGFloat,
        selectedDay: Int?
    ) -> some View {
        HStack(alignment: .bottom, spacing: StripMetrics.labelGap) {
            periodTitle(cycle.start, spansYears: spansYears, age: age, exposeId: exposeCycleLabels)
                .frame(width: labelW, height: StripMetrics.height, alignment: .bottomTrailing)
            stripPlot(
                symptom: symptom,
                cycle: cycle,
                age: age,
                plotW: plotW,
                maxDay: maxDay,
                slot: slot,
                selectedDay: selectedDay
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
        slot: CGFloat,
        selectedDay: Int?
    ) -> some View {
        let strip = symptom.strips.first { $0.cycleStart == cycle.start }
        var points: [Int: SymptomCyclePoint] = [:]
        for point in strip?.points ?? [] {
            points[point.cycleDay] = point
        }
        let cycleMarks = symptom.marks.filter { $0.cycleStart == cycle.start }
        let days = max(maxDay, 1)
        return ZStack(alignment: .topLeading) {
            baseline(dayCount: min(cycle.dayCount, days), slot: slot)
            HStack(spacing: 0) {
                ForEach(1...days, id: \.self) { day in
                    dayColumn(
                        symptom: symptom,
                        cycle: cycle,
                        day: day,
                        point: points[day],
                        marks: cycleMarks.filter { $0.cycleDay == day },
                        slot: slot,
                        opacity: TrendsStyle.barOpacity(
                            age: age,
                            day: day,
                            selectedDay: selectedDay
                        ),
                        selectedDay: selectedDay
                    )
                }
            }
            .frame(width: plotW, alignment: .leading)
        }
        .frame(width: plotW, height: StripMetrics.height, alignment: .topLeading)
        .accessibilityElement(children: .contain)
    }

    private func scrub(
        _ point: CGPoint,
        cycles: [TrendCycle],
        plotMinX: CGFloat,
        slot: CGFloat,
        maxDay: Int
    ) {
        let stride = StripMetrics.height + StripMetrics.gap
        guard stride > 0 else { return }
        let row = Int(floor(point.y / stride))
        guard row >= 0, row < cycles.count else { return }
        let within = point.y - CGFloat(row) * stride
        guard within <= StripMetrics.height else { return }
        let x = point.x - plotMinX
        guard x >= 0 else { return }
        let day = TrendsStyle.day(at: x, slot: slot, maxDay: maxDay)
        if selectedDay != day {
            selectedDay = day
        }
    }

    private func dayColumn(
        symptom: SymptomDayChart,
        cycle: TrendCycle,
        day: Int,
        point: SymptomCyclePoint?,
        marks: [SymptomChangeMark],
        slot: CGFloat,
        opacity: Double,
        selectedDay: Int?
    ) -> some View {
        let scored = point != nil
        let changed = !marks.isEmpty
        let barOutline = TrendsStyle.outlinesScore(
            day: day,
            selectedDay: selectedDay,
            hasScore: scored
        )
        let gapOutline = TrendsStyle.outlinesChangeColumn(
            day: day,
            selectedDay: selectedDay,
            hasScore: scored,
            hasChange: changed
        )
        return ZStack(alignment: .bottom) {
            if let point {
                dayButton(
                    symptom: symptom,
                    cycleStart: cycle.start,
                    day: day,
                    severity: point.severity,
                    slot: slot,
                    opacity: opacity
                )
                if barOutline {
                    barStroke(severity: point.severity, slot: slot)
                }
            } else if !marks.isEmpty {
                ForEach(Array(marks.enumerated()), id: \.element.id) { index, mark in
                    changeButton(symptom: symptom, mark: mark, fullHeight: true, stack: index)
                }
                if gapOutline {
                    emptyDayOutline()
                }
            } else {
                Color.clear
                    .contentShape(Rectangle())
                    .onTapGesture { self.selectedDay = nil }
                    .accessibilityHidden(true)
            }
        }
        .frame(width: slot, height: StripMetrics.height, alignment: .bottom)
        .overlay(alignment: .top) {
            if point != nil {
                ForEach(Array(marks.enumerated()), id: \.element.id) { index, mark in
                    changeButton(symptom: symptom, mark: mark, fullHeight: false, stack: index)
                }
            }
        }
    }

    private func baseline(dayCount: Int, slot: CGFloat) -> some View {
        Rectangle()
            .fill(PeriColor.blush200)
            .frame(width: slot * CGFloat(max(dayCount, 1)), height: PeriSpace.hairline)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }

    private func barStroke(severity: Int, slot: CGFloat) -> some View {
        RoundedRectangle(cornerRadius: StripMetrics.barCorner, style: .continuous)
            .strokeBorder(PeriColor.ink, lineWidth: StripMetrics.selectionStroke)
            .frame(width: barWidth(slot: slot), height: barHeight(severity))
            .padding(.bottom, PeriSpace.hairline)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }

    private func emptyDayOutline() -> some View {
        RoundedRectangle(cornerRadius: StripMetrics.barCorner, style: .continuous)
            .strokeBorder(PeriColor.ink.opacity(0.35), lineWidth: PeriSpace.hairline)
            .padding(PeriSpace.hairline)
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
            select(day: day)
        } label: {
            ZStack(alignment: .bottom) {
                Color.clear
                strengthBar(severity: severity, width: barWidth(slot: slot), opacity: opacity)
                    .padding(.bottom, PeriSpace.hairline)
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
            select(day: mark.cycleDay)
        } label: {
            VStack(spacing: 0) {
                changeTriangle()
                if fullHeight {
                    Color.clear.frame(maxHeight: .infinity)
                }
            }
            .frame(
                maxWidth: fullHeight ? .infinity : PeriSpace.row,
                maxHeight: fullHeight ? .infinity : PeriSpace.row
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(PlotPointButtonStyle())
        .offset(x: CGFloat(stack) * PeriSpace.hairline * 2)
        .zIndex(1)
        .accessibilityLabel(mark.nameSnapshot)
        .accessibilityIdentifier(A11yID.trendsTick(symptom.id, mark.id))
        .accessibilityValue("\(mark.nameSnapshot):\(mark.newValue)")
    }

    private func barHeight(_ severity: Int) -> CGFloat {
        let steps = CGFloat(min(4, max(1, severity)))
        return StripMetrics.barArea * steps / 4
    }

    private func strengthBar(severity: Int, width: CGFloat, opacity: Double) -> some View {
        RoundedRectangle(cornerRadius: StripMetrics.barCorner, style: .continuous)
            .fill(TrendsStyle.barColor.opacity(opacity))
            .frame(width: width, height: barHeight(severity))
    }

    private func barWidth(slot: CGFloat) -> CGFloat {
        TrendsStyle.barWidth(slot: slot)
    }

    private func dayTicks(
        maxDay: Int,
        labelW: CGFloat,
        plotW: CGFloat,
        slot: CGFloat,
        selectedDay: Int?
    ) -> some View {
        ZStack(alignment: .topLeading) {
            ForEach(xLabels(max(maxDay, 1)), id: \.self) { day in
                tickMark(day, slot: slot, selectedDay: selectedDay)
                    .position(
                        x: labelW + StripMetrics.labelGap + slot * (CGFloat(day) - 0.5),
                        y: StripMetrics.tickRow / 2
                    )
                    .allowsHitTesting(false)
            }
        }
        .frame(width: labelW + StripMetrics.labelGap + plotW, height: StripMetrics.tickRow, alignment: .topLeading)
        .allowsHitTesting(false)
    }

    @ViewBuilder
    private func tickMark(_ day: Int, slot: CGFloat, selectedDay: Int?) -> some View {
        let marked = selectedDay == day
        let ink = marked ? PeriColor.ink : PeriColor.inkMuted
        let font: Font = marked ? .caption2.weight(.semibold) : .caption2
        if day == 1 {
            ViewThatFits(in: .horizontal) {
                Text(app.t("trends.dayOne"))
                Text("1")
            }
            .font(font)
            .foregroundStyle(ink)
            .lineLimit(1)
            .frame(width: max(slot * 6, PeriSpace.minControl))
        } else {
            Text("\(day)")
                .font(font)
                .foregroundStyle(ink)
                .lineLimit(1)
        }
    }

    @ViewBuilder
    private func periodTitle(_ start: String, spansYears: Bool, age: Int, exposeId: Bool) -> some View {
        let newest = age == 0
        let title = Text(periodLabel(start, spansYears: spansYears))
            .font(newest ? .caption.weight(.semibold) : .caption)
            .foregroundStyle(newest ? PeriColor.ink : PeriColor.inkSoft)
            .multilineTextAlignment(.trailing)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
        if exposeId {
            title.accessibilityIdentifier(A11yID.trendsCycleLabel(start))
        } else {
            title
        }
    }

    @ViewBuilder
    private func readout(symptom: SymptomDayChart, lines: [TrendsDayLine]) -> some View {
        if !lines.isEmpty {
            let marks = lines.flatMap(\.marks)
            Text(lines.map { lineCopy($0) }.joined(separator: "\n"))
                .font(.caption)
                .foregroundStyle(PeriColor.inkSoft)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier(A11yID.trendsDetail(symptom.id))
                .accessibilityValue(lines.map { lineValue($0) }.joined(separator: "\n"))
            if !marks.isEmpty {
                tickCopy(marks, symptomId: symptom.id)
            }
        }
    }

    private func tickCopy(_ marks: [SymptomChangeMark], symptomId: String) -> some View {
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
            .accessibilityIdentifier(A11yID.trendsTickCopy(symptomId))
            .accessibilityValue(value)
    }

    private func lineCopy(_ line: TrendsDayLine) -> String {
        if let strength = line.strength {
            return app.t("trends.detail", [
                "name": app.symptomTitle(line.symptomId),
                "start": DateCopy.day(line.cycleStart, locale: app.locale.language.locale),
                "day": "\(line.day)",
                "strength": "\(strength)",
            ])
        }
        return app.t("trends.detail.gap", [
            "name": app.symptomTitle(line.symptomId),
            "start": DateCopy.day(line.cycleStart, locale: app.locale.language.locale),
            "day": "\(line.day)",
        ])
    }

    private func lineValue(_ line: TrendsDayLine) -> String {
        if let strength = line.strength {
            return "id:\(line.symptomId),start:\(line.cycleStart),day:\(line.day),strength:\(strength)"
        }
        return "id:\(line.symptomId),start:\(line.cycleStart),day:\(line.day)"
    }

    private func select(day: Int) {
        selectedDay = TrendsStyle.toggleDay(selectedDay, day: day)
    }

    private func selectionScope(_ chart: SymptomTrendChart) -> String {
        let ids = chart.charts.map(\.id).joined(separator: ",")
        let cycles = chart.cycles.map(\.start).joined(separator: ",")
        return "\(ids)|\(cycles)|\(chart.maxCycleDay)"
    }

    private func shownDay(in chart: SymptomTrendChart) -> Int? {
        TrendsStyle.reconcileDay(
            selectedDay,
            chartCount: chart.charts.count,
            maxDay: chart.maxCycleDay
        )
    }

    private func rulerSpans(
        chartCount: Int,
        pieces: [String: TrendsRulerPiece]
    ) -> [TrendsRulerSpan] {
        let spans = pieces.compactMap { _, piece -> TrendsRulerSpan? in
            guard let minY = piece.minY,
                  let maxY = piece.maxY,
                  let plotMaxY = piece.plotMaxY,
                  let clips = piece.clips
            else { return nil }
            return TrendsRulerSpan(
                minY: minY,
                maxY: maxY,
                plotMaxY: plotMaxY,
                clips: clips
            )
        }
        guard spans.count == chartCount else { return [] }
        return spans
    }

    private func dayBadgeCopy(_ day: Int) -> String {
        app.t("trends.dayBadge", ["day": "\(day)"])
    }

    private func stackRuler(
        day: Int,
        maxDay: Int,
        labelWidth: CGFloat,
        spans: [TrendsRulerSpan]
    ) -> some View {
        GeometryReader { geo in
            let lane = TrendsStyle.plotLane(
                containerWidth: geo.size.width,
                labelWidth: labelWidth,
                inset: PeriSpace.row,
                gap: StripMetrics.labelGap
            )
            let center = TrendsStyle.dayCenterX(
                plotMinX: lane.minX,
                plotWidth: lane.width,
                day: day,
                maxDay: maxDay
            )
            let segments = TrendsStyle.rulerSegments(spans)
            Path { path in
                for segment in segments {
                    path.move(to: CGPoint(x: center, y: segment.minY))
                    path.addLine(to: CGPoint(x: center, y: segment.maxY))
                }
            }
            .stroke(
                PeriColor.ink.opacity(TrendsStyle.rulerOpacity),
                style: StrokeStyle(lineWidth: TrendsStyle.rulerStroke, dash: TrendsStyle.rulerDash)
            )
            .allowsHitTesting(false)
            .accessibilityHidden(true)
            .frame(width: geo.size.width, height: geo.size.height, alignment: .topLeading)
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    /// Day / Tag badge, outside the plot container. A fixed box keeps it one
    /// short accessibility element and does not write a width during layout.
    private func rulerBadge(day: Int, maxDay: Int, labelWidth: CGFloat) -> some View {
        let badge = dayBadgeCopy(day)
        let badgeWidth = PeriSpace.minControl * 2 + PeriSpace.pad
        return GeometryReader { geo in
            let lane = TrendsStyle.plotLane(
                containerWidth: geo.size.width,
                labelWidth: labelWidth,
                inset: PeriSpace.row,
                gap: StripMetrics.labelGap
            )
            let center = TrendsStyle.dayCenterX(
                plotMinX: lane.minX,
                plotWidth: lane.width,
                day: day,
                maxDay: maxDay
            )
            let minX = TrendsStyle.clampedBadgeMinX(
                centerX: center,
                badgeWidth: badgeWidth,
                plotMinX: lane.minX,
                plotWidth: lane.width
            )
            Text(badge)
                .font(.caption2.weight(.semibold))
                .foregroundStyle(PeriColor.ink)
                .lineLimit(1)
                .padding(.horizontal, PeriSpace.row)
                .padding(.vertical, PeriSpace.hairline * 2)
                .background(Capsule().fill(Color.white))
                .overlay(Capsule().strokeBorder(PeriColor.blush200, lineWidth: PeriSpace.hairline))
                .frame(width: badgeWidth, height: PeriSpace.minControl, alignment: .center)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(badge)
                .accessibilityValue("day:\(day)")
                .accessibilityIdentifier(A11yID.trendsRuler)
                .offset(x: minX)
        }
        .allowsHitTesting(false)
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
                    style: StrokeStyle(lineWidth: PeriSpace.hairline, lineJoin: .round)
                )
            DownTriangle()
                .fill(PeriColor.ink)
        }
        .frame(width: PeriSpace.row, height: PeriSpace.row - PeriSpace.hairline)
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

/// One horizontal pan for a symptom card. A recognizer on each strip attaches to
/// the same SwiftUI host. This view does not hit-test, so a tap still reaches the
/// bar. The pan is on the window and starts only for a sideways move inside the plot.
private struct TrendsStripScrub: UIViewRepresentable {
    var plotMinX: CGFloat
    var onChange: (CGPoint) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(plotMinX: plotMinX, onChange: onChange)
    }

    func makeUIView(context: Context) -> Anchor {
        let view = Anchor()
        view.isUserInteractionEnabled = false
        view.isAccessibilityElement = false
        view.accessibilityElementsHidden = true
        view.backgroundColor = .clear
        view.coordinator = context.coordinator
        context.coordinator.board = view
        return view
    }

    func updateUIView(_ uiView: Anchor, context: Context) {
        context.coordinator.plotMinX = plotMinX
        context.coordinator.onChange = onChange
        context.coordinator.board = uiView
        uiView.coordinator = context.coordinator
        uiView.installIfNeeded()
    }

    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        var plotMinX: CGFloat
        var onChange: (CGPoint) -> Void
        weak var board: Anchor?

        init(plotMinX: CGFloat, onChange: @escaping (CGPoint) -> Void) {
            self.plotMinX = plotMinX
            self.onChange = onChange
        }

        @objc func panned(_ gesture: UIPanGestureRecognizer) {
            guard let board else { return }
            guard gesture.state == .began || gesture.state == .changed else { return }
            onChange(gesture.location(in: board))
        }

        func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
            guard let board, let window = board.window else { return false }
            let point = touch.location(in: board)
            guard board.bounds.contains(point), point.x >= plotMinX else { return false }
            guard let hit = window.hitTest(touch.location(in: window), with: nil) else { return false }
            if hit === board || hit.isDescendant(of: board) { return true }
            var host: UIView? = board.superview
            var steps = 0
            while let view = host, steps < 12, !(view is UIScrollView), view !== window {
                if hit === view || hit.isDescendant(of: view) { return true }
                host = view.superview
                steps += 1
            }
            return false
        }

        func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
            guard let pan = gestureRecognizer as? UIPanGestureRecognizer else { return false }
            let velocity = pan.velocity(in: pan.view)
            return TrendsStyle.claimsHorizontalScrub(dx: velocity.x, dy: velocity.y)
        }

        func gestureRecognizer(
            _ gestureRecognizer: UIGestureRecognizer,
            shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer
        ) -> Bool {
            true
        }
    }

    final class Anchor: UIView {
        weak var coordinator: Coordinator?
        private var pan: UIPanGestureRecognizer?

        override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
            nil
        }

        override func didMoveToWindow() {
            super.didMoveToWindow()
            if pan?.view !== window {
                detach()
            }
            installIfNeeded()
        }

        func installIfNeeded() {
            guard pan == nil, let window, let coordinator else { return }
            let next = UIPanGestureRecognizer(target: coordinator, action: #selector(Coordinator.panned(_:)))
            next.delegate = coordinator
            next.cancelsTouchesInView = false
            next.delaysTouchesBegan = false
            next.delaysTouchesEnded = false
            next.maximumNumberOfTouches = 1
            window.addGestureRecognizer(next)
            pan = next
        }

        func detach() {
            if let pan {
                pan.view?.removeGestureRecognizer(pan)
                self.pan = nil
            }
        }

        deinit {
            detach()
        }
    }
}
