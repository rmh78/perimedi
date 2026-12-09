import XCTest

/// More › Reminders pictures for the pull request artifact. No sound assertion.
final class ReminderShotTests: PeriMediUITestCase {
    override func setUp() {
        super.setUp()
        executionTimeAllowance = 180
    }

    func testReminderCard() {
        capture(
            launchFlag: "-en",
            off: "Off",
            absent: "One reminder at each dose time.",
            twoHelper: "2 more reminders",
            menuItem: "Chime",
            suffix: "en"
        )
        capture(
            launchFlag: "-de",
            off: "Aus",
            absent: "Eine Erinnerung zu jeder geplanten Einnahme.",
            twoHelper: "2 weitere Erinnerungen",
            menuItem: "Glocke",
            suffix: "de"
        )
    }

    private func capture(
        launchFlag: String,
        off: String,
        absent: String,
        twoHelper: String,
        menuItem: String,
        suffix: String
    ) {
        robot.launch(arguments: [
            launchFlag,
            "-clear",
            "-uiTesting",
            "-today=\(UITestDate.deviceToday)",
        ])
        robot.tap("tab.more")
        robot.scrollTo("more.reminderFollowUps")
        let row = robot.element("more.reminderFollowUps")
        let offButton = row.buttons[off]
        XCTAssertTrue(offButton.waitForExistence(timeout: 3))
        XCTAssertTrue(offButton.isHittable)
        XCTAssertFalse(labeled(absent).exists)
        XCTAssertFalse(labeled(twoHelper).exists)
        keep("reminders-off-\(suffix)")

        let two = row.buttons["2×"]
        XCTAssertTrue(two.waitForExistence(timeout: 3))
        XCTAssertTrue(two.isHittable)
        two.tap()
        XCTAssertTrue(labeled(twoHelper).waitForExistence(timeout: 3))
        keep("reminders-2x-\(suffix)")

        robot.scrollTo("more.reminderSound")
        robot.tap("more.reminderSound")
        XCTAssertTrue(
            robot.spin(timeout: 4) { menuVisible(menuItem) },
            "sound menu missing \(menuItem)"
        )
        keep("reminders-sound-\(suffix)")
    }

    private func labeled(_ text: String) -> XCUIElement {
        robot.app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", text)).firstMatch
    }

    private func menuVisible(_ title: String) -> Bool {
        robot.app.buttons[title].exists
            || robot.app.menuItems[title].exists
            || robot.app.staticTexts[title].exists
    }

    private func keep(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.lifetime = .keepAlways
        attachment.name = name
        add(attachment)
    }
}
