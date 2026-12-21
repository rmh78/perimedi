import SwiftUI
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
    @State private var selection = TrendsDaySelection()
    @State private var cache = TrendsChartCacheBox()
    @State private var showTakenMedsAll = false

    var body: some View {
        let storedIds = TrendsSelectionStorage.parse(selectedStorage)
        let packed = cache.packed(for:
            TrendsChartCache.key(
                today: DateKeys.todayKey(),
                periods: store.periods,
                settings: store.settings,
                scores: store.symptomScores,
                changes: store.medicationChanges,
                directory: store.symptomDirectory,
                selectedIds: storedIds,
                cycleCount: TrendsSelectionStorage.cycleCount(from: cycleCountStorage)
            )
        ) {
            TrendsChartCache.pack(
                today: DateKeys.todayKey(),
                periods: store.periods,
                settings: store.settings,
                scores: store.symptomScores,
                changes: store.medicationChanges,
                directory: store.symptomDirectory,
                selectedIds: storedIds,
                cycleCount: TrendsSelectionStorage.cycleCount(from: cycleCountStorage)
            )
        }
        let result = packed.result
        ScrollView {
            VStack(alignment: .leading, spacing: PeriSpace.row) {
                switch result.kind {
                case .hidden, .needCycles:
                    borderedCard { emptyCopy("need-cycles", key: "trends.needCycles") }
                case .noScores:
                    borderedCard { emptyCopy("no-scores", key: "trends.noScores") }
                case .chart(let chart):
                    TrendsChartScreen(
                        chart: chart,
                        index: packed.index,
                        selection: selection,
                        showTakenMedsAll: $showTakenMedsAll
                    )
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
        .overlay {
            if showTakenMedsAll {
                TrendsTakenMedsSheetLayer(
                    chart: packed.chart,
                    selection: selection,
                    isPresented: $showTakenMedsAll
                )
            }
        }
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
}

private struct TrendsChartScreen: View {
    @EnvironmentObject private var app: AppModel
    @AppStorage(TrendsSelectionStorage.cycleCountKey) private var cycleCountStorage = ""
    var chart: SymptomTrendChart
    var index: TrendsChartIndex
    var selection: TrendsDaySelection
    @Binding var showTakenMedsAll: Bool

    var body: some View {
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
            TrendsTakenMedsCard(
                chart: chart,
                selection: selection,
                showAllCycles: $showTakenMedsAll
            )
            let shown = selection.shown(chartCount: chart.charts.count, maxDay: chart.maxCycleDay)
            let labelW = TrendsStyle.periodLabelWidth(spansYears: spansYears(chart.cycles))
            VStack(alignment: .leading, spacing: PeriSpace.pad) {
                ForEach(Array(chart.charts.enumerated()), id: \.element.id) { offset, symptom in
                    TrendsSymptomCard(
                        chart: chart,
                        index: index,
                        symptom: symptom,
                        exposeCycleLabels: offset == 0,
                        selection: selection
                    )
                }
            }
            .coordinateSpace(name: "trendsCards")
            .accessibilityIdentifier(A11yID.trendsPlot)
            .accessibilityElement(children: .contain)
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
            .overlay {
                GeometryReader { geo in
                    let lane = TrendsStyle.plotLane(
                        containerWidth: geo.size.width,
                        labelWidth: labelW,
                        inset: PeriSpace.row,
                        gap: TrendsStripMetrics.labelGap
                    )
                    let slot = lane.width / CGFloat(max(chart.maxCycleDay, 1))
                    TrendsChartScrub(
                        plotMinX: lane.minX,
                        slot: slot,
                        maxDay: chart.maxCycleDay
                    ) { day in
                        selection.scrub(to: day)
                    }
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
                }
                .allowsHitTesting(false)
                .accessibilityHidden(true)
            }
            .onChange(of: selectionScope(chart)) { _, _ in
                selection.reconcile(chartCount: chart.charts.count, maxDay: chart.maxCycleDay)
            }
            .frame(minHeight: PeriSpace.row, alignment: .topLeading)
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
                gap: TrendsStripMetrics.labelGap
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

    private func rulerBadge(day: Int, maxDay: Int, labelWidth: CGFloat) -> some View {
        let badge = dayBadgeCopy(day)
        let badgeWidth = PeriSpace.minControl * 2 + PeriSpace.pad
        return GeometryReader { geo in
            let lane = TrendsStyle.plotLane(
                containerWidth: geo.size.width,
                labelWidth: labelWidth,
                inset: PeriSpace.row,
                gap: TrendsStripMetrics.labelGap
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
        TrendsChangeTriangle()
    }

    private func selectionScope(_ chart: SymptomTrendChart) -> String {
        let ids = chart.charts.map(\.id).joined(separator: ",")
        let cycles = chart.cycles.map(\.start).joined(separator: ",")
        return "\(ids)|\(cycles)|\(chart.maxCycleDay)"
    }

    private func spansYears(_ cycles: [TrendCycle]) -> Bool {
        Set(cycles.map { String($0.start.prefix(4)) }).count > 1
    }
}

private struct TrendsSymptomCard: View {
    @EnvironmentObject private var app: AppModel
    var chart: SymptomTrendChart
    var index: TrendsChartIndex
    var symptom: SymptomDayChart
    var exposeCycleLabels: Bool
    var selection: TrendsDaySelection

    var body: some View {
        let shown = selection.shown(chartCount: chart.charts.count, maxDay: chart.maxCycleDay)
        let lines = shown.map {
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
                    TrendsStripBoard(
                        chart: chart,
                        index: index,
                        symptom: symptom,
                        exposeCycleLabels: exposeCycleLabels,
                        selection: selection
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
                readout(lines: lines)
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

    private func borderedCard<Content: View>(
        horizontal: CGFloat,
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

    @ViewBuilder
    private func readout(lines: [TrendsDayLine]) -> some View {
        if !lines.isEmpty {
            let marks = lines.flatMap(\.marks)
            Text(lines.map { lineCopy($0) }.joined(separator: "\n"))
                .font(.caption)
                .foregroundStyle(PeriColor.inkSoft)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier(A11yID.trendsDetail(symptom.id))
                .accessibilityValue(lines.map { lineValue($0) }.joined(separator: "\n"))
            if !marks.isEmpty {
                tickCopy(marks)
            }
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
            .accessibilityIdentifier(A11yID.trendsTickCopy(symptom.id))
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
}

private struct TrendsStripBoard: View {
    @EnvironmentObject private var app: AppModel
    var chart: SymptomTrendChart
    var index: TrendsChartIndex
    var symptom: SymptomDayChart
    var exposeCycleLabels: Bool
    var selection: TrendsDaySelection

    var body: some View {
        let spansYears = Set(chart.cycles.map { String($0.start.prefix(4)) }).count > 1
        let labelW = TrendsStyle.periodLabelWidth(spansYears: spansYears)
        let newestFirst = Array(chart.cycles.reversed())
        let shown = selection.shown(chartCount: chart.charts.count, maxDay: chart.maxCycleDay)
        return GeometryReader { geo in
            let lane = TrendsStyle.plotLane(
                containerWidth: geo.size.width,
                labelWidth: labelW,
                inset: 0,
                gap: TrendsStripMetrics.labelGap
            )
            let plotW = lane.width
            let slot = plotW / CGFloat(max(chart.maxCycleDay, 1))
            VStack(alignment: .leading, spacing: TrendsStripMetrics.gap) {
                ForEach(Array(newestFirst.enumerated()), id: \.element.start) { age, cycle in
                    stripRow(
                        cycle: cycle,
                        age: age,
                        spansYears: spansYears,
                        labelW: labelW,
                        plotW: plotW,
                        slot: slot,
                        selectedDay: shown
                    )
                }
                dayTicks(
                    maxDay: chart.maxCycleDay,
                    labelW: labelW,
                    plotW: plotW,
                    slot: slot,
                    selectedDay: shown
                )
            }
        }
        .frame(height: boardHeight(chart.cycles.count))
        .accessibilityElement(children: .contain)
    }

    private func boardHeight(_ cycles: Int) -> CGFloat {
        let rows = CGFloat(max(cycles, 0))
        return rows * TrendsStripMetrics.height + rows * TrendsStripMetrics.gap + TrendsStripMetrics.tickRow
    }

    private func stripRow(
        cycle: TrendCycle,
        age: Int,
        spansYears: Bool,
        labelW: CGFloat,
        plotW: CGFloat,
        slot: CGFloat,
        selectedDay: Int?
    ) -> some View {
        HStack(alignment: .bottom, spacing: TrendsStripMetrics.labelGap) {
            periodTitle(cycle.start, spansYears: spansYears, age: age, exposeId: exposeCycleLabels)
                .frame(width: labelW, height: TrendsStripMetrics.height, alignment: .bottomTrailing)
            stripPlot(
                cycle: cycle,
                age: age,
                plotW: plotW,
                slot: slot,
                selectedDay: selectedDay
            )
            .frame(width: plotW, height: TrendsStripMetrics.height)
        }
        .accessibilityElement(children: .contain)
    }

    private func stripPlot(
        cycle: TrendCycle,
        age: Int,
        plotW: CGFloat,
        slot: CGFloat,
        selectedDay: Int?
    ) -> some View {
        let strip = index.strip(symptomId: symptom.id, cycleStart: cycle.start)
        return ZStack(alignment: .topLeading) {
            TrendsStripBars(
                strip: strip,
                cycle: cycle,
                age: age,
                slot: slot,
                maxDay: chart.maxCycleDay,
                selectedDay: selectedDay
            )
            TrendsStripHits(
                symptom: symptom,
                cycle: cycle,
                strip: strip,
                slot: slot,
                maxDay: chart.maxCycleDay,
                selection: selection
            )
            if let selectedDay {
                TrendsStripOutlines(
                    strip: strip,
                    day: selectedDay,
                    slot: slot
                )
            }
        }
        .frame(width: plotW, height: TrendsStripMetrics.height, alignment: .topLeading)
        .accessibilityElement(children: .contain)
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
                        x: labelW + TrendsStripMetrics.labelGap + slot * (CGFloat(day) - 0.5),
                        y: TrendsStripMetrics.tickRow / 2
                    )
                    .allowsHitTesting(false)
            }
        }
        .frame(width: labelW + TrendsStripMetrics.labelGap + plotW, height: TrendsStripMetrics.tickRow, alignment: .topLeading)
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
        let locale = app.locale.language.locale
        let label = spansYears ? DateCopy.day(start, locale: locale) : DateCopy.shortDay(start, locale: locale)
        let title = Text(label)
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
}

private struct TrendsStripBars: View {
    var strip: TrendsStripIndex
    var cycle: TrendCycle
    var age: Int
    var slot: CGFloat
    var maxDay: Int
    var selectedDay: Int?

    var body: some View {
        let days = max(maxDay, 1)
        Canvas { context, size in
            let baselineWidth = slot * CGFloat(min(cycle.dayCount, days))
            let baseline = Path(
                CGRect(
                    x: 0,
                    y: size.height - PeriSpace.hairline,
                    width: baselineWidth,
                    height: PeriSpace.hairline
                )
            )
            context.fill(baseline, with: .color(PeriColor.blush200))
            let width = TrendsStyle.barWidth(slot: slot)
            for day in 1...days {
                guard let point = strip.points[day] else { continue }
                let height = TrendsStyle.barHeight(severity: point.severity)
                let x = slot * CGFloat(day - 1) + (slot - width) / 2
                let y = size.height - PeriSpace.hairline - height
                let rect = CGRect(x: x, y: y, width: width, height: height)
                let path = Path(roundedRect: rect, cornerRadius: TrendsStripMetrics.barCorner, style: .continuous)
                let opacity = TrendsStyle.barOpacity(age: age, day: day, selectedDay: selectedDay)
                context.fill(path, with: .color(TrendsStyle.barColor.opacity(opacity)))
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

private struct TrendsStripHits: View, Equatable {
    @EnvironmentObject private var app: AppModel
    var symptom: SymptomDayChart
    var cycle: TrendCycle
    var strip: TrendsStripIndex
    var slot: CGFloat
    var maxDay: Int
    var selection: TrendsDaySelection

    static func == (lhs: TrendsStripHits, rhs: TrendsStripHits) -> Bool {
        lhs.symptom == rhs.symptom
            && lhs.cycle == rhs.cycle
            && lhs.strip == rhs.strip
            && lhs.slot == rhs.slot
            && lhs.maxDay == rhs.maxDay
            && lhs.selection === rhs.selection
    }

    var body: some View {
        let days = max(maxDay, 1)
        HStack(spacing: 0) {
            ForEach(1...days, id: \.self) { day in
                dayHit(day)
            }
        }
    }

    @ViewBuilder
    private func dayHit(_ day: Int) -> some View {
        let point = strip.points[day]
        let marks = strip.marks[day] ?? []
        ZStack(alignment: .bottom) {
            if let point {
                dayButton(day: day, severity: point.severity)
            } else if !marks.isEmpty {
                ForEach(Array(marks.enumerated()), id: \.element.id) { offset, mark in
                    changeButton(mark: mark, fullHeight: true, stack: offset)
                }
            } else {
                Color.clear
                    .contentShape(Rectangle())
                    .onTapGesture { selection.clear() }
                    .accessibilityHidden(true)
            }
        }
        .frame(width: slot, height: TrendsStripMetrics.height, alignment: .bottom)
        .overlay(alignment: .top) {
            if point != nil {
                ForEach(Array(marks.enumerated()), id: \.element.id) { offset, mark in
                    changeButton(mark: mark, fullHeight: false, stack: offset)
                }
            }
        }
    }

    private func dayButton(day: Int, severity: Int) -> some View {
        Button {
            selection.tap(day)
        } label: {
            Color.clear
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .contentShape(Rectangle())
        }
        .buttonStyle(PlotPointButtonStyle())
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .accessibilityLabel(app.symptomTitle(symptom.id))
        .accessibilityIdentifier(A11yID.trendsDot(symptom.id, cycle.start, day))
        .accessibilityValue("day:\(day),strength:\(severity)")
    }

    private func changeButton(mark: SymptomChangeMark, fullHeight: Bool, stack: Int) -> some View {
        Button {
            selection.tap(mark.cycleDay)
        } label: {
            VStack(spacing: 0) {
                TrendsChangeTriangle()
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
}

private struct TrendsStripOutlines: View {
    var strip: TrendsStripIndex
    var day: Int
    var slot: CGFloat

    var body: some View {
        let scored = strip.points[day] != nil
        let changed = !(strip.marks[day] ?? []).isEmpty
        HStack(spacing: 0) {
            ForEach(1...max(day, 1), id: \.self) { column in
                ZStack(alignment: .bottom) {
                    if column == day, let point = strip.points[day], TrendsStyle.outlinesScore(day: day, selectedDay: day, hasScore: true) {
                        barStroke(severity: point.severity)
                    } else if column == day, TrendsStyle.outlinesChangeColumn(day: day, selectedDay: day, hasScore: scored, hasChange: changed) {
                        emptyDayOutline()
                    }
                }
                .frame(width: slot, height: TrendsStripMetrics.height, alignment: .bottom)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func barStroke(severity: Int) -> some View {
        RoundedRectangle(cornerRadius: TrendsStripMetrics.barCorner, style: .continuous)
            .strokeBorder(PeriColor.ink, lineWidth: TrendsStripMetrics.selectionStroke)
            .frame(width: TrendsStyle.barWidth(slot: slot), height: TrendsStyle.barHeight(severity: severity))
            .padding(.bottom, PeriSpace.hairline)
    }

    private func emptyDayOutline() -> some View {
        RoundedRectangle(cornerRadius: TrendsStripMetrics.barCorner, style: .continuous)
            .strokeBorder(PeriColor.ink.opacity(0.35), lineWidth: PeriSpace.hairline)
            .padding(PeriSpace.hairline)
    }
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

private struct TrendsChangeTriangle: View {
    var body: some View {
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
