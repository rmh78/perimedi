import XCTest

/// Import asks before it replaces entries. Cancel keeps them. Confirm replaces them.
final class SampleImportConfirmTests: PeriMediUITestCase {
    private let kept = "cycle.lane.estradiol-gel"
    private let imported = "cycle.lane.backup-marker"
    private let english = "Replace all current entries with this backup?"
    private let german = "Alle aktuellen Einträge durch diese Sicherung ersetzen?"

    override func setUp() {
        super.setUp()
        executionTimeAllowance = 240
        robot.app.launchEnvironment["PERIMEDI_UI_IMPORT"] = Self.backup
    }

    func testImportConfirm() {
        launch("-en")
        robot.waitFor(id: kept, timeout: 8)
        showConfirm(message: english)
        keep("import-confirm-en")
        robot.tap("confirm.cancel")
        robot.waitGone(id: "confirm.action")
        assertKept()

        showConfirm(message: english)
        robot.tap("confirm.action")
        robot.waitGone(id: "confirm.action")
        waitForText("Import complete.")
        robot.tap("tab.cycle")
        robot.waitFor(id: imported, timeout: 8)
        robot.waitGone(id: kept, timeout: 8)

        launch("-de")
        showConfirm(message: german)
        keep("import-confirm-de")
        robot.tap("confirm.cancel")
        robot.waitGone(id: "confirm.action")
        assertKept()
    }

    private func launch(_ flag: String) {
        robot.launch(arguments: [
            flag,
            "-clear",
            "-uiTesting",
            "-loadSample",
            "-today=\(UITestDate.today)",
        ])
    }

    private func showConfirm(message: String) {
        robot.tap("tab.more")
        robot.scrollTo("more.import")
        robot.tap("more.import")
        robot.waitFor(id: "confirm.action")
        waitForText(message)
    }

    private func assertKept() {
        robot.tap("tab.cycle")
        robot.waitFor(id: kept, timeout: 8)
        XCTAssertFalse(robot.exists(imported))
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

    private static let backup = """
    {"version":1,"exportedAt":"2026-03-15T12:00:00Z","medications":[{"id":"import-marker","name":"Backup marker","form":"PILL","doseLabel":"1","createdAt":"2026-03-15T12:00:00Z"}],"schedules":[{"id":"import-sched","medicationId":"import-marker","daysOfWeek":[],"timeOfDay":"08:00","times":["08:00"],"active":true,"startDate":"2020-01-01","cycleRule":"none"}],"doseLogs":[],"remarks":[],"cycleSettings":{"id":"default","averageCycleLength":28,"averagePeriodLength":5},"periods":[]}
    """
}
