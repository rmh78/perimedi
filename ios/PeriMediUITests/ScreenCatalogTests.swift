import XCTest

struct ScreenCatalogWriter {
    let robot: AppRobot

    func writeEnglish() throws {
        try captureEmpty()
        try captureSample()
        try captureTrendsFixture()
        try captureTrendsNoScores()
        try captureGermanNewSymptomPill()
        robot.launch(arguments: [
            "-en",
            "-clear",
            "-uiTesting",
            "-today=2026-03-15",
            "-loadSample",
            "-UIPreferredContentSizeCategoryName",
            "UICTContentSizeCategoryAccessibilityXXXL",
        ])
        robot.tap("tab.more")
        robot.scrollTo("more.reminderFollowUps")
        let title = robot.app.staticTexts["Remind me again"]
        XCTAssertTrue(title.waitForExistence(timeout: 2))
        XCTAssertTrue(title.isHittable)
        XCTAssertTrue(robot.element("more.reminderFollowUps").buttons["Off"].isHittable)
        try write("more-sample-xxxl-en")

        robot.launch(arguments: [
            "-de",
            "-clear",
            "-uiTesting",
            "-today=2026-03-15",
            "-loadSample",
            "-UIPreferredContentSizeCategoryName",
            "UICTContentSizeCategoryAccessibilityXXXL",
        ])
        robot.tap("tab.more")
        robot.waitFor(id: "more.reminders")
        XCTAssertTrue(robot.app.staticTexts["Erinnerungen"].waitForExistence(timeout: 2))
        try write("more-sample-xxxl-de")

        let expected = ScreenCatalog.expectedNames
        XCTAssertFalse(expected.isEmpty, "ios/internal/screens/expected.txt")
        for name in expected {
            let url = ScreenCatalog.directory.appendingPathComponent(name)
            XCTAssertTrue(
                FileManager.default.fileExists(atPath: url.path),
                "missing catalog \(name) — UI tests should have written it"
            )
        }
    }

    private func captureEmpty() throws {
        robot.launchCatalog(.empty)
        robot.tap("tab.cycle")
        robot.waitFor(id: "cycle.intro")
        try write("cycle-empty-en")

        robot.tap("tab.trends")
        robot.waitFor(id: "trends.empty")
        try write("trends-empty-en")

        robot.tap("tab.cycle")
        robot.tap("cycle.action.med")
        robot.waitFor(id: "sheet.med")
        robot.clearAndType("med.dose", "1 mg")
        robot.waitFor(id: "med.since")
        try write("sheet-med-en")
        robot.closeSheet(id: "sheet.med")

        robot.tap("cycle.action.period")
        robot.waitFor(id: "sheet.period")
        try write("sheet-period-en")
        robot.closeSheet(id: "sheet.period")

        robot.tap("cycle.action.symptom")
        robot.waitFor(id: "sheet.symptom")
        try write("sheet-symptom-en")
        try captureWrappedCustomName()
        robot.closeSheet(id: "sheet.symptom")

        robot.addMedication(name: "Estrogen", dose: "1 mg")
        let status = "cycle.lane.estrogen.status"
        robot.assertStatus(status, word: "Not taken", token: "not-taken")
        robot.tap("cycle.lane.estrogen")
        robot.assertStatus(status, word: "Taken", token: "taken")
        try write("cycle-taken-en")
        robot.tap("cycle.lane.estrogen")
        robot.assertStatus(status, word: "Not taken", token: "not-taken")
        try write("cycle-not-taken-en")
    }

    private func captureWrappedCustomName() throws {
        let longName = "Night sweats that return after waking up"
        XCTAssertEqual(longName.count, 40)
        robot.scrollTo("symptom.custom.create")
        robot.tap("symptom.custom.create")
        robot.clearAndType("symptom.custom.add", longName, dismiss: false)
        robot.tap("symptom.custom.create")
        let nameButton = robot.app.buttons.matching(
            NSPredicate(format: "identifier BEGINSWITH %@", "symptom.custom.name.c.")
        ).firstMatch
        XCTAssertTrue(nameButton.waitForExistence(timeout: 3))
        let raw = nameButton.identifier.replacingOccurrences(of: "symptom.custom.name.", with: "")
        robot.scrollTo("symptom.score.vaginal_dryness.1")
        robot.scrollTo("symptom.score.\(raw).1")
        let catalog = robot.element("symptom.score.vaginal_dryness.1")
        let custom = robot.element("symptom.score.\(raw).1")
        XCTAssertEqual(catalog.frame.minX, custom.frame.minX, accuracy: 1)
        XCTAssertGreaterThan(nameButton.frame.height, 28, "40-character name stayed on one line")
        try write("sheet-symptom-wrap-en")
    }

    private func captureGermanNewSymptomPill() throws {
        robot.launchCatalog(.empty)
        robot.tap("tab.more")
        robot.waitFor(id: "more.lang.de")
        robot.tap("more.lang.de")
        robot.tap("tab.cycle")
        robot.tap("cycle.action.symptom")
        robot.waitFor(id: "sheet.symptom")
        robot.scrollTo("symptom.custom.create")
        let label = robot.element("symptom.custom.create").label
        try write("sheet-symptom-pill-de")
        robot.closeSheet(id: "sheet.symptom")
        robot.tap("tab.more")
        robot.tap("more.lang.en")
        XCTAssertEqual(label, "Neues Symptom")
    }

    private func captureSample() throws {
        robot.launchCatalog(.sample)
        robot.tap("tab.cycle")
        robot.waitFor(id: "cycle.effect")
        try write("cycle-sample-en")

        robot.tap("tab.trends")
        robot.waitFor(id: "trends.plot")
        try write("trends-sample-en")
        robot.waitFor(id: "trends.change")
        robot.tap("trends.change")
        robot.waitFor(id: "sheet.trends")
        try write("trends-sheet-en")
        robot.closeSheet(id: "sheet.trends")

        robot.tap("tab.month")
        robot.waitFor(id: "month.day.\(UITestDate.today)")
        try write("month-sample-en")

        robot.tap("tab.more")
        robot.waitFor(id: "more.reminders")
        robot.scrollTo("more.sharePdf")
        robot.waitFor(id: "more.sharePdf")
        try write("more-sample-en")
        robot.tap("more.lang.de")
        XCTAssertTrue(
            robot.app.staticTexts["Bis zu 2 oder 3 weitere Erinnerungen im Abstand von 10 Minuten, bis du die Dosis als genommen markierst."].waitForExistence(timeout: 2)
        )
        try write("more-sample-de")
        robot.tap("more.lang.en")
        robot.tap("more.sharePdf")
        robot.waitFor(id: "visit.range")
        robot.waitFor(id: "visit.range.cycle.2026-02-02")
        robot.waitFor(id: "visit.range.previous")
        try write("visit-range-sample-en")
        robot.waitFor(id: "visit.range.continue")
        robot.tap("visit.range.continue")
        robot.waitFor(id: "visit.pdf.preview")
        robot.waitFor(id: "visit.pdf.share")
        robot.waitFor(id: "visit.pdf.back")
        try write("visit-pdf-sample-en")
        robot.tap("visit.pdf.back")
        robot.waitFor(id: "visit.range")
        robot.waitGone(id: "visit.pdf.preview")
        let picked = visitCycleChoice()
        robot.tap(picked.off)
        robot.tap("visit.range.continue")
        robot.waitFor(id: "visit.pdf.back")
        robot.tap("visit.pdf.back")
        robot.waitFor(id: "visit.range")
        XCTAssertEqual(robot.value(of: picked.off), "on")
        XCTAssertEqual(robot.value(of: picked.on), "off")
        robot.tap("sheet.close")
        robot.waitGone(id: "visit.range")
        robot.scrollTo("more.sample")
        robot.waitFor(id: "more.sample")
    }

    private func visitCycleChoice() -> (off: String, on: String) {
        let query = robot.app.buttons.matching(
            NSPredicate(format: "identifier BEGINSWITH %@", "visit.range.cycle.")
        )
        var off: String?
        var on: String?
        XCTAssertTrue(
            robot.spin(timeout: 4) {
                off = nil
                on = nil
                for index in 0..<query.count {
                    let row = query.element(boundBy: index)
                    let id = row.identifier
                    guard id.hasPrefix("visit.range.cycle.") else { continue }
                    let raw = row.value as? String ?? ""
                    if raw == "off", off == nil { off = id }
                    if raw == "on", on == nil { on = id }
                }
                return off != nil && on != nil
            },
            "cycle rows off=\(off ?? "none") on=\(on ?? "none")"
        )
        return (off ?? "", on ?? "")
    }

    private func captureTrendsFixture() throws {
        robot.launchCatalog(.trendsChart)
        robot.waitFor(id: "trends.tick.hot_flash.chg-dose")
        robot.tap("trends.tick.hot_flash.chg-dose")
        robot.waitFor(id: "trends.tickCopy.hot_flash")
        try write("trends-tick-en")
        robot.waitFor(id: "trends.dot.hot_flash.2026-03-01.2")
        robot.tap("trends.dot.hot_flash.2026-03-01.2")
        robot.waitFor(id: "trends.detail.hot_flash")
        try write("trends-tap-en")
        robot.scrollTo("trends.change")
        robot.tap("trends.change")
        robot.waitFor(id: "sheet.trends")
        robot.tap("trends.series.hot_flash")
        robot.tap("sheet.close")
        robot.waitGone(id: "sheet.trends")
        robot.waitGone(id: "trends.dot.hot_flash.2026-03-01.2")
        try write("trends-off-en")
    }

    private func captureTrendsNoScores() throws {
        robot.launchCatalog(.trendsNoScores)
        robot.waitFor(id: "trends.empty")
        try write("trends-noscores-en")
    }

    private func write(_ name: String) throws {
        try ScreenCatalog.write(name)
    }
}

final class ScreenCatalogTests: PeriMediUITestCase {
    func testWriteScreenCatalog() throws {
        try ScreenCatalogWriter(robot: robot).writeEnglish()
    }

    override func tearDown() {
        super.tearDown()
        guard robot.app.state == .runningForeground else { return }
        if robot.exists("sheet.close") {
            robot.element("sheet.close").tap()
        }
        guard robot.exists("tab.more"), robot.element("tab.more").label == "Mehr" else { return }
        robot.element("tab.more").tap()
        if robot.exists("more.lang.en") {
            robot.element("more.lang.en").tap()
        }
    }
}
