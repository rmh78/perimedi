import XCTest

/// Import asks before it replaces entries. Cancel keeps them. Confirm replaces them.
///
/// The class name sorts after RequiredJourneyTests. Xcode runs classes in that
/// order, so testUserFlow stays ahead of this test. That order is a hypothesis
/// for the widget Take flake, tracked in #203, not a proven fix.
final class SampleImportConfirmTests: PeriMediUITestCase {
    private let empty = "cycle.empty.meds"
    private let kept = "cycle.lane.kept-pill"
    private let imported = "cycle.lane.backup-marker"
    private let english = "Replace all current entries with this backup? This can't be undone."
    private let german = "Alle aktuellen Einträge durch diese Sicherung ersetzen? Das lässt sich nicht rückgängig machen."

    override func setUp() {
        super.setUp()
        executionTimeAllowance = 90
        robot.app.launchEnvironment["PERIMEDI_UI_SEED"] = Self.kept
        robot.app.launchEnvironment["PERIMEDI_UI_IMPORT"] = Self.backup
    }

    func testImportConfirm() {
        robot.launch(arguments: ["-en", "-clear", "-uiTesting", "-tabMore"])
        showConfirm(message: english)
        keep("import-confirm-en")
        robot.tap("confirm.cancel")
        robot.waitGone(id: "confirm.action")
        assertKept()

        robot.tap("tab.more")
        showGerman()
        showConfirm(message: german)
        keep("import-confirm-de")
        robot.tap("confirm.cancel")
        robot.waitGone(id: "confirm.action")
        assertKept()

        robot.tap("tab.more")
        robot.scrollTo("more.import")
        robot.tap("more.import")
        robot.tap("confirm.action")
        robot.waitGone(id: "confirm.action")
        waitForText("Import abgeschlossen.")
        robot.tap("tab.cycle")
        robot.waitFor(id: imported)
        XCTAssertFalse(robot.exists(kept))
        XCTAssertEqual(robot.value(of: empty), "need-period")
    }

    private func assertKept() {
        robot.tap("tab.cycle")
        robot.waitFor(id: kept)
        XCTAssertEqual(robot.element(kept).label, "Kept pill")
        XCTAssertFalse(robot.exists(imported))
    }

    private func showConfirm(message: String) {
        robot.scrollTo("more.import")
        robot.tap("more.import")
        robot.waitFor(id: "confirm.action")
        waitForText(message)
    }

    private func showGerman() {
        var revealed = false
        for _ in 0..<4 {
            let pill = robot.element("more.lang.de")
            if pill.exists, pill.isHittable {
                revealed = true
                break
            }
            robot.app.swipeDown()
        }
        XCTAssertTrue(revealed, "more.lang.de")
        robot.tap("more.lang.de")
        XCTAssertTrue(
            robot.spin(timeout: 4) { robot.element("more.import").label == "Datei wählen" },
            "import label stayed English"
        )
    }

    private func waitForText(_ text: String, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(
            robot.spin(timeout: 4) { robot.app.staticTexts[text].exists },
            "missing \(text)",
            file: file,
            line: line
        )
    }

    private func keep(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.lifetime = .keepAlways
        attachment.name = name
        add(attachment)
    }

    private static let kept = """
    {"version":1,"exportedAt":"2026-03-15T12:00:00Z","medications":[{"id":"kept-pill","name":"Kept pill","form":"PILL","doseLabel":"1 mg","createdAt":"2026-03-15T12:00:00Z"}],"schedules":[{"id":"kept-sched","medicationId":"kept-pill","daysOfWeek":[],"timeOfDay":"08:00","times":["08:00"],"active":true,"startDate":"2020-01-01","cycleRule":"none"}],"doseLogs":[],"remarks":[],"cycleSettings":{"id":"default","averageCycleLength":28,"averagePeriodLength":5},"periods":[]}
    """

    private static let backup = """
    {"version":1,"exportedAt":"2026-03-15T12:00:00Z","medications":[{"id":"import-marker","name":"Backup marker","form":"PILL","doseLabel":"1","createdAt":"2026-03-15T12:00:00Z"}],"schedules":[{"id":"import-sched","medicationId":"import-marker","daysOfWeek":[],"timeOfDay":"08:00","times":["08:00"],"active":true,"startDate":"2020-01-01","cycleRule":"none"}],"doseLogs":[],"remarks":[],"cycleSettings":{"id":"default","averageCycleLength":28,"averagePeriodLength":5},"periods":[]}
    """
}
