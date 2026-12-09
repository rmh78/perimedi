import UIKit
import XCTest
@testable import PeriMedi

final class MoreRowTextTests: XCTestCase {
    func testHyphenationAPITurnsOffOnTheDeploymentTarget() {
        let style = NSMutableParagraphStyle()
        style.hyphenationFactor = 0
        style.usesDefaultHyphenation = false
        let stored = NSAttributedString(string: "Besuchszusammenfassung", attributes: [
            .paragraphStyle: style,
        ]).attribute(.paragraphStyle, at: 0, effectiveRange: nil) as? NSParagraphStyle
        XCTAssertEqual(stored?.hyphenationFactor, 0)
        XCTAssertEqual(stored?.usesDefaultHyphenation, false)
    }

    func testSampleBodyKeepsErfundenenWhole() {
        let sample = L10n.de["more.sampleBody"] ?? ""
        let font = UIFont.preferredFont(forTextStyle: .caption1)
        let label = MoreRowLabel()
        label.apply(text: sample, font: font, color: .label)
        let whole = label.lineStrings(width: 180)
        XCTAssertTrue(whole.contains { $0.contains("erfundenen") }, whole.joined(separator: " | "))
        XCTAssertFalse(whole.contains { $0.contains("erfunde") && !$0.contains("erfundenen") })
        XCTAssertEqual(whole.joined(), sample)
    }

    func testLargeRemindersWordsDoNotHyphenate() {
        let traits = UITraitCollection(preferredContentSizeCategory: .accessibilityExtraExtraExtraLarge)
        let bodyFont = UIFont.preferredFont(forTextStyle: .caption1, compatibleWith: traits)
        let body = L10n.de["more.remindersBody"] ?? ""
        XCTAssertEqual(body, "Hinweis zu jeder geplanten Einnahme.")
        let label = MoreRowLabel()
        label.apply(text: body, font: bodyFont, color: .label)
        for word in ["geplanten", "Einnahme."] {
            let wordWidth = (word as NSString).size(withAttributes: [.font: bodyFont]).width
            let fitted = label.lineStrings(width: wordWidth + 12)
            XCTAssertTrue(fitted.contains { $0.contains(word) }, "\(word) @ \(wordWidth) -> \(fitted.joined(separator: " | "))")
            let narrow = max(40, wordWidth - 8)
            let broken = label.lineStrings(width: narrow)
            XCTAssertEqual(broken.joined(), body)
            XCTAssertFalse(broken.contains { $0.contains("-") }, broken.joined(separator: " | "))
        }
        let titleBase = UIFont.preferredFont(forTextStyle: .subheadline, compatibleWith: traits)
        let titleFont = UIFont.systemFont(ofSize: titleBase.pointSize, weight: .semibold)
        let title = "Erinnerungen"
        let titleWidth = (title as NSString).size(withAttributes: [.font: titleFont]).width
        label.apply(text: title, font: titleFont, color: .label)
        XCTAssertEqual(label.lineStrings(width: titleWidth + 8), [title])
        let narrow = label.lineStrings(width: max(40, titleWidth * 0.55))
        XCTAssertEqual(narrow.joined(), title)
        XCTAssertFalse(narrow.contains { $0.contains("-") }, narrow.joined(separator: " | "))
    }

    func testAWordSplitsOnlyWhenItIsWiderThanTheCard() {
        let traits = UITraitCollection(preferredContentSizeCategory: .accessibilityExtraExtraExtraLarge)
        let base = UIFont.preferredFont(forTextStyle: .subheadline, compatibleWith: traits)
        let font = UIFont.systemFont(ofSize: base.pointSize, weight: .semibold)
        let title = "Erinnerungen"
        let visit = "Besuchszusammenfassung"
        let label = MoreRowLabel()
        label.apply(text: title, font: font, color: .label)
        let titleWidth = label.measuredSize(for: 10_000).width
        label.apply(text: visit, font: font, color: .label)
        let visitWidth = label.measuredSize(for: 10_000).width
        XCTAssertGreaterThan(visitWidth, titleWidth + 1)
        let card = titleWidth + (visitWidth - titleWidth) / 2
        label.apply(text: title, font: font, color: .label)
        XCTAssertEqual(label.lineStrings(width: card), [title])
        label.apply(text: visit, font: font, color: .label)
        let broken = label.lineStrings(width: card)
        XCTAssertGreaterThan(broken.count, 1, broken.joined(separator: " | "))
        XCTAssertEqual(broken.joined(), visit)
        XCTAssertFalse(broken.contains { $0.contains("-") }, broken.joined(separator: " | "))
        let narrower = label.lineStrings(width: visitWidth - 1)
        XCTAssertGreaterThan(narrower.count, 1)
        XCTAssertEqual(narrower.joined(), visit)
        XCTAssertFalse(narrower.contains { $0.contains("-") }, narrower.joined(separator: " | "))
    }

    func testReminderHelperAndEmptyDateCopy() {
        XCTAssertEqual(L10n.en["common.dateEmpty"], "Optional")
        XCTAssertEqual(L10n.de["common.dateEmpty"], "TT.MM.JJJJ")
        XCTAssertEqual(L10n.en["more.reminderFollowUpsBody.off"], "One reminder at each dose time.")
        XCTAssertEqual(
            L10n.de["more.reminderFollowUpsBody.off"],
            "Eine Erinnerung zu jeder geplanten Einnahme."
        )
        let enCount = L10n.en["more.reminderFollowUpsBody.count"] ?? ""
        let deCount = L10n.de["more.reminderFollowUpsBody.count"] ?? ""
        XCTAssertEqual(
            enCount,
            "{{count}} more reminders, 10\u{00A0}minutes apart. They stop if you tap Taken or Snooze."
        )
        XCTAssertEqual(
            deCount,
            "{{count}} weitere Erinnerungen im Abstand von 10\u{00A0}Minuten. Sie enden, wenn du auf Genommen oder auf 10 Min. später tippst."
        )
        XCTAssertFalse(enCount.contains("10 minutes"))
        XCTAssertFalse(deCount.contains("10 Minuten"))
        XCTAssertEqual(L10n.en["more.reminderSoundPreview"], "Play sound")
        XCTAssertEqual(L10n.de["more.reminderSoundPreview"], "Ton abspielen")
    }

    func testVisitTitleStaysOneLineWhenTheWordFits() {
        let word = VisitStrings.de["more.visitTitle"] ?? ""
        XCTAssertEqual(word, "Besuchszusammenfassung")
        let base = UIFont.preferredFont(forTextStyle: .subheadline)
        let font = UIFont.systemFont(ofSize: base.pointSize, weight: .semibold)
        let wordWidth = (word as NSString).size(withAttributes: [.font: font]).width
        let label = MoreRowLabel()
        label.apply(text: word, font: font, color: .label)
        XCTAssertEqual(label.lineStrings(width: wordWidth + 8).count, 1)
    }
}
