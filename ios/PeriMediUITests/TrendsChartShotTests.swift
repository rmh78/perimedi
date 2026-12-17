import XCTest

/// Cycle-day Trends charts for the pull request artifact. Normal text size.
final class TrendsChartShotTests: PeriMediUITestCase {
    override func setUp() {
        super.setUp()
        executionTimeAllowance = 240
    }

    func testTrendsCharts() {
        english()
        german()
    }

    private func english() {
        launch(flag: "-en", clear: true)
        XCTAssertEqual(robot.value(of: "trends.status"), "ids:hot_flash,mood,sleep")
        XCTAssertEqual(shownCycleCount(), "3")
        XCTAssertEqual(robot.value(of: "trends.axis"), "strength")
        XCTAssertEqual(robot.element("trends.axis").label, "Bar height = Strength 1–4")
        XCTAssertEqual(robot.element("trends.markKey").label, "Dose or schedule change")
        XCTAssertFalse(robot.element("trends.cycle.2026-03-01").label.contains("2026"))
        XCTAssertEqual(robot.value(of: "trends.dot.hot_flash.2026-01-04.2"), "day:2,strength:1")
        XCTAssertFalse(robot.exists("trends.dot.sleep.2026-01-04.2"))
        XCTAssertEqual(robot.value(of: "trends.dot.sleep.2026-02-01.5"), "day:5,strength:3")
        robot.tap("trends.dot.hot_flash.2026-03-01.2")
        robot.waitFor(id: "trends.detail")
        XCTAssertTrue(robot.value(of: "trends.detail").contains("id:hot_flash"))
        XCTAssertTrue(robot.value(of: "trends.detail").contains("start:2026-03-01"))
        XCTAssertTrue(robot.value(of: "trends.detail").contains("day:2"))
        XCTAssertTrue(robot.value(of: "trends.detail").contains("strength:2"))
        XCTAssertTrue(robot.element("trends.detail").label.contains("strength"))
        XCTAssertEqual(robot.value(of: "trends.ruler"), "day:2")
        XCTAssertEqual(robot.element("trends.ruler").label, "Day 2")
        assertRulerSpans(
            bars: [
                "trends.dot.hot_flash.2026-03-01.2",
                "trends.dot.hot_flash.2026-01-04.2",
            ]
        )
        robot.tap("trends.dot.hot_flash.2026-03-01.2")
        robot.waitGone(id: "trends.ruler")
        robot.waitGone(id: "trends.detail")
        robot.tap("trends.dot.sleep.2026-03-01.7")
        robot.waitFor(id: "trends.detail")
        XCTAssertEqual(robot.value(of: "trends.ruler"), "day:7")
        XCTAssertEqual(robot.element("trends.ruler").label, "Day 7")
        assertRulerSpans(
            bars: [
                "trends.dot.hot_flash.2026-01-04.7",
                "trends.dot.sleep.2026-02-01.7",
                "trends.dot.sleep.2026-03-01.7",
            ]
        )
        keep("trends-charts-en")
        scrubForward(from: "trends.dot.sleep.2026-03-01.7")
        let scrubbed = robot.value(of: "trends.ruler")
        let scrubDay = Int(scrubbed.replacingOccurrences(of: "day:", with: "")) ?? 0
        XCTAssertGreaterThan(scrubDay, 7, scrubbed)
        robot.tap("trends.dot.sleep.2026-03-01.7")
        XCTAssertEqual(robot.value(of: "trends.ruler"), "day:7")
        chooseCycles(12, label: "12 cycles")
        XCTAssertEqual(shownCycleCount(), "12")
        XCTAssertEqual(robot.value(of: "trends.ruler"), "day:7")
        XCTAssertEqual(robot.value(of: "trends.dot.hot_flash.2025-04-27.2"), "day:2,strength:1")
        XCTAssertTrue(robot.element("trends.cycle.2026-03-01").label.contains("2026"))
        XCTAssertTrue(robot.element("trends.cycle.2025-04-27").label.contains("2025"))
        keep("trends-charts-12-en")
        hideSleepAndRestore()
        XCTAssertFalse(robot.exists("trends.ruler"))
        XCTAssertFalse(robot.exists("trends.dot.hot_flash.2026-02-01.10"))
        robot.tap("trends.tick.hot_flash.chg-dose")
        robot.waitFor(id: "trends.tickCopy")
        let tick = robot.value(of: "trends.tickCopy")
        XCTAssertTrue(tick.contains("Estrogel"), tick)
        XCTAssertTrue(tick.contains("2 pumps"), tick)
        robot.waitFor(id: "trends.detail")
        let gap = robot.value(of: "trends.detail")
        XCTAssertTrue(gap.contains("day:10"), gap)
        XCTAssertFalse(gap.contains("strength"), gap)
        XCTAssertEqual(robot.value(of: "trends.ruler"), "day:10")

        chooseCycles(4, label: "4 cycles")
        XCTAssertEqual(shownCycleCount(), "4")
        robot.tap("trends.change")
        robot.waitFor(id: "sheet.trends")
        robot.tap("trends.series.anxiety")
        XCTAssertEqual(robot.value(of: "trends.series.anxiety"), "on")
        robot.tap("sheet.close")
        robot.waitGone(id: "sheet.trends")
        XCTAssertEqual(robot.value(of: "trends.status"), "ids:hot_flash,mood,sleep,anxiety")

        launch(flag: "-en", clear: false)
        XCTAssertEqual(shownCycleCount(), "4")
        XCTAssertEqual(robot.value(of: "trends.status"), "ids:hot_flash,mood,sleep,anxiety")
    }

    private func chooseCycles(_ count: Int, label: String) {
        robot.tap("trends.cycles")
        let id = "trends.cycles.\(count)"
        XCTAssertTrue(
            robot.spin(timeout: 4) {
                robot.exists(id)
                    || robot.app.buttons[label].exists
                    || robot.app.menuItems[label].exists
            },
            "missing \(label)"
        )
        if robot.app.menuItems[label].exists {
            robot.app.menuItems[label].tap()
        } else if robot.app.buttons[label].exists {
            robot.app.buttons[label].tap()
        } else {
            robot.tap(id)
        }
    }

    private func shownCycleCount() -> String {
        let raw = robot.value(of: "trends.cycles")
        if Int(raw) != nil { return raw }
        return raw.split(separator: " ").first.map(String.init) ?? raw
    }

    private func german() {
        launch(flag: "-de", clear: true)
        XCTAssertEqual(robot.element("trends.axis").label, "Balkenhöhe = Stärke 1 bis 4")
        XCTAssertEqual(robot.element("trends.markKey").label, "Dosis- oder Schemawechsel")
        XCTAssertFalse(robot.element("trends.cycle.2026-03-01").label.contains("2026"))
        XCTAssertEqual(robot.element("trends.change").label, "Symptome wählen")
        XCTAssertFalse(robot.element("trends.axis").label.contains("Beschwerde"))
        robot.tap("trends.dot.sleep.2026-03-01.7")
        robot.waitFor(id: "trends.detail")
        let readout = robot.element("trends.detail").label
        XCTAssertTrue(readout.contains("Tag"), readout)
        XCTAssertTrue(readout.contains("Stärke"), readout)
        XCTAssertFalse(readout.contains("Beschwerde"), readout)
        robot.waitFor(id: "trends.ruler")
        XCTAssertEqual(robot.element("trends.ruler").label, "Tag 7")
        XCTAssertEqual(robot.value(of: "trends.ruler"), "day:7")
        keep("trends-charts-de")
        chooseCycles(12, label: "12 Zyklen")
        XCTAssertEqual(shownCycleCount(), "12")
        XCTAssertEqual(robot.value(of: "trends.ruler"), "day:7")
        XCTAssertTrue(robot.element("trends.cycle.2026-03-01").label.contains("2026"))
        keep("trends-charts-12-de")
    }

    private func scrubForward(from id: String) {
        let bar = robot.element(id)
        let start = bar.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        let end = start.withOffset(CGVector(dx: 36, dy: 0))
        start.press(forDuration: 0.05, thenDragTo: end, withVelocity: .fast, thenHoldForDuration: 0.05)
    }

    private func assertRulerSpans(bars: [String]) {
        let ruler = robot.element("trends.ruler")
        XCTAssertGreaterThan(ruler.frame.height, 120)
        let hotFlash = robot.element("trends.series.hot_flash")
        let sleep = robot.element("trends.series.sleep")
        XCTAssertLessThan(ruler.frame.minY, sleep.frame.minY)
        XCTAssertGreaterThan(ruler.frame.maxY, sleep.frame.minY)
        XCTAssertLessThan(ruler.frame.minY, hotFlash.frame.maxY)
        for id in bars {
            let bar = robot.element(id)
            XCTAssertTrue(bar.exists, id)
            XCTAssertEqual(ruler.frame.midX, bar.frame.midX, accuracy: 2, id)
        }
    }

    private func hideSleepAndRestore() {
        robot.tap("trends.change")
        robot.waitFor(id: "sheet.trends")
        robot.tap("trends.series.sleep")
        XCTAssertEqual(robot.value(of: "trends.series.sleep"), "off")
        robot.tap("sheet.close")
        robot.waitGone(id: "sheet.trends")
        robot.waitGone(id: "trends.ruler")
        robot.tap("trends.change")
        robot.waitFor(id: "sheet.trends")
        robot.tap("trends.series.sleep")
        XCTAssertEqual(robot.value(of: "trends.series.sleep"), "on")
        robot.tap("sheet.close")
        robot.waitGone(id: "sheet.trends")
        XCTAssertEqual(robot.value(of: "trends.status"), "ids:hot_flash,mood,sleep")
    }

    private func launch(flag: String, clear: Bool) {
        var args = [flag, "-uiTesting", "-today=\(UITestDate.today)", "-fixture=trends", "-tabTrends"]
        if clear { args.append("-clear") }
        robot.launch(arguments: args)
        robot.waitFor(id: "trends.plot")
        robot.waitFor(id: "trends.cycles")
    }

    private func keep(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.lifetime = .keepAlways
        attachment.name = name
        add(attachment)
    }
}
