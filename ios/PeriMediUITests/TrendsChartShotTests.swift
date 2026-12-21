import XCTest

/// Cycle-day Trends charts for the pull request artifact. Normal text size.
/// Selects cycle day 7 on the top strip so the screenshots show the day ruler.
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
        showDay7(label: "Day 7")
        assertDay7Readouts(includesAugust: false)
        assertTakenMedsCard(german: false)
        let hotLabel = robot.element("trends.detail.hot_flash").label
        let sleepLabel = robot.element("trends.detail.sleep").label
        XCTAssertTrue(hotLabel.contains("strength"), hotLabel)
        XCTAssertTrue(sleepLabel.contains("strength"), sleepLabel)
        keep("trends-charts-en")
        robot.tap("trends.takenMeds.all")
        robot.waitFor(id: "sheet.trendsTakenMeds")
        robot.tap("sheet.close")
        robot.waitGone(id: "sheet.trendsTakenMeds")
        chooseCycles(12, label: "12 cycles")
        XCTAssertEqual(shownCycleCount(), "12")
        XCTAssertEqual(robot.value(of: "trends.dot.hot_flash.2025-04-27.2"), "day:2,strength:1")
        XCTAssertTrue(robot.element("trends.cycle.2026-03-01").label.contains("2026"))
        XCTAssertTrue(robot.element("trends.cycle.2025-04-27").label.contains("2025"))
        assertDay7Readouts(includesAugust: true)
        assertTakenMedsCard(german: false)
        keep("trends-charts-12-en")
        clearDay7()
        XCTAssertFalse(robot.exists("trends.dot.hot_flash.2026-02-01.10"))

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
        robot.waitFor(id: "trends.tickCopy.hot_flash")
        let tick = robot.value(of: "trends.tickCopy.hot_flash")
        XCTAssertTrue(tick.contains("Estrogel"), tick)
        XCTAssertTrue(tick.contains("2 pumps"), tick)
        robot.waitFor(id: "trends.detail.hot_flash")
        let gap = robot.value(of: "trends.detail.hot_flash")
        XCTAssertTrue(gap.contains("day:10"), gap)
        XCTAssertFalse(gap.contains("strength"), gap)
        scrubSleepCardAndScroll()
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
        showDay7(label: "Tag 7")
        assertDay7Readouts(includesAugust: false)
        assertTakenMedsCard(german: true)
        let hot = robot.element("trends.detail.hot_flash").label
        let sleep = robot.element("trends.detail.sleep").label
        XCTAssertTrue(hot.contains("Tag"), hot)
        XCTAssertTrue(hot.contains("Stärke"), hot)
        XCTAssertFalse(hot.contains("Beschwerde"), hot)
        XCTAssertTrue(sleep.contains("Tag"), sleep)
        XCTAssertTrue(sleep.contains("Stärke"), sleep)
        XCTAssertFalse(sleep.contains("Beschwerde"), sleep)
        keep("trends-charts-de")
        chooseCycles(12, label: "12 Zyklen")
        XCTAssertEqual(shownCycleCount(), "12")
        XCTAssertTrue(robot.element("trends.cycle.2026-03-01").label.contains("2026"))
        assertDay7Readouts(includesAugust: true)
        assertTakenMedsCard(german: true)
        keep("trends-charts-12-de")
        clearDay7()
    }

    /// Day 7 of the newest hot-flush row is on the top strip.
    private func showDay7(label: String) {
        robot.tap("trends.dot.hot_flash.2026-03-01.7")
        robot.waitFor(id: "trends.detail.hot_flash")
        robot.waitFor(id: "trends.detail.sleep")
        robot.waitFor(id: "trends.takenMeds")
        let ruler = robot.element("trends.ruler")
        XCTAssertEqual(ruler.label, label)
        XCTAssertEqual(ruler.value as? String, "day:7")
    }

    private func assertDay7Readouts(includesAugust: Bool) {
        let hot = robot.value(of: "trends.detail.hot_flash")
        XCTAssertTrue(hot.contains("id:hot_flash,start:2026-03-01,day:7,strength:2"), hot)
        XCTAssertTrue(hot.contains("id:hot_flash,start:2026-01-04,day:7,strength:1"), hot)
        XCTAssertLessThan(hot.range(of: "start:2026-03-01")!.lowerBound, hot.range(of: "start:2026-01-04")!.lowerBound)
        if includesAugust {
            XCTAssertTrue(hot.contains("id:hot_flash,start:2025-08-17,day:7,strength:1"), hot)
            XCTAssertLessThan(
                hot.range(of: "start:2026-01-04")!.lowerBound,
                hot.range(of: "start:2025-08-17")!.lowerBound
            )
        } else {
            XCTAssertFalse(hot.contains("2025-08-17"), hot)
        }
        let sleep = robot.value(of: "trends.detail.sleep")
        XCTAssertTrue(sleep.contains("id:sleep,start:2026-03-01,day:7,strength:4"), sleep)
        XCTAssertTrue(sleep.contains("id:sleep,start:2026-02-01,day:7,strength:3"), sleep)
        XCTAssertLessThan(sleep.range(of: "start:2026-03-01")!.lowerBound, sleep.range(of: "start:2026-02-01")!.lowerBound)
        XCTAssertFalse(robot.exists("trends.detail.mood"))
        XCTAssertEqual(robot.element("trends.ruler").value as? String, "day:7")
    }

    private func clearDay7() {
        robot.tap("trends.dot.hot_flash.2026-03-01.7")
        robot.waitGone(id: "trends.ruler")
        robot.waitGone(id: "trends.detail.hot_flash")
        robot.waitGone(id: "trends.detail.sleep")
        robot.waitGone(id: "trends.takenMeds")
        XCTAssertFalse(robot.exists("trends.detail.mood"))
        XCTAssertFalse(robot.exists("trends.takenMeds"))
        XCTAssertFalse(robot.exists("trends.takenMeds.all"))
    }

    private func assertTakenMedsCard(german: Bool) {
        let card = robot.element("trends.takenMeds")
        XCTAssertTrue(card.exists)
        XCTAssertTrue(robot.exists("trends.takenMeds.all"))
        XCTAssertLessThan(card.frame.maxY, robot.element("trends.series.hot_flash").frame.minY)
        let text = card.label + " " + robot.value(of: "trends.takenMeds")
        XCTAssertTrue(text.contains("Estrogel"), text)
        if german {
            XCTAssertTrue(text.contains("Medikamente") || card.label.contains("Medikamente"), text)
            XCTAssertTrue(text.contains("Hub"), text)
            XCTAssertFalse(text.contains("Beschwerde"), text)
        } else {
            XCTAssertTrue(text.contains("Medications taken on day 7") || card.label.contains("Medications"), text)
            XCTAssertTrue(text.contains("pump"), text)
        }
        XCTAssertTrue(text.contains("2 pump") || text.contains("2 Hub"), text)
        XCTAssertTrue(text.contains("1 pump") || text.contains("1 Hub"), text)
    }

    /// Day 7 readouts expand the cards. A sideways drag on Sleep, below the first
    /// card, still moves the ruler. A vertical drag still scrolls Trends.
    private func scrubSleepCardAndScroll() {
        robot.tap("trends.dot.hot_flash.2026-03-01.7")
        robot.waitFor(id: "trends.ruler")
        robot.waitFor(id: "trends.detail.hot_flash")
        XCTAssertEqual(robot.element("trends.ruler").value as? String, "day:7")
        robot.scrollTo("trends.dot.sleep.2026-03-01.7")
        let sleep = robot.element("trends.dot.sleep.2026-03-01.7")
        XCTAssertTrue(sleep.waitForExistence(timeout: 3), "missing sleep day 7")
        let start = sleep.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        let across = start.withOffset(CGVector(dx: 72, dy: 36))
        start.press(forDuration: 0.05, thenDragTo: across)
        XCTAssertTrue(
            robot.spin(timeout: 3) {
                let value = robot.element("trends.ruler").value as? String ?? ""
                return value.hasPrefix("day:") && value != "day:7"
            },
            "ruler stayed on day 7 after a sideways drag on Sleep"
        )
        for _ in 0..<4 {
            if robot.element("trends.cycles").frame.minY > 80 { break }
            robot.app.swipeDown()
        }
        robot.waitFor(id: "trends.cycles")
        let before = robot.element("trends.cycles").frame.minY
        robot.app.swipeUp()
        XCTAssertTrue(
            robot.spin(timeout: 3) {
                robot.element("trends.cycles").frame.minY < before - 8
            },
            "Trends did not scroll after a vertical drag"
        )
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
