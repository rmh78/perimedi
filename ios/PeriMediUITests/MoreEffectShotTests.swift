import XCTest

/// More subtitles and the Cycle effect line for the pull request artifact.
final class MoreEffectShotTests: PeriMediUITestCase {
    override func setUp() {
        super.setUp()
        executionTimeAllowance = 360
    }

    func testMoreCopyAndEffectLine() {
        more(
            launchFlag: "-en",
            reminders: "A reminder at each dose time.",
            visit: "Your recent cycles as a PDF for your doctor. Stays on this device until you share it.",
            shot: "more-default-en"
        )
        more(
            launchFlag: "-de",
            reminders: "Eine Erinnerung zu jeder Dosiszeit.",
            visit: "Deine letzten Zyklen als PDF für den Arzttermin. Bleibt auf dem Gerät, bis du es teilst.",
            shot: "more-default-de"
        )
        effect(launchFlag: "-en", word: "Hot flushes", shot: "cycle-effect-xxl-en")
        effect(launchFlag: "-de", word: "Hitzewallungen", shot: "cycle-effect-xxl-de")
    }

    private func more(launchFlag: String, reminders: String, visit: String, shot: String) {
        robot.launch(arguments: [
            launchFlag,
            "-clear",
            "-uiTesting",
            "-today=\(UITestDate.today)",
            "-loadSample",
        ])
        robot.tap("tab.more")
        robot.scrollTo("more.sharePdf")
        XCTAssertTrue(labeled(reminders).waitForExistence(timeout: 4), "missing \(reminders)")
        XCTAssertTrue(labeled(visit).waitForExistence(timeout: 4), "missing \(visit)")
        if launchFlag == "-de" {
            XCTAssertTrue(labeled("Besuchszusammenfassung").waitForExistence(timeout: 2))
        }
        keep(shot)
    }

    private func effect(launchFlag: String, word: String, shot: String) {
        robot.launch(arguments: [
            launchFlag,
            "-clear",
            "-uiTesting",
            "-today=\(UITestDate.today)",
            "-loadSample",
            "-UIPreferredContentSizeCategoryName",
            "UICTContentSizeCategoryXXL",
        ])
        robot.scrollTo("cycle.effect")
        let line = robot.element("cycle.effect")
        XCTAssertTrue(line.label.contains(word), line.label)
        XCTAssertFalse(line.label.contains("Hitze-"), line.label)
        XCTAssertTrue(robot.value(of: "cycle.effect").contains("hot_flash"), robot.value(of: "cycle.effect"))
        keep(shot)
    }

    private func labeled(_ text: String) -> XCUIElement {
        robot.app.staticTexts[text]
    }

    private func keep(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.lifetime = .keepAlways
        attachment.name = name
        add(attachment)
    }
}
