import SwiftUI
import PeriMediDomain
import PeriDesign

struct TrendsDoseIndex: Equatable {
    var strips: [String: TrendsDoseStripIndex]
}

struct TrendsDoseStripIndex: Equatable {
    var points: [Int: DoseCyclePoint]
    var marks: [Int: [SymptomChangeMark]]
}

enum TrendsDoseCache {
    static func build(_ charts: [DoseMedChart]) -> [String: TrendsDoseIndex] {
        var out: [String: TrendsDoseIndex] = [:]
        for chart in charts {
            var strips: [String: TrendsDoseStripIndex] = [:]
            for strip in chart.strips {
                var points: [Int: DoseCyclePoint] = [:]
                for point in strip.points {
                    points[point.cycleDay] = point
                }
                strips[strip.cycleStart] = TrendsDoseStripIndex(points: points, marks: [:])
            }
            for mark in chart.marks {
                var strip = strips[mark.cycleStart] ?? TrendsDoseStripIndex(points: [:], marks: [:])
                var dayMarks = strip.marks[mark.cycleDay] ?? []
                dayMarks.append(mark)
                strip.marks[mark.cycleDay] = dayMarks
                strips[mark.cycleStart] = strip
            }
            out[chart.medicationId] = TrendsDoseIndex(strips: strips)
        }
        return out
    }

    static func strip(
        _ index: [String: TrendsDoseIndex],
        medicationId: String,
        cycleStart: String
    ) -> TrendsDoseStripIndex {
        index[medicationId]?.strips[cycleStart] ?? TrendsDoseStripIndex(points: [:], marks: [:])
    }
}

struct TrendsDoseCard: View {
    @EnvironmentObject private var app: AppModel
    var chart: SymptomTrendChart
    var dose: DoseMedChart
    var index: [String: TrendsDoseIndex]
    var exposeCycleLabels: Bool
    var selection: TrendsDaySelection
    var cardCount: Int

    var body: some View {
        borderedCard {
            VStack(alignment: .leading, spacing: PeriSpace.row) {
                HStack(alignment: .firstTextBaseline, spacing: PeriSpace.row) {
                    Text(dose.name)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(PeriColor.ink)
                        .accessibilityIdentifier(A11yID.trendsDose(dose.medicationId))
                        .accessibilityValue("on")
                    Text(scaleCopy)
                        .font(.caption)
                        .foregroundStyle(PeriColor.inkSoft)
                        .accessibilityIdentifier(A11yID.trendsDoseScale(dose.medicationId))
                }
                if dose.hasLoggedDose {
                    TrendsDoseStripBoard(
                        chart: chart,
                        dose: dose,
                        index: index,
                        exposeCycleLabels: exposeCycleLabels,
                        selection: selection,
                        cardCount: cardCount
                    )
                } else {
                    Text(app.t("trends.doseEmpty"))
                        .font(.caption)
                        .foregroundStyle(PeriColor.inkSoft)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier(A11yID.trendsDoseEmpty(dose.medicationId))
                }
            }
            .accessibilityElement(children: .contain)
        }
        .background {
            GeometryReader { geo in
                let frame = geo.frame(in: .named("trendsCards"))
                Color.clear.preference(
                    key: TrendsRulerLayoutKey.self,
                    value: [
                        "dose.\(dose.medicationId)": TrendsRulerPiece(
                            minY: frame.minY,
                            maxY: frame.maxY
                        ),
                    ]
                )
            }
        }
    }

    private var scaleCopy: String {
        DoseTrendLogic.scaleLabel(
            unit: dose.scaleUnit,
            min: dose.scaleMin,
            max: dose.scaleMax,
            languageCode: app.locale.language.rawValue
        )
    }

    private func borderedCard<Content: View>(
        @ViewBuilder content: () -> Content
    ) -> some View {
        content()
            .padding(.horizontal, PeriSpace.row)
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

private struct TrendsDoseStripBoard: View {
    var chart: SymptomTrendChart
    var dose: DoseMedChart
    var index: [String: TrendsDoseIndex]
    var exposeCycleLabels: Bool
    var selection: TrendsDaySelection
    var cardCount: Int

    var body: some View {
        TrendsStripChrome(
            chart: chart,
            exposeCycleLabels: exposeCycleLabels,
            selection: selection,
            cardCount: cardCount
        ) { cycle, age, plotW, slot, selectedDay in
            stripPlot(
                cycle: cycle,
                age: age,
                plotW: plotW,
                slot: slot,
                selectedDay: selectedDay
            )
        }
    }

    private func stripPlot(
        cycle: TrendCycle,
        age: Int,
        plotW: CGFloat,
        slot: CGFloat,
        selectedDay: Int?
    ) -> some View {
        let strip = TrendsDoseCache.strip(index, medicationId: dose.medicationId, cycleStart: cycle.start)
        return ZStack(alignment: .topLeading) {
            TrendsDoseStripBars(
                strip: strip,
                cycle: cycle,
                age: age,
                slot: slot,
                maxDay: chart.maxCycleDay,
                selectedDay: selectedDay,
                scaleMax: dose.scaleMax,
                color: Color(hex: dose.color)
            )
            TrendsDoseStripHits(
                dose: dose,
                cycle: cycle,
                strip: strip,
                slot: slot,
                maxDay: chart.maxCycleDay,
                selection: selection
            )
        }
        .frame(width: plotW, height: TrendsStripMetrics.height, alignment: .topLeading)
        .accessibilityElement(children: .contain)
    }
}

private struct TrendsDoseStripBars: View {
    var strip: TrendsDoseStripIndex
    var cycle: TrendCycle
    var age: Int
    var slot: CGFloat
    var maxDay: Int
    var selectedDay: Int?
    var scaleMax: Double
    var color: Color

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
                let x = slot * CGFloat(day - 1) + (slot - width) / 2
                switch point.kind {
                case .amount(let value):
                    let height = TrendsStyle.doseBarHeight(amount: value, scaleMax: scaleMax)
                    let y = size.height - PeriSpace.hairline - height
                    let rect = CGRect(x: x, y: y, width: width, height: height)
                    let path = Path(roundedRect: rect, cornerRadius: TrendsStripMetrics.barCorner, style: .continuous)
                    let opacity = TrendsStyle.barOpacity(age: age, day: day, selectedDay: selectedDay) * 0.72
                    context.fill(path, with: .color(color.opacity(opacity)))
                case .unreadable:
                    let mark = PeriSpace.row
                    let y = size.height - PeriSpace.hairline - mark
                    let rect = CGRect(x: x + (width - mark) / 2, y: y, width: mark, height: mark)
                    context.fill(Path(ellipseIn: rect), with: .color(PeriColor.inkMuted.opacity(0.7)))
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

private struct TrendsDoseStripHits: View {
    @EnvironmentObject private var app: AppModel
    var dose: DoseMedChart
    var cycle: TrendCycle
    var strip: TrendsDoseStripIndex
    var slot: CGFloat
    var maxDay: Int
    var selection: TrendsDaySelection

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
                dayButton(day: day, point: point)
            } else if !marks.isEmpty {
                ForEach(Array(marks.enumerated()), id: \.element.id) { offset, mark in
                    changeButton(mark: mark, fullHeight: true, stack: offset)
                }
            } else {
                Color.clear
                    .contentShape(Rectangle())
                    .onTapGesture { selection.clear() }
                    .accessibilityLabel(dose.name)
                    .accessibilityHint(app.t("trends.doseNone"))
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

    private func dayButton(day: Int, point: DoseCyclePoint) -> some View {
        Button {
            selection.tap(day)
        } label: {
            Color.clear
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .contentShape(Rectangle())
        }
        .buttonStyle(PlotPointButtonStyle())
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .accessibilityLabel(dose.name)
        .accessibilityIdentifier(dayIdentifier(day: day, point: point))
        .accessibilityValue(dayValue(day: day, point: point))
        .accessibilityHint(dayHint(point))
    }

    private func dayIdentifier(day: Int, point: DoseCyclePoint) -> String {
        switch point.kind {
        case .amount:
            return A11yID.trendsDoseBar(dose.medicationId, cycle.start, day)
        case .unreadable:
            return A11yID.trendsDoseMark(dose.medicationId, cycle.start, day)
        }
    }

    private func dayValue(day: Int, point: DoseCyclePoint) -> String {
        switch point.kind {
        case .amount(let value):
            let amount = DoseParse.formatAmount(value, languageCode: app.locale.language.rawValue)
            return "day:\(day),amount:\(amount)"
        case .unreadable:
            return "day:\(day),unreadable"
        }
    }

    private func dayHint(_ point: DoseCyclePoint) -> String {
        switch point.kind {
        case .amount:
            return app.t("trends.doseAxis")
        case .unreadable:
            return app.t("trends.doseUnreadable")
        }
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
        .accessibilityIdentifier(A11yID.trendsDoseTick(dose.medicationId, mark.id))
        .accessibilityValue("\(mark.nameSnapshot):\(mark.newValue)")
    }
}
