import XCTest
@testable import PeriMediDomain

final class DoseParseTests: XCTestCase {
    func testRecognizesCountAndMassUnits() {
        XCTAssertEqual(DoseParse.parsedDose("1 Hub")?.unit, .pump)
        XCTAssertEqual(DoseParse.parsedDose("1Hub")?.unit, .pump)
        XCTAssertEqual(DoseParse.parsedDose("2 Hübe")?.unit, .pump)
        XCTAssertEqual(DoseParse.parsedDose("2 Hübe")?.amount, 2)
        XCTAssertEqual(DoseParse.parsedDose("2 pumps")?.amount, 2)
        XCTAssertEqual(DoseParse.parsedDose("1 spray")?.unit, .spray)
        XCTAssertEqual(DoseParse.parsedDose("1 Sprühstoß")?.unit, .spray)
        XCTAssertEqual(DoseParse.parsedDose("1 Tablette")?.unit, .tablet)
        XCTAssertEqual(DoseParse.parsedDose("1 capsule")?.unit, .capsule)
        XCTAssertEqual(DoseParse.parsedDose("1 Kapsel")?.unit, .capsule)
        XCTAssertEqual(DoseParse.parsedDose("1 patch")?.unit, .patch)
        XCTAssertEqual(DoseParse.parsedDose("1 Pflaster")?.unit, .patch)
        XCTAssertEqual(DoseParse.parsedDose("2 Tropfen")?.unit, .drop)
        XCTAssertEqual(DoseParse.parsedDose("1 sachet")?.unit, .sachet)
        XCTAssertEqual(DoseParse.parsedDose("1 Beutel")?.unit, .sachet)
        XCTAssertEqual(DoseParse.parsedDose("1 Ring")?.unit, .ring)
        XCTAssertEqual(DoseParse.parsedDose("0.75 mg")?.unit, .mg)
        XCTAssertEqual(DoseParse.parsedDose("1mg")?.unit, .mg)
        XCTAssertEqual(DoseParse.parsedDose("0,75mg")?.amount, 0.75)
        XCTAssertEqual(DoseParse.parsedDose("50 µg")?.unit, .mcg)
        XCTAssertEqual(DoseParse.parsedDose("50 mcg")?.unit, .mcg)
        XCTAssertEqual(DoseParse.parsedDose("1 g")?.unit, .g)
        XCTAssertEqual(DoseParse.parsedDose("100 IU")?.unit, .iu)
        XCTAssertEqual(DoseParse.parsedDose("100 I.E.")?.unit, .iu)
        XCTAssertEqual(DoseParse.parsedDose("2 ml")?.unit, .ml)
    }

    func testCommaDecimalsAndWordAmounts() {
        XCTAssertEqual(DoseParse.parsedDose("1,5 Hub")?.amount, 1.5)
        XCTAssertEqual(DoseParse.parsedDose("1.5 Hub")?.amount, 1.5)
        XCTAssertEqual(DoseParse.parsedDose("ein Hub")?.amount, 1)
        XCTAssertEqual(DoseParse.parsedDose("eine Tablette")?.amount, 1)
        XCTAssertEqual(DoseParse.parsedDose("one pump")?.amount, 1)
        XCTAssertEqual(DoseParse.parsedDose("halb Hub")?.amount, 0.5)
        XCTAssertEqual(DoseParse.parsedDose("half pump")?.amount, 0.5)
    }

    func testStrengthBesideAmountIsTheSameDose() {
        let plain = DoseParse.parsedDose("1 Hub")
        let spaced = DoseParse.parsedDose("1 Hub 0,75 mg")
        let parens = DoseParse.parsedDose("1 Hub (0,75 mg)")
        let dashed = DoseParse.parsedDose("1 Hub – 0,75 mg")
        XCTAssertEqual(plain?.amount, 1)
        XCTAssertEqual(spaced?.amount, 1)
        XCTAssertEqual(parens?.amount, 1)
        XCTAssertEqual(dashed?.amount, 1)
        XCTAssertEqual(spaced?.unit, .pump)
        XCTAssertEqual(parens?.strength?.amount, 0.75)
        XCTAssertEqual(dashed?.strength?.unit, .mg)
        XCTAssertEqual(DoseParse.relation(from: "1 Hub 0,75 mg", to: "1 Hub (0,75 mg)"), .same)
        XCTAssertEqual(DoseParse.relation(from: "1 Hub (0,75 mg)", to: "1 Hub – 0,75 mg"), .same)
    }

    func testAddingStrengthIsAClarification() {
        XCTAssertEqual(
            DoseParse.relation(from: "1,5 Hub", to: "1,5 Hub (1,5 mg)"),
            .clarification
        )
        XCTAssertTrue(DoseParse.isClarification(from: "1 pump", to: "1 pump (0.75 mg)"))
    }

    func testAmountChangeIsADoseChange() {
        XCTAssertEqual(DoseParse.relation(from: "1 Hub", to: "2 Hub"), .change)
        XCTAssertEqual(DoseParse.relation(from: "1 Hub (0.75 mg)", to: "2 Hub (1.5 mg)"), .change)
    }

    func testStrengthChangeOfTheSameAmountIsADoseChange() {
        XCTAssertEqual(
            DoseParse.relation(from: "1 Hub (0.75 mg)", to: "1 Hub (1.5 mg)"),
            .change
        )
    }

    func testRemovingTheCountUnitIsAUnitSwitch() {
        XCTAssertEqual(DoseParse.relation(from: "1 Hub", to: "0.75 mg"), .unitSwitch)
        XCTAssertFalse(DoseParse.isClarification(from: "1 Hub", to: "0.75 mg"))
    }

    func testMassUnitsCompareWithEachOther() {
        XCTAssertEqual(
            DoseParse.relation(from: "1 Hub (0.75 mg)", to: "1 Hub (750 µg)"),
            .same
        )
        XCTAssertEqual(DoseParse.relation(from: "0.75 mg", to: "750 mcg"), .same)
        XCTAssertEqual(DoseParse.relation(from: "1 g", to: "1000 mg"), .same)
    }

    func testUnreadableTextStaysUnparsed() {
        XCTAssertNil(DoseParse.parsedDose("as directed"))
        XCTAssertNil(DoseParse.parsedDose("see leaflet"))
        XCTAssertNil(DoseParse.recognizedCopy("as directed", languageCode: "en"))
    }

    func testRecognizedCopyKeepsHubInGerman() {
        XCTAssertEqual(DoseParse.recognizedCopy("1 pump", languageCode: "de"), "1 Hub")
        XCTAssertEqual(
            DoseParse.recognizedCopy("1 Hub (0,75 mg)", languageCode: "de"),
            "1 Hub · 0,75 mg"
        )
    }
}
