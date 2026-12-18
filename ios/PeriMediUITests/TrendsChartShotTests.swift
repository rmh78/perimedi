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
        showDay7(label: "Day 7", checkDetail: true)
        keep("trends-charts-en")

        launch(flag: "-en", clear: false)
        chooseCycles(12, label: "12 cycles")
        XCTAssertEqual(shownCycleCount(), "12")
        XCTAssertEqual(robot.value(of: "trends.dot.hot_flash.2025-04-27.2"), "day:2,strength:1")
        XCTAssertTrue(robot.element("trends.cycle.2026-03-01").label.contains("2026"))
        XCTAssertTrue(robot.element("trends.cycle.2025-04-27").label.contains("2025"))
        XCTAssertFalse(robot.exists("trends.dot.hot_flash.2026-02-01.10"))
        showDay7(label: "Day 7", checkDetail: false)
        keep("trends-charts-12-en")

        launch(flag: "-en", clear: false)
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
        robot.tap("trends.tick.hot_flash.chg-dose")
        robot.waitFor(id: "trends.tickCopy")
        let tick = robot.value(of: "trends.tickCopy")
        XCTAssertTrue(tick.contains("Estrogel"), tick)
        XCTAssertTrue(tick.contains("2 pumps"), tick)
        robot.waitFor(id: "trends.detail")
        let gap = robot.value(of: "trends.detail")
        XCTAssertTrue(gap.contains("day:10"), gap)
        XCTAssertFalse(gap.contains("strength"), gap)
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
        showDay7(label: "Tag 7", checkDetail: false)
        let readout = robot.element("trends.detail").label
        XCTAssertTrue(readout.contains("Tag"), readout)
        XCTAssertTrue(readout.contains("Stärke"), readout)
        XCTAssertFalse(readout.contains("Beschwerde"), readout)
        keep("trends-charts-de")

        launch(flag: "-de", clear: false)
        chooseCycles(12, label: "12 Zyklen")
        XCTAssertEqual(shownCycleCount(), "12")
        XCTAssertTrue(robot.element("trends.cycle.2026-03-01").label.contains("2026"))
        showDay7(label: "Tag 7", checkDetail: false)
        keep("trends-charts-12-de")
    }

    /// Last step on this launch. The next tap is a new launch, so the ruler is not up.
    ///
    /// Day 7 of the 4 Jan hot-flush row is the third strip of the first card, on screen
    /// at 3 cycles and at 12. `element.coordinate.tap()` (what `robot.tap` calls) scrolls
    /// until that element is hittable. The sleep bar on the third card is below the fold
    /// once 12 cycles are mounted, and that scroll does not return before the job limit.
    private func showDay7(label: String, checkDetail: Bool) {
        tapOnScreen("trends.dot.hot_flash.2026-01-04.7")
        robot.waitFor(id: "trends.detail")
        if checkDetail {
            XCTAssertTrue(robot.value(of: "trends.detail").contains("id:hot_flash"))
            XCTAssertTrue(robot.value(of: "trends.detail").contains("start:2026-01-04"))
            XCTAssertTrue(robot.value(of: "trends.detail").contains("day:7"))
            XCTAssertTrue(robot.value(of: "trends.detail").contains("strength:1"))
            XCTAssertTrue(robot.element("trends.detail").label.contains("strength"))
        }
        let ruler = robot.element("trends.ruler")
        XCTAssertEqual(ruler.label, label)
        XCTAssertEqual(ruler.value as? String, "day:7")
    }

    /// Tap a point that is already inside the window. A miss fails this assertion.
    /// It does not ask XCTest to scroll the element into place.
    private func tapOnScreen(_ id: String) {
        let bar = robot.element(id)
        XCTAssertTrue(bar.exists, id)
        let frame = bar.frame
        let bounds = robot.app.frame
        XCTAssertGreaterThan(bounds.width, 1)
        XCTAssertGreaterThan(bounds.height, 1)
        let onScreen = frame.width > 1
            && frame.height > 1
            && frame.midX >= bounds.minX
            && frame.midX <= bounds.maxX
            && frame.midY >= bounds.minY
            && frame.midY <= bounds.maxY
        XCTAssertTrue(onScreen, "\(id) is off screen \(frame) in \(bounds)")
        robot.app.coordinate(withNormalizedOffset: CGVector(
            dx: frame.midX / bounds.width,
            dy: frame.midY / bounds.height
        )).tap()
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
