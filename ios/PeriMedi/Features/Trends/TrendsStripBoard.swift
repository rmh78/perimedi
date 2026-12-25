import SwiftUI
import PeriMediDomain
import PeriDesign

struct TrendsStripChrome<Plot: View>: View {
    @EnvironmentObject private var app: AppModel
    var chart: SymptomTrendChart
    var exposeCycleLabels: Bool
    var selection: TrendsDaySelection
    var cardCount: Int
    @ViewBuilder var plot: (TrendCycle, Int, CGFloat, CGFloat, Int?) -> Plot

    var body: some View {
        let spansYears = Set(chart.cycles.map { String($0.start.prefix(4)) }).count > 1
        let labelW = TrendsStyle.periodLabelWidth(spansYears: spansYears)
        let newestFirst = Array(chart.cycles.reversed())
        let shown = selection.shown(chartCount: cardCount, maxDay: chart.maxCycleDay)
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
                    HStack(alignment: .bottom, spacing: TrendsStripMetrics.labelGap) {
                        periodTitle(cycle.start, spansYears: spansYears, age: age, exposeId: exposeCycleLabels)
                            .frame(width: labelW, height: TrendsStripMetrics.height, alignment: .bottomTrailing)
                        plot(cycle, age, plotW, slot, shown)
                            .frame(width: plotW, height: TrendsStripMetrics.height)
                    }
                    .accessibilityElement(children: .contain)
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
