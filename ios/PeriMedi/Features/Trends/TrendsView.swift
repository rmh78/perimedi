import SwiftUI
import PeriMediDomain
import PeriDesign

struct TrendsView: View {
    @EnvironmentObject private var app: AppModel
    @EnvironmentObject private var store: Store
    @AppStorage(TrendsSelectionStorage.selectedKey) private var selectedStorage = ""
    @AppStorage(TrendsSelectionStorage.cycleCountKey) private var cycleCountStorage = ""
    @State private var selected: SelectedPoint?
    @State private var selectedMark: SelectedMark?

    private struct SelectedPoint: Equatable {
        var symptomId: String
        var cycleStart: String
        var day: Int
    }

    private struct SelectedMark: Equatable {
        var symptomId: String
        var changeId: String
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
            legend(chart)
            markKey()
            VStack(alignment: .leading, spacing: PeriSpace.pad) {
                if chart.charts.isEmpty {
                    plot(chart, symptom: nil, namesAxis: true)
                } else {
                    ForEach(Array(chart.charts.enumerated()), id: \.element.id) { index, symptom in
                        symptomChart(chart, symptom: symptom, namesAxis: index == 0)
                    }
                }
            }
            .accessibilityIdentifier(A11yID.trendsPlot)
            .accessibilityElement(children: .contain)
        }
    }

    private func symptomChart(
        _ chart: SymptomTrendChart,
        symptom: SymptomDayChart,
        namesAxis: Bool
    ) -> some View {
        VStack(alignment: .leading, spacing: PeriSpace.row) {
            Text(app.symptomTitle(symptom.id))
                .font(.caption.weight(.semibold))
                .foregroundStyle(PeriColor.ink)
                .accessibilityIdentifier(A11yID.trendsSeries(symptom.id))
                .accessibilityValue("on")
            plot(chart, symptom: symptom, namesAxis: namesAxis)
            if let selected, selected.symptomId == symptom.id, let point = point(selected, in: chart) {
                detail(selected, point: point, chart: chart)
            }
            if let selectedMark, selectedMark.symptomId == symptom.id, let found = mark(selectedMark, in: chart) {
                tickCopy(found)
            }
        }
        .accessibilityElement(children: .contain)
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

    private func legend(_ chart: SymptomTrendChart) -> some View {
        WrappingHStack(spacing: PeriSpace.row, lineSpacing: PeriSpace.row) {
            ForEach(chart.cycles, id: \.start) { cycle in
                let color = seriesColor(cycle.colorIndex)
                HStack(spacing: PeriSpace.row) {
                    seriesGlyph(cycle.colorIndex, color: color, side: 8)
                    Text(legendDay(cycle.start, cycles: chart.cycles))
                        .font(.caption)
                        .foregroundStyle(PeriColor.ink)
                }
                .accessibilityElement(children: .combine)
            }
        }
    }

    private func plot(
        _ chart: SymptomTrendChart,
        symptom: SymptomDayChart?,
        namesAxis: Bool
    ) -> some View {
        let layout = PlotLayout(rows: distinctLaneRows(symptom))
        return GeometryReader { geo in
            let plot = CGRect(
                x: 0,
                y: layout.plotTop,
                width: max(PeriSpace.row, geo.size.width - layout.yAxisW),
                height: layout.plotHeight
            )
            HStack(alignment: .top, spacing: 0) {
                yAxis(plot: plot, namesAxis: namesAxis)
                    .frame(width: layout.yAxisW, height: geo.size.height)
                plotBoard(chart, symptom: symptom, plot: plot, layout: layout)
                    .frame(width: plot.width, height: geo.size.height)
            }
        }
        .frame(height: layout.height)
        .accessibilityElement(children: .contain)
    }

    private func yAxis(plot: CGRect, namesAxis: Bool) -> some View {
        ZStack {
            Text(app.t("trends.axis"))
                .font(.caption2)
                .foregroundStyle(PeriColor.inkSoft)
                .fixedSize()
                .rotationEffect(.degrees(-90))
                .frame(width: PeriSpace.pad, height: plot.height)
                .position(x: PeriSpace.row, y: plot.midY)
                .accessibilityValue("strength")
                .modifier(NamedAxis(on: namesAxis))
            ForEach(1...4, id: \.self) { value in
                Text("\(value)")
                    .font(.caption2)
                    .foregroundStyle(PeriColor.inkMuted)
                    .position(x: PeriSpace.minControl - PeriSpace.row, y: yPos(value, plot: plot))
            }
        }
    }

    /// The shared axis name is one element. Later charts repeat the word without a second identifier.
    private struct NamedAxis: ViewModifier {
        var on: Bool

        func body(content: Content) -> some View {
            if on {
                content.accessibilityIdentifier(A11yID.trendsAxis)
            } else {
                content
            }
        }
    }

    private func plotBoard(
        _ chart: SymptomTrendChart,
        symptom: SymptomDayChart?,
        plot: CGRect,
        layout: PlotLayout
    ) -> some View {
        ZStack(alignment: .topLeading) {
            Canvas { ctx, _ in
                drawAxes(ctx, plot: plot)
                guard let symptom else { return }
                for curve in symptom.curves {
                    guard let cycle = chart.cycles.first(where: { $0.start == curve.cycleStart }) else { continue }
                    let color = seriesColor(cycle.colorIndex)
                    for segment in lineSegments(curve.points) {
                        var path = Path()
                        for (index, point) in segment.enumerated() {
                            let spot = CGPoint(
                                x: xPos(point.cycleDay, maxDay: chart.maxCycleDay, plot: plot),
                                y: yPos(point.severity, plot: plot)
                            )
                            if index == 0 {
                                path.move(to: spot)
                            } else {
                                path.addLine(to: spot)
                            }
                        }
                        ctx.stroke(
                            path,
                            with: .color(color),
                            style: StrokeStyle(
                                lineWidth: 2,
                                lineCap: .round,
                                lineJoin: .round,
                                dash: TrendsStyle.dash(for: cycle.colorIndex)
                            )
                        )
                    }
                }
            }
            if let symptom {
                ForEach(symptom.curves, id: \.cycleStart) { curve in
                    let colorIndex = chart.cycles.first { $0.start == curve.cycleStart }?.colorIndex ?? 0
                    let color = seriesColor(colorIndex)
                    ForEach(curve.points, id: \.cycleDay) { point in
                        scoreDot(
                            symptom: symptom,
                            curve: curve,
                            point: point,
                            colorIndex: colorIndex,
                            color: color,
                            plot: plot,
                            maxDay: chart.maxCycleDay
                        )
                    }
                }
                ForEach(Array(symptom.marks.enumerated()), id: \.element.id) { index, mark in
                    let colorIndex = chart.cycles.first { $0.start == mark.cycleStart }?.colorIndex ?? 0
                    changeMark(
                        symptom: symptom,
                        mark: mark,
                        stack: stackIndex(index, in: symptom.marks),
                        color: seriesColor(colorIndex),
                        plot: plot,
                        layout: layout,
                        maxDay: chart.maxCycleDay
                    )
                }
            }
            ForEach(xLabels(chart.maxCycleDay), id: \.self) { day in
                Text("\(day)")
                    .font(.caption2)
                    .foregroundStyle(PeriColor.inkMuted)
                    .position(
                        x: xPos(day, maxDay: chart.maxCycleDay, plot: plot),
                        y: layout.dayLabelY(plot: plot)
                    )
                    .allowsHitTesting(false)
            }
        }
        .background {
            Color.clear
                .contentShape(Rectangle())
                .onTapGesture {
                    selected = nil
                    selectedMark = nil
                }
        }
    }

    private func scoreDot(
        symptom: SymptomDayChart,
        curve: SymptomCycleCurve,
        point: SymptomCyclePoint,
        colorIndex: Int,
        color: Color,
        plot: CGRect,
        maxDay: Int
    ) -> some View {
        let choice = SelectedPoint(symptomId: symptom.id, cycleStart: curve.cycleStart, day: point.cycleDay)
        let on = selected == choice
        let side = hitSide(maxDay: maxDay, plot: plot)
        return Button {
            selectPoint(choice, in: symptom)
        } label: {
            ZStack {
                if on {
                    Circle()
                        .stroke(PeriColor.ink, lineWidth: 3)
                        .frame(width: 22, height: 22)
                    Circle()
                        .stroke(Color.white, lineWidth: 2)
                        .frame(width: 16, height: 16)
                }
                seriesGlyph(colorIndex, color: color, side: 8)
            }
            .frame(width: side, height: side)
            .contentShape(Rectangle())
        }
        .buttonStyle(PlotPointButtonStyle())
        .offset(
            x: xPos(point.cycleDay, maxDay: maxDay, plot: plot) - side / 2,
            y: yPos(point.severity, plot: plot) - side / 2
        )
        .accessibilityLabel(app.symptomTitle(symptom.id))
        .accessibilityIdentifier(A11yID.trendsDot(symptom.id, curve.cycleStart, point.cycleDay))
        .accessibilityValue("day:\(point.cycleDay),strength:\(point.severity)")
    }

    private func changeMark(
        symptom: SymptomDayChart,
        mark: SymptomChangeMark,
        stack: Int,
        color: Color,
        plot: CGRect,
        layout: PlotLayout,
        maxDay: Int
    ) -> some View {
        let choice = SelectedMark(symptomId: symptom.id, changeId: mark.id)
        let on = selectedMark == choice
        let side = hitSide(maxDay: maxDay, plot: plot)
        let y: CGFloat
        switch mark.placement {
        case .onCurve(let severity):
            y = yPos(severity, plot: plot)
        case .distinct:
            y = layout.markCenterY(stack: stack, plot: plot)
        }
        return Button {
            selectedMark = choice
            selected = nil
        } label: {
            ZStack {
                if on {
                    Circle()
                        .stroke(PeriColor.ink, lineWidth: 3)
                        .frame(width: 26, height: 26)
                    Circle()
                        .stroke(Color.white, lineWidth: 2)
                        .frame(width: 18, height: 18)
                }
                cycleMark(color)
            }
            .frame(width: side, height: side)
            .contentShape(Rectangle())
        }
        .buttonStyle(PlotPointButtonStyle())
        .offset(
            x: xPos(mark.cycleDay, maxDay: maxDay, plot: plot) - side / 2,
            y: y - side / 2
        )
        .zIndex(1)
        .accessibilityLabel(mark.nameSnapshot)
        .accessibilityIdentifier(A11yID.trendsTick(symptom.id, mark.id))
        .accessibilityValue("\(mark.nameSnapshot):\(mark.newValue)")
    }

    private func selectPoint(_ candidate: SelectedPoint, in symptom: SymptomDayChart) {
        guard let point = symptom.curves
            .first(where: { $0.cycleStart == candidate.cycleStart })?
            .points.first(where: { $0.cycleDay == candidate.day })
        else {
            selected = candidate
            selectedMark = nil
            return
        }
        var group: [SelectedPoint] = []
        for curve in symptom.curves {
            for other in curve.points where other.cycleDay == point.cycleDay && other.severity == point.severity {
                group.append(SelectedPoint(symptomId: symptom.id, cycleStart: curve.cycleStart, day: other.cycleDay))
            }
        }
        if let selected, let index = group.firstIndex(of: selected), group.count > 1 {
            self.selected = group[(index + 1) % group.count]
        } else {
            selected = candidate
        }
        selectedMark = nil
    }

    private func detail(_ selected: SelectedPoint, point: SymptomCyclePoint, chart: SymptomTrendChart) -> some View {
        let name = app.symptomTitle(selected.symptomId)
        let colorIndex = chart.cycles.first { $0.start == selected.cycleStart }?.colorIndex ?? 0
        let text = app.t("trends.detail", [
            "name": name,
            "start": DateCopy.day(selected.cycleStart, locale: app.locale.language.locale),
            "day": "\(point.cycleDay)",
            "strength": "\(point.severity)",
        ])
        return HStack(alignment: .center, spacing: PeriSpace.row) {
            seriesGlyph(colorIndex, color: seriesColor(colorIndex), side: 8)
            Text(text)
                .font(.caption)
                .foregroundStyle(PeriColor.inkSoft)
                .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(text)
        .accessibilityIdentifier(A11yID.trendsDetail)
        .accessibilityAddTraits(.isStaticText)
        .accessibilityValue(
            "id:\(selected.symptomId),start:\(selected.cycleStart),day:\(point.cycleDay),strength:\(point.severity)"
        )
    }

    private func tickCopy(_ mark: SymptomChangeMark) -> some View {
        let key = mark.field == .dose ? "trends.tick.dose" : "trends.tick.schedule"
        let text = app.t(key, [
            "name": mark.nameSnapshot,
            "value": DoseUnitCopy.display(mark.newValue, languageCode: app.locale.language.rawValue),
            "date": DateCopy.shortDay(mark.effectiveDate, locale: app.locale.language.locale),
        ])
        return Text(text)
            .font(.caption)
            .foregroundStyle(PeriColor.inkMuted)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityIdentifier(A11yID.trendsTickCopy)
            .accessibilityValue("\(mark.nameSnapshot):\(mark.newValue)")
    }

    private func point(_ selected: SelectedPoint, in chart: SymptomTrendChart) -> SymptomCyclePoint? {
        chart.charts.first { $0.id == selected.symptomId }?
            .curves.first { $0.cycleStart == selected.cycleStart }?
            .points.first { $0.cycleDay == selected.day }
    }

    private func mark(_ selected: SelectedMark, in chart: SymptomTrendChart) -> SymptomChangeMark? {
        chart.charts.first { $0.id == selected.symptomId }?
            .marks.first { $0.id == selected.changeId }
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

    /// Strength 1–4 stay in the plot. Gap marks use a lane under that scale.
    private struct PlotLayout {
        var rows: Int

        var yAxisW: CGFloat { PeriSpace.minControl }
        var plotTop: CGFloat { PeriSpace.row }
        var plotHeight: CGFloat { 112 }

        var laneHeight: CGFloat {
            rows == 0 ? 0 : CGFloat(rows) * PeriSpace.pad
        }

        var height: CGFloat {
            plotTop + plotHeight + PeriSpace.row + laneHeight + PeriSpace.pad + PeriSpace.pad
        }

        func markCenterY(stack: Int, plot: CGRect) -> CGFloat {
            plot.maxY + PeriSpace.row + (CGFloat(stack) + 0.5) * PeriSpace.pad
        }

        func dayLabelY(plot: CGRect) -> CGFloat {
            plot.maxY + PeriSpace.row + laneHeight + PeriSpace.pad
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

    /// Daily points sit a few points apart inside the page scroll view. A plain
    /// button that small loses the tap to scrolling. This style claims the tap.
    private struct PlotPointButtonStyle: PrimitiveButtonStyle {
        func makeBody(configuration: Configuration) -> some View {
            configuration.label
                .contentShape(Rectangle())
                .highPriorityGesture(TapGesture().onEnded { configuration.trigger() })
        }
    }

    /// The drawn dot stays small. The tap target grows toward 44 pt until it would cover the next day.
    private func hitSide(maxDay: Int, plot: CGRect) -> CGFloat {
        let widest: CGFloat = 44
        guard maxDay > 1 else { return widest }
        let slot = plot.width / CGFloat(maxDay - 1)
        return min(widest, slot)
    }

    /// The legend names the point shape. A square or diamond separates a later group of four from the circles.
    @ViewBuilder
    private func seriesGlyph(_ index: Int, color: Color, side: CGFloat) -> some View {
        switch TrendsStyle.shape(for: index) {
        case .circle:
            Circle()
                .fill(color)
                .frame(width: side, height: side)
        case .square:
            RoundedRectangle(cornerRadius: PeriSpace.hairline, style: .continuous)
                .fill(color)
                .frame(width: side, height: side)
        case .diamond:
            Rectangle()
                .fill(color)
                .frame(width: side * 0.7, height: side * 0.7)
                .rotationEffect(.degrees(45))
                .frame(width: side, height: side)
        }
    }

    private func legendDay(_ start: String, cycles: [TrendCycle]) -> String {
        let locale = app.locale.language.locale
        let years = Set(cycles.map { String($0.start.prefix(4)) })
        if years.count > 1 {
            return DateCopy.day(start, locale: locale)
        }
        return DateCopy.shortDay(start, locale: locale)
    }

    private func seriesColor(_ index: Int) -> Color {
        let colors = TrendsStyle.seriesColors
        guard !colors.isEmpty else { return PeriColor.symptom }
        return colors[index % colors.count]
    }

    private func xPos(_ day: Int, maxDay: Int, plot: CGRect) -> CGFloat {
        if maxDay <= 1 { return plot.minX }
        let t = CGFloat(day - 1) / CGFloat(max(maxDay - 1, 1))
        return plot.minX + t * plot.width
    }

    private func yPos(_ severity: Int, plot: CGRect) -> CGFloat {
        let clamped = min(4, max(1, severity))
        let t = CGFloat(clamped - 1) / 3
        return plot.maxY - t * plot.height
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

    private func lineSegments(_ points: [SymptomCyclePoint]) -> [[SymptomCyclePoint]] {
        let sorted = points.sorted { $0.cycleDay < $1.cycleDay }
        var out: [[SymptomCyclePoint]] = []
        var current: [SymptomCyclePoint] = []
        for point in sorted {
            if let last = current.last, point.cycleDay != last.cycleDay + 1 {
                if current.count >= 2 { out.append(current) }
                current = []
            }
            current.append(point)
        }
        if current.count >= 2 { out.append(current) }
        return out
    }

    private func markKey() -> some View {
        let title = app.t("trends.markKey")
        return HStack(spacing: PeriSpace.row) {
            cycleMark(PeriColor.ink)
            Text(title)
                .font(.caption)
                .foregroundStyle(PeriColor.ink)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title)
        .accessibilityIdentifier(A11yID.trendsMarkKey)
    }

    /// A change mark uses its cycle color. Ink and white edges keep it readable on that curve and on the page.
    private func cycleMark(_ color: Color) -> some View {
        ZStack {
            DownTriangle()
                .stroke(Color.white, style: StrokeStyle(lineWidth: 3, lineJoin: .round))
            DownTriangle()
                .fill(color)
            DownTriangle()
                .stroke(PeriColor.ink, style: StrokeStyle(lineWidth: PeriSpace.hairline, lineJoin: .round))
        }
        .frame(width: 11, height: 10)
    }

    private func distinctLaneRows(_ symptom: SymptomDayChart?) -> Int {
        guard let symptom else { return 0 }
        var counts: [Int: Int] = [:]
        for mark in symptom.marks {
            guard case .distinct = mark.placement else { continue }
            counts[mark.cycleDay, default: 0] += 1
        }
        return counts.values.max() ?? 0
    }

    private func stackIndex(_ index: Int, in marks: [SymptomChangeMark]) -> Int {
        let mark = marks[index]
        guard case .distinct = mark.placement else { return 0 }
        return marks.prefix(index).filter { earlier in
            earlier.cycleDay == mark.cycleDay && earlier.placement == .distinct
        }.count
    }

    private func drawAxes(_ ctx: GraphicsContext, plot: CGRect) {
        var grid = Path()
        for severity in 1...4 {
            let y = yPos(severity, plot: plot)
            grid.move(to: CGPoint(x: plot.minX, y: y))
            grid.addLine(to: CGPoint(x: plot.maxX, y: y))
        }
        ctx.stroke(grid, with: .color(PeriColor.inkMuted.opacity(0.2)), lineWidth: PeriSpace.hairline)
        var axis = Path()
        axis.move(to: CGPoint(x: plot.minX, y: plot.minY))
        axis.addLine(to: CGPoint(x: plot.minX, y: plot.maxY))
        axis.addLine(to: CGPoint(x: plot.maxX, y: plot.maxY))
        ctx.stroke(axis, with: .color(PeriColor.inkMuted.opacity(0.45)), lineWidth: PeriSpace.hairline)
    }
}
