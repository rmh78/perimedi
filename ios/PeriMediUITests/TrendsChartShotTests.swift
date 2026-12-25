import XCTest

/// Cycle-day Trends charts for the pull request artifact. Normal text size.
/// Selects cycle day 7 on the top strip so the screenshots show the day ruler
/// and the docked day-inspector bar.
final class TrendsChartShotTests: PeriMediUITestCase {
    override func setUp() {
        super.setUp()
        executionTimeAllowance = 300
    }

    func testTrendsCharts() {
        english()
        german()
    }

    private func english() {
        launch(flag: "-en", clear: true)
        XCTAssertEqual(robot.value(of: "trends.status"), "ids:hot_flash,mood,sleep")
        XCTAssertEqual(shownCycleCount(), "3")
        XCTAssertEqual(robot.element("trends.change").label, "Choose charts")
        showDoseChart()
        XCTAssertTrue(robot.exists("trends.dose.m-estrogel"))
        XCTAssertEqual(robot.element("trends.doseScale.m-estrogel").label, "1–2 pumps")
        XCTAssertEqual(robot.value(of: "trends.doseBar.m-estrogel.2026-03-01.7"), "day:7,amount:2")
        XCTAssertEqual(robot.value(of: "trends.doseMark.m-estrogel.2026-03-01.4"), "day:4,unreadable")
        XCTAssertEqual(robot.element("trends.doseAxis").label, "Bar height = logged dose")
        XCTAssertEqual(robot.value(of: "trends.axis"), "strength")
        XCTAssertEqual(robot.element("trends.axis").label, "Bar height = Strength 1–4")
        XCTAssertEqual(robot.element("trends.markKey").label, "Dose or schedule change")
        XCTAssertFalse(robot.element("trends.cycle.2026-03-01").label.contains("2026"))
        XCTAssertEqual(robot.value(of: "trends.dot.hot_flash.2026-01-04.2"), "day:2,strength:1")
        XCTAssertFalse(robot.exists("trends.dot.sleep.2026-01-04.2"))
        XCTAssertEqual(robot.value(of: "trends.dot.sleep.2026-02-01.5"), "day:5,strength:3")
        XCTAssertFalse(robot.exists("trends.inspector"))
        let idle = cardOrigins()
        showDay7(label: "Day 7")
        assertDay7Inspector(german: false, includesAugust: false)
        assertCardsStayPut(idle)
        robot.scrollTo("trends.doseMark.m-estrogel.2026-03-01.4")
        keep("trends-charts-en")
        robot.tap("trends.inspector.all")
        robot.waitFor(id: "sheet.trendsDay")
        XCTAssertEqual(robot.element("sheet.trendsDay").label, "Day 7")
        assertDay7Sheet(includesAugust: false, german: false)
        keep("trends-day-sheet-en")
        robot.tap("sheet.close")
        robot.waitGone(id: "sheet.trendsDay")
        chooseCycles(12, label: "12 cycles")
        XCTAssertEqual(shownCycleCount(), "12")
        XCTAssertEqual(robot.value(of: "trends.dot.hot_flash.2025-04-27.2"), "day:2,strength:1")
        XCTAssertTrue(robot.element("trends.cycle.2026-03-01").label.contains("2026"))
        XCTAssertTrue(robot.element("trends.cycle.2025-04-27").label.contains("2025"))
        assertDay7Inspector(german: false, includesAugust: true)
        robot.scrollTo("trends.doseMark.m-estrogel.2026-03-01.4")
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
        robot.tap("trends.dot.hot_flash.2026-03-01.7")
        robot.waitFor(id: "trends.inspector")
        let four = robot.value(of: "trends.inspector.symptoms")
        XCTAssertTrue(four.contains("Hot flushes"), four)
        XCTAssertTrue(four.contains("Low mood"), four)
        XCTAssertTrue(four.contains("Sleep"), four)
        XCTAssertTrue(four.contains("Anxiety"), four)
        let fourHeight = robot.element("trends.inspector").frame.height
        XCTAssertGreaterThan(fourHeight, 60)
        XCTAssertLessThan(fourHeight, 160)
        showOverflowSymptoms()
        if !robot.exists("trends.inspector") {
            robot.tap("trends.dot.hot_flash.2026-03-01.7")
        }
        robot.waitFor(id: "trends.inspector")
        let overflow = robot.app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH '+'")).firstMatch
        XCTAssertTrue(overflow.waitForExistence(timeout: 3), "missing overflow count")
        XCTAssertTrue(overflow.label.hasPrefix("+"), overflow.label)
        let overflowSymptoms = robot.value(of: "trends.inspector.symptoms")
        XCTAssertTrue(overflowSymptoms.contains("Anxiety"), overflowSymptoms)
        XCTAssertTrue(overflowSymptoms.contains("Exhaustion"), overflowSymptoms)
        let overflowHeight = robot.element("trends.inspector").frame.height
        XCTAssertEqual(overflowHeight, fourHeight, accuracy: 1.0)
        hideOverflowSymptoms()
        XCTAssertEqual(robot.value(of: "trends.status"), "ids:hot_flash,mood,sleep,anxiety")

        launch(flag: "-en", clear: false)
        XCTAssertEqual(shownCycleCount(), "4")
        XCTAssertEqual(robot.value(of: "trends.status"), "ids:hot_flash,mood,sleep,anxiety")
        robot.tap("trends.tick.hot_flash.chg-dose")
        robot.waitFor(id: "trends.inspector")
        let changeHeader = robot.value(of: "trends.inspector")
        XCTAssertTrue(changeHeader.contains("Day 10"), changeHeader)
        XCTAssertTrue(changeHeader.contains("Change"), changeHeader)
        robot.tap("trends.inspector")
        robot.waitFor(id: "sheet.trendsDay")
        robot.waitFor(id: "trends.tickCopy.hot_flash")
        let tick = robot.value(of: "trends.tickCopy.hot_flash")
        XCTAssertTrue(tick.contains("Estrogel"), tick)
        XCTAssertTrue(tick.contains("2 pumps"), tick)
        robot.waitFor(id: "trends.detail.hot_flash")
        let gap = robot.value(of: "trends.detail.hot_flash")
        XCTAssertTrue(gap.contains("day:10"), gap)
        XCTAssertTrue(gap.contains("start:2026-02-01,day:10"), gap)
        XCTAssertFalse(gap.contains("start:2026-02-01,day:10,strength"), gap)
        robot.tap("sheet.close")
        robot.waitGone(id: "sheet.trendsDay")
        scrubSleepCardAndScroll()
    }

    private func chooseCycles(_ count: Int, label: String) {
        reveal("trends.cycles")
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
        XCTAssertEqual(robot.element("trends.change").label, "Diagramme wählen")
        showDoseChart()
        XCTAssertTrue(robot.exists("trends.dose.m-estrogel"))
        XCTAssertEqual(robot.element("trends.doseScale.m-estrogel").label, "1–2 Hub")
        XCTAssertEqual(robot.element("trends.doseAxis").label, "Balkenhöhe = eingetragene Dosis")
        XCTAssertTrue(robot.exists("trends.doseMark.m-estrogel.2026-03-01.4"))
        XCTAssertFalse(robot.element("trends.axis").label.contains("Beschwerde"))
        let idle = cardOrigins()
        showDay7(label: "Tag 7")
        assertDay7Inspector(german: true, includesAugust: false)
        assertCardsStayPut(idle)
        robot.scrollTo("trends.doseMark.m-estrogel.2026-03-01.4")
        keep("trends-charts-de")
        robot.tap("trends.inspector.all")
        robot.waitFor(id: "sheet.trendsDay")
        XCTAssertEqual(robot.element("sheet.trendsDay").label, "Tag 7")
        assertDay7Sheet(includesAugust: false, german: true)
        keep("trends-day-sheet-de")
        robot.tap("sheet.close")
        robot.waitGone(id: "sheet.trendsDay")
        chooseCycles(12, label: "12 Zyklen")
        XCTAssertEqual(shownCycleCount(), "12")
        XCTAssertTrue(robot.element("trends.cycle.2026-03-01").label.contains("2026"))
        assertDay7Inspector(german: true, includesAugust: true)
        robot.scrollTo("trends.doseMark.m-estrogel.2026-03-01.4")
        keep("trends-charts-12-de")
        let twelve = cardOrigins()
        robot.tap("trends.inspector.clear")
        robot.waitGone(id: "trends.inspector")
        robot.waitGone(id: "trends.ruler")
        assertCardsStayPut(twelve)
    }

    /// Day 7 of the newest hot-flush row is on the top strip.
    private func showDay7(label: String) {
        robot.tap("trends.dot.hot_flash.2026-03-01.7")
        robot.waitFor(id: "trends.inspector")
        robot.waitFor(id: "trends.inspector.symptoms")
        robot.waitFor(id: "trends.inspector.meds")
        let ruler = robot.element("trends.ruler")
        XCTAssertEqual(ruler.label, label)
        XCTAssertEqual(ruler.value as? String, "day:7")
    }

    private func assertDay7Inspector(german: Bool, includesAugust: Bool) {
        let inspector = robot.element("trends.inspector")
        XCTAssertTrue(inspector.exists)
        XCTAssertGreaterThan(inspector.frame.minY, robot.element("trends.series.hot_flash").frame.minY)
        XCTAssertLessThan(inspector.frame.maxY, robot.element("tab.trends").frame.minY + 1)
        let symptoms = robot.value(of: "trends.inspector.symptoms")
        let meds = robot.value(of: "trends.inspector.meds")
        let text = inspector.value as? String ?? ""
        if german {
            XCTAssertTrue(text.contains("Tag 7"), text)
            XCTAssertTrue(symptoms.contains("Hitzewallungen"), symptoms)
            XCTAssertTrue(symptoms.contains("Schlaf"), symptoms)
            XCTAssertTrue(symptoms.contains("Niedrige Stimmung"), symptoms)
            XCTAssertTrue(meds.contains("Hub"), meds)
            XCTAssertFalse(text.contains("Beschwerde"), text)
            XCTAssertEqual(robot.element("trends.inspector.clear").label, "Tag-Auswahl aufheben")
        } else {
            XCTAssertTrue(text.contains("Day 7"), text)
            XCTAssertTrue(symptoms.contains("Hot flushes"), symptoms)
            XCTAssertTrue(symptoms.contains("Sleep"), symptoms)
            XCTAssertTrue(symptoms.contains("Low mood"), symptoms)
            XCTAssertTrue(meds.contains("pump"), meds)
            XCTAssertEqual(robot.element("trends.inspector.clear").label, "Clear day selection")
        }
        XCTAssertTrue(symptoms.contains("(2/") || symptoms.contains("(3/"), symptoms)
        if includesAugust {
            XCTAssertTrue(symptoms.contains("Low mood — (0/12)") || symptoms.contains("Niedrige Stimmung — (0/12)"), symptoms)
        } else {
            XCTAssertTrue(symptoms.contains("Low mood — (0/3)") || symptoms.contains("Niedrige Stimmung — (0/3)"), symptoms)
        }
        XCTAssertTrue(meds.contains("Estrogel"), meds)
        XCTAssertTrue(meds.contains("2 pump") || meds.contains("2 Hub"), meds)
        XCTAssertTrue(meds.contains("1 pump") || meds.contains("1 Hub"), meds)
        let medsFrame = robot.element("trends.inspector.meds").frame
        let symptomsFrame = robot.element("trends.inspector.symptoms").frame
        XCTAssertLessThan(medsFrame.maxY, symptomsFrame.minY + 1, "medications should sit above symptoms")
        XCTAssertFalse(robot.exists("trends.detail.hot_flash"))
        XCTAssertFalse(robot.exists("trends.detail.sleep"))
        XCTAssertFalse(robot.exists("trends.detail.mood"))
        XCTAssertEqual(robot.element("trends.ruler").value as? String, "day:7")
        if includesAugust {
            XCTAssertTrue(symptoms.contains("/"), symptoms)
        }
        let height = inspector.frame.height
        XCTAssertGreaterThan(height, 60)
        XCTAssertLessThan(height, 160)
    }

    private func assertDay7Sheet(includesAugust: Bool, german: Bool) {
        let hot = robot.value(of: "trends.detail.hot_flash")
        XCTAssertTrue(hot.contains("id:hot_flash,start:2026-03-01,day:7,strength:2"), hot)
        XCTAssertTrue(hot.contains("id:hot_flash,start:2026-01-04,day:7,strength:1"), hot)
        XCTAssertLessThan(hot.range(of: "start:2026-03-01")!.lowerBound, hot.range(of: "start:2026-01-04")!.lowerBound)
        if includesAugust {
            XCTAssertTrue(hot.contains("id:hot_flash,start:2025-08-17,day:7,strength:1"), hot)
        } else {
            XCTAssertFalse(hot.contains("2025-08-17"), hot)
        }
        let sleep = robot.value(of: "trends.detail.sleep")
        XCTAssertTrue(sleep.contains("id:sleep,start:2026-03-01,day:7,strength:4"), sleep)
        XCTAssertTrue(sleep.contains("id:sleep,start:2026-02-01,day:7,strength:3"), sleep)
        let mood = robot.value(of: "trends.detail.mood")
        XCTAssertTrue(mood.contains("id:mood,start:2026-03-01,day:7"), mood)
        XCTAssertFalse(mood.contains("strength"), mood)
        let sheet = robot.element("sheet.trendsDay").label
        if german {
            XCTAssertFalse(sheet.contains("Beschwerde"), sheet)
        }
    }

    private func clearDay7() {
        reveal("trends.dot.hot_flash.2026-03-01.7")
        robot.tap("trends.dot.hot_flash.2026-03-01.7")
        robot.waitGone(id: "trends.ruler")
        robot.waitGone(id: "trends.inspector")
        XCTAssertFalse(robot.exists("trends.inspector"))
        XCTAssertFalse(robot.exists("trends.detail.hot_flash"))
    }

    private func cardOrigins() -> [String: CGFloat] {
        var origins: [String: CGFloat] = [:]
        for id in ["hot_flash", "mood", "sleep"] {
            origins[id] = robot.element("trends.series.\(id)").frame.minY
        }
        origins["plot"] = robot.element("trends.plot").frame.minY
        return origins
    }

    private func assertCardsStayPut(_ idle: [String: CGFloat]) {
        for (id, y) in idle {
            let key = id == "plot" ? "trends.plot" : "trends.series.\(id)"
            let now = robot.element(key).frame.minY
            XCTAssertEqual(now, y, accuracy: 1.0, "\(key) moved from \(y) to \(now)")
        }
    }

    /// A sideways drag on Sleep still moves the ruler. A vertical drag still scrolls Trends.
    /// Symptom cards keep their height while the day changes.
    private func scrubSleepCardAndScroll() {
        robot.tap("trends.dot.hot_flash.2026-03-01.7")
        robot.waitFor(id: "trends.inspector")
        XCTAssertEqual(robot.element("trends.ruler").value as? String, "day:7")
        let height = robot.element("trends.inspector").frame.height
        let origins = cardOrigins()
        placeAboveInspector("trends.dot.sleep.2026-03-01.7")
        let sleep = robot.element("trends.dot.sleep.2026-03-01.7")
        XCTAssertTrue(sleep.waitForExistence(timeout: 3), "missing sleep day 7")
        XCTAssertTrue(fullyAboveInspector(sleep), "sleep day 7 stayed under the day bar")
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
        XCTAssertEqual(robot.element("trends.inspector").frame.height, height, accuracy: 1.0)
        for _ in 0..<4 {
            if robot.element("trends.cycles").frame.minY > 80 { break }
            robot.app.swipeDown()
        }
        assertCardsStayPut(origins)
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

    private func reveal(_ id: String) {
        for _ in 0..<8 {
            if robot.exists(id), robot.element(id).isHittable { return }
            let frame = robot.element(id).frame
            if frame.minY < 140 {
                robot.app.swipeDown()
            } else {
                robot.app.swipeUp()
            }
        }
    }

    private func placeAboveInspector(_ id: String) {
        for _ in 0..<12 {
            let element = robot.element(id)
            if element.exists, fullyAboveInspector(element) { return }
            let frame = element.exists ? element.frame : .null
            nudgeTrends(up: frame.minY >= 160)
        }
    }

    private func fullyAboveInspector(_ element: XCUIElement) -> Bool {
        let frame = element.frame
        guard frame.width > 1, frame.height > 1 else { return false }
        let limit: CGFloat
        if robot.exists("trends.inspector") {
            limit = robot.element("trends.inspector").frame.minY - 8
        } else {
            limit = robot.app.frame.height - 140
        }
        return frame.minY >= 160 && frame.maxY <= limit
    }

    private func nudgeTrends(up: Bool) {
        let start = robot.app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: up ? 0.62 : 0.38))
        let end = robot.app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: up ? 0.42 : 0.58))
        start.press(forDuration: 0.05, thenDragTo: end)
    }

    private func showOverflowSymptoms() {
        robot.tap("trends.change")
        robot.waitFor(id: "sheet.trends")
        for id in ["heart", "joints", "irritability", "exhaustion", "sexual", "bladder", "vaginal_dryness"] {
            robot.tap("trends.series.\(id)")
            XCTAssertEqual(robot.value(of: "trends.series.\(id)"), "on")
        }
        robot.tap("sheet.close")
        robot.waitGone(id: "sheet.trends")
    }

    private func hideOverflowSymptoms() {
        robot.tap("trends.change")
        robot.waitFor(id: "sheet.trends")
        for id in ["heart", "joints", "irritability", "exhaustion", "sexual", "bladder", "vaginal_dryness"] {
            robot.tap("trends.series.\(id)")
            XCTAssertEqual(robot.value(of: "trends.series.\(id)"), "off")
        }
        robot.tap("sheet.close")
        robot.waitGone(id: "sheet.trends")
    }

    private func showDoseChart() {
        robot.tap("trends.change")
        robot.waitFor(id: "sheet.trends")
        XCTAssertEqual(robot.value(of: "trends.med.m-estrogel"), "off")
        robot.tap("trends.med.m-estrogel")
        XCTAssertEqual(robot.value(of: "trends.med.m-estrogel"), "on")
        robot.tap("sheet.close")
        robot.waitGone(id: "sheet.trends")
        robot.waitFor(id: "trends.dose.m-estrogel")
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
