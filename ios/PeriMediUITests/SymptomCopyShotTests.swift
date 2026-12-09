import XCTest

/// New symptom duplicate and cap copy for the pull request artifact. Normal text size.
final class SymptomCopyShotTests: PeriMediUITestCase {
    private let fog = "c.00000000-0000-0000-0000-000000000001"
    private let duplicateEnglish = "You already have Brain fog."
    private let duplicateGerman = "Du hast Brain fog schon."
    private let capEnglish = "Delete one of your own symptoms to add another. Renaming does not free a slot."
    private let capGerman = "Lösche eines deiner eigenen Symptome, um ein weiteres hinzuzufügen. Umbenennen macht keinen Platz frei."

    override func setUp() {
        super.setUp()
        executionTimeAllowance = 240
    }

    func testCustomSymptomCopy() {
        duplicate(launchFlag: "-en", message: duplicateEnglish, shot: "symptom-duplicate-en")
        duplicate(launchFlag: "-de", message: duplicateGerman, shot: "symptom-duplicate-de")
        cap(launchFlag: "-en", message: capEnglish, shot: "symptom-cap-en")
        cap(launchFlag: "-de", message: capGerman, shot: "symptom-cap-de")
    }

    private func duplicate(launchFlag: String, message: String, shot: String) {
        robot.app.launchEnvironment["PERIMEDI_UI_SEED"] = Self.brainFog
        robot.launch(arguments: [
            launchFlag,
            "-clear",
            "-uiTesting",
            "-today=\(UITestDate.today)",
        ])
        robot.tap("cycle.action.symptom")
        robot.waitFor(id: "sheet.symptom")
        robot.scrollTo("symptom.custom.create")
        robot.tap("symptom.custom.create")
        robot.clearAndType("symptom.custom.add", "brain fog", dismiss: false)
        robot.tap("symptom.custom.create")
        let shown = robot.app.staticTexts[message]
        XCTAssertTrue(shown.waitForExistence(timeout: 4), "missing \(message)")
        keep(shot)
        robot.tap("confirm.cancel")
        robot.waitGone(id: "symptom.custom.add")
        robot.scrollTo("symptom.custom.name.\(fog)")
        XCTAssertEqual(robot.element("symptom.custom.name.\(fog)").label, "Brain fog")
    }

    private func cap(launchFlag: String, message: String, shot: String) {
        robot.app.launchEnvironment["PERIMEDI_UI_SEED"] = Self.eight
        robot.launch(arguments: [
            launchFlag,
            "-clear",
            "-uiTesting",
            "-today=\(UITestDate.today)",
        ])
        robot.tap("cycle.action.symptom")
        robot.waitFor(id: "sheet.symptom")
        XCTAssertFalse(robot.exists("symptom.custom.create"))
        robot.scrollTo("symptom.custom.cap")
        let note = robot.element("symptom.custom.cap")
        var extra = 0
        while note.exists, note.frame.maxY > robot.app.frame.height - 24, extra < 4 {
            robot.app.swipeUp()
            extra += 1
        }
        let shown = robot.app.staticTexts[message]
        XCTAssertTrue(shown.waitForExistence(timeout: 4), "missing \(message)")
        keep(shot)
    }

    private func keep(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.lifetime = .keepAlways
        attachment.name = name
        add(attachment)
    }

    private static let brainFog = """
    {"version":1,"exportedAt":"2026-03-15T12:00:00Z","medications":[],"schedules":[],"doseLogs":[],"remarks":[],"cycleSettings":{"id":"default","averageCycleLength":28,"averagePeriodLength":5},"periods":[],"customSymptoms":[{"id":"c.00000000-0000-0000-0000-000000000001","name":"Brain fog","sort":0}]}
    """

    private static let eight = """
    {"version":1,"exportedAt":"2026-03-15T12:00:00Z","medications":[],"schedules":[],"doseLogs":[],"remarks":[],"cycleSettings":{"id":"default","averageCycleLength":28,"averagePeriodLength":5},"periods":[],"customSymptoms":[{"id":"c.00000000-0000-0000-0000-000000000001","name":"Brain fog","sort":0},{"id":"c.00000000-0000-0000-0000-000000000002","name":"Night sweats","sort":1},{"id":"c.00000000-0000-0000-0000-000000000003","name":"Headache","sort":2},{"id":"c.00000000-0000-0000-0000-000000000004","name":"Palpitations","sort":3},{"id":"c.00000000-0000-0000-0000-000000000005","name":"Itching","sort":4},{"id":"c.00000000-0000-0000-0000-000000000006","name":"Bloating","sort":5},{"id":"c.00000000-0000-0000-0000-000000000007","name":"Dizziness","sort":6},{"id":"c.00000000-0000-0000-0000-000000000008","name":"Tender breasts","sort":7}]}
    """
}
