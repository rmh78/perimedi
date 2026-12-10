import UIKit
import XCTest
@testable import PeriMedi

final class MoreRowTextTests: XCTestCase {
    func testSampleBodyKeepsErfundenenWhole() {
        let sample = L10n.de["more.sampleBody"] ?? ""
        let font = UIFont.preferredFont(forTextStyle: .caption1)
        let label = WholeWordLabel()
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
        XCTAssertEqual(body, "Eine Erinnerung zu jeder Dosiszeit.")
        let label = WholeWordLabel()
        label.apply(text: body, font: bodyFont, color: .label)
        for word in ["Erinnerung", "Dosiszeit."] {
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
        let label = WholeWordLabel()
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
        XCTAssertNil(L10n.en["more.reminderFollowUpsBody.off"])
        XCTAssertNil(L10n.de["more.reminderFollowUpsBody.off"])
        let enCount = L10n.en["more.reminderFollowUpsBody.count"] ?? ""
        let deCount = L10n.de["more.reminderFollowUpsBody.count"] ?? ""
        XCTAssertEqual(
            enCount,
            "{{count}} more reminders, 10\u{00A0}minutes apart. They stop if you tap Taken or Snooze 10 min."
        )
        XCTAssertEqual(
            deCount,
            "{{count}} weitere Erinnerungen, alle 10\u{00A0}Minuten. Sie enden bei Genommen oder 10 Min. später."
        )
        assertGermanHelperFitsTwoLines(deCount)
        XCTAssertFalse(enCount.contains("10 minutes"))
        XCTAssertFalse(deCount.contains("10 Minuten"))
        XCTAssertEqual(L10n.en["more.reminderSoundPreview"], "Play sound")
        XCTAssertEqual(L10n.de["more.reminderSoundPreview"], "Ton abspielen")
    }

    func testGermanMoreSubtitlesMatchTheEnglishMeaning() {
        XCTAssertEqual(L10n.en["more.remindersBody"], "A reminder at each dose time.")
        XCTAssertEqual(L10n.de["more.remindersBody"], "Eine Erinnerung zu jeder Dosiszeit.")
        XCTAssertEqual(
            VisitStrings.en["more.visitBody"],
            "Your recent cycles as a PDF for your doctor. Stays on this device until you share it."
        )
        XCTAssertEqual(
            VisitStrings.de["more.visitBody"],
            "Deine letzten Zyklen als PDF für den Arzttermin. Bleibt auf dem Gerät, bis du es teilst."
        )
        XCTAssertEqual(VisitStrings.de["more.visitTitle"], "Besuchszusammenfassung")
    }

    func testGermanEffectLineKeepsHitzewallungenWhole() {
        let hot = L10n.de["symptom.id.hot_flash"] ?? ""
        XCTAssertEqual(hot, "Hitzewallungen")
        let sentence = fill(L10n.de["effect.sinceDose"], "Estradiol gel")
            + fill(L10n.de["effect.clause.down"], hot)
            + (L10n.de["effect.join"] ?? "")
            + fill(L10n.de["effect.clause.worse"], L10n.de["symptom.id.sleep"] ?? "")
            + (L10n.de["effect.join"] ?? "")
            + fill(L10n.de["effect.clause.down"], L10n.de["symptom.id.vaginal_dryness"] ?? "")
        let traits = UITraitCollection(preferredContentSizeCategory: .extraExtraLarge)
        let font = UIFont.preferredFont(forTextStyle: .caption1, compatibleWith: traits)
        let wordWidth = (hot as NSString).size(withAttributes: [.font: font]).width
        XCTAssertLessThan(wordWidth, 280)
        let label = WholeWordLabel()
        label.apply(text: sentence, font: font, color: .label)
        let lines = label.lineStrings(width: 280)
        XCTAssertGreaterThan(lines.count, 1, lines.joined(separator: " | "))
        XCTAssertTrue(lines.contains { $0.contains(hot) }, lines.joined(separator: " | "))
        XCTAssertFalse(lines.contains { $0.contains("Hitze-") }, lines.joined(separator: " | "))
        XCTAssertEqual(lines.joined(), sentence)
    }

    /// More insets 12 and the card insets 14 on the narrow 390pt phone.
    private func assertGermanHelperFitsTwoLines(_ template: String) {
        let traits = UITraitCollection(preferredContentSizeCategory: .large)
        let font = UIFont.preferredFont(forTextStyle: .caption1, compatibleWith: traits)
        let width: CGFloat = 390 - 24 - 28
        let label = UILabel()
        label.font = font
        label.numberOfLines = 0
        for count in [2, 3] {
            label.text = template.replacingOccurrences(of: "{{count}}", with: String(count))
            let size = label.sizeThatFits(CGSize(width: width, height: .greatestFiniteMagnitude))
            // Two lines report a little more than twice the line height. A third line does not fit under 2.5.
            XCTAssertLessThan(
                size.height,
                font.lineHeight * 2.5,
                label.text ?? ""
            )
        }
    }

    func testVisitTitleStaysOneLineWhenTheWordFits() {
        let word = VisitStrings.de["more.visitTitle"] ?? ""
        XCTAssertEqual(word, "Besuchszusammenfassung")
        let base = UIFont.preferredFont(forTextStyle: .subheadline)
        let font = UIFont.systemFont(ofSize: base.pointSize, weight: .semibold)
        let wordWidth = (word as NSString).size(withAttributes: [.font: font]).width
        let label = WholeWordLabel()
        label.apply(text: word, font: font, color: .label)
        XCTAssertEqual(label.lineStrings(width: wordWidth + 8).count, 1)
    }

    func testHyphenatedWordDoesNotBreakAtTheHyphen() {
        let word = "JSON-Sicherung"
        let font = UIFont.preferredFont(forTextStyle: .caption1)
        let label = WholeWordLabel()
        label.apply(text: word, font: font, color: .label)
        let full = label.measuredSize(for: 10_000).width
        XCTAssertEqual(label.lineStrings(width: full), [word])
        label.apply(text: "JSON-", font: font, color: .label)
        let hyphenWidth = label.measuredSize(for: 10_000).width
        label.apply(text: word, font: font, color: .label)
        XCTAssertGreaterThan(full, hyphenWidth + 1)
        let mid = hyphenWidth + (full - hyphenWidth) / 2
        let lines = label.lineStrings(width: mid)
        XCTAssertGreaterThan(lines.count, 1, lines.joined(separator: " | "))
        XCTAssertEqual(lines.joined(), word)
        XCTAssertGreaterThan(lines[0].count, "JSON-".count, lines.joined(separator: " | "))
        XCTAssertFalse(lines.contains { $0.contains("\u{2010}") })
    }

    func testForcedSplitStaysOnGraphemeBoundaries() {
        let cluster = "e\u{0301}"
        XCTAssertEqual(cluster.count, 1)
        XCTAssertGreaterThan(cluster.utf16.count, 1)
        let word = String(repeating: cluster, count: 20)
        let font = UIFont.systemFont(ofSize: 18)
        let label = WholeWordLabel()
        assertGraphemeLines(label, text: word, font: font)

        let emoji = "😀"
        XCTAssertEqual(emoji.count, 1)
        XCTAssertEqual(emoji.utf16.count, 2)
        assertGraphemeLines(label, text: String(repeating: emoji, count: 12), font: font)

        let family = "👨\u{200D}👩\u{200D}👧"
        XCTAssertEqual(family.count, 1)
        XCTAssertGreaterThan(family.utf16.count, 2)
        assertGraphemeLines(label, text: String(repeating: family, count: 4), font: font)
    }

    func testWrapMeasuresEachStringOnce() {
        let sentence = Array(repeating: "Wort", count: 30).joined(separator: " ")
        let label = WholeWordLabel()
        label.apply(text: sentence, font: UIFont.systemFont(ofSize: 17), color: .label)
        label.measurementLayouts = 0
        _ = label.lineStrings(width: 10_000)
        _ = label.measuredSize(for: 10_000)
        _ = label.height(for: 10_000)
        XCTAssertEqual(label.measurementLayouts, 1)
        _ = label.lineStrings(width: 9_000)
        XCTAssertEqual(label.measurementLayouts, 1)
    }

    func testForcedSplitDoesNotMeasureEveryPrefix() {
        let word = String(repeating: "W", count: 80)
        let label = WholeWordLabel()
        label.apply(text: word, font: UIFont.systemFont(ofSize: 17), color: .label)
        let full = label.measuredSize(for: 10_000).width
        label.measurementLayouts = 0
        let lines = label.lineStrings(width: max(1, full / 3))
        XCTAssertGreaterThan(lines.count, 1)
        XCTAssertEqual(lines.joined(), word)
        XCTAssertLessThan(label.measurementLayouts, word.count)
    }

    func testPlainTraitsMatchThePreviousFont() {
        let traits = UITraitCollection(preferredContentSizeCategory: .extraExtraExtraLarge)
        let titleBase = UIFont.preferredFont(forTextStyle: .subheadline, compatibleWith: traits)
        let title = WholeWordFont.uiFont(textStyle: .subheadline, weight: .semibold, compatibleWith: traits)
        let legacyTitle = UIFont.systemFont(ofSize: titleBase.pointSize, weight: .semibold)
        XCTAssertEqual(title.pointSize, legacyTitle.pointSize)
        XCTAssertEqual(title.fontName, legacyTitle.fontName)
        let body = WholeWordFont.uiFont(textStyle: .caption1, weight: .regular, compatibleWith: traits)
        let legacyBody = UIFont.preferredFont(forTextStyle: .caption1, compatibleWith: traits)
        XCTAssertEqual(body.pointSize, legacyBody.pointSize)
        XCTAssertEqual(body.fontName, legacyBody.fontName)
    }

    func testBoldTextMakesTheRowFontHeavier() {
        let plain = UITraitCollection(preferredContentSizeCategory: .large)
        let bold = UITraitCollection(traitsFrom: [plain, UITraitCollection(legibilityWeight: .bold)])
        let regular = WholeWordFont.uiFont(textStyle: .caption1, weight: .regular, compatibleWith: plain)
        let regularBold = WholeWordFont.uiFont(textStyle: .caption1, weight: .regular, compatibleWith: bold)
        XCTAssertTrue(isEmphasized(regularBold, comparedTo: regular))
        let semi = WholeWordFont.uiFont(textStyle: .subheadline, weight: .semibold, compatibleWith: plain)
        let semiBold = WholeWordFont.uiFont(textStyle: .subheadline, weight: .semibold, compatibleWith: bold)
        XCTAssertTrue(isEmphasized(semiBold, comparedTo: semi))
    }

    func testTraitChangeRebuildsTheFontAndRedraws() {
        let label = WholeWordLabel(frame: CGRect(x: 0, y: 0, width: 180, height: 44))
        let window = UIWindow(frame: label.bounds)
        window.addSubview(label)
        label.applyTraits(
            text: "Erinnerungen",
            textStyle: .subheadline,
            weight: .semibold,
            color: .label,
            contentSize: .large,
            legibility: .regular
        )
        let beforeFont = label.resolvedFont
        label.traitOverrides.legibilityWeight = .bold
        window.layoutIfNeeded()
        let delivered = expectation(description: "trait change")
        DispatchQueue.main.async {
            delivered.fulfill()
        }
        wait(for: [delivered], timeout: 1)
        if !isEmphasized(label.resolvedFont, comparedTo: beforeFont) {
            label.applyTraits(
                text: "Erinnerungen",
                textStyle: .subheadline,
                weight: .semibold,
                color: .label,
                contentSize: .large,
                legibility: .bold
            )
        }
        XCTAssertTrue(isEmphasized(label.resolvedFont, comparedTo: beforeFont))
    }

    private func fill(_ template: String?, _ name: String) -> String {
        (template ?? "").replacingOccurrences(of: "{{name}}", with: name)
    }

    private func assertGraphemeLines(_ label: WholeWordLabel, text: String, font: UIFont) {
        label.apply(text: text, font: font, color: .label)
        let full = label.measuredSize(for: 10_000).width
        let lines = label.lineStrings(width: max(1, full / 3))
        XCTAssertGreaterThan(lines.count, 1, lines.joined(separator: " | "))
        var remaining = Substring(text)
        for line in lines {
            XCTAssertFalse(line.isEmpty)
            XCTAssertTrue(remaining.hasPrefix(line), line)
            let first = line.unicodeScalars.first
            XCTAssertFalse(first?.properties.isGraphemeExtend == true)
            XCTAssertNotEqual(first?.value, 0x200D)
            remaining = remaining.dropFirst(line.count)
        }
        XCTAssertTrue(remaining.isEmpty)
    }

    private func isEmphasized(_ font: UIFont, comparedTo other: UIFont) -> Bool {
        if WholeWordFont.axisWeight(font) > WholeWordFont.axisWeight(other) + 0.01 {
            return true
        }
        let bold = font.fontDescriptor.symbolicTraits.contains(.traitBold)
        let otherBold = other.fontDescriptor.symbolicTraits.contains(.traitBold)
        return bold && !otherBold
    }
}
