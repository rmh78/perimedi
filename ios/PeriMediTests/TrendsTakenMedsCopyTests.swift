import SwiftData
import XCTest
import PeriMediDomain
@testable import PeriMedi

@MainActor
final class TrendsTakenMedsCopyTests: XCTestCase {
    func testMixedEmptyCyclesNameTheMissingMedications() throws {
        let summary = TakenMedsOnDaySummary(
            day: 7,
            remainingCycleStarts: ["2026-03-01", "2026-02-01", "2026-01-04"],
            groups: [
                TakenMedsGroup(
                    cycleStarts: ["2026-03-01"],
                    items: [TakenMedItem(medicationId: "m1", name: "Estrogel", doseLabel: "2 pumps", count: 1)]
                ),
                TakenMedsGroup(cycleStarts: ["2026-02-01", "2026-01-04"], items: []),
            ],
            inlineGroups: [],
            cycleLines: [],
            noneTaken: false,
            allMatch: false,
            hasChangeOnDay: false,
            showAllButton: true
        )
        let english = try app(language: .en)
        XCTAssertEqual(
            TrendsTakenMedsCopy.inlineLines(summary, app: english),
            ["Mar 1: Estrogel 2 pumps", "Feb 1, Jan 4: No medications logged"]
        )
        let german = try app(language: .de)
        let germanLines = TrendsTakenMedsCopy.inlineLines(summary, app: german)
        XCTAssertEqual(germanLines.count, 2)
        XCTAssertTrue(germanLines[0].contains("Estrogel"), germanLines[0])
        XCTAssertTrue(germanLines[0].contains("2 Hub"), germanLines[0])
        XCTAssertTrue(germanLines[1].contains("Keine Medikamente eingetragen"), germanLines[1])
        XCTAssertTrue(germanLines[1].contains("Feb"), germanLines[1])
        XCTAssertFalse(germanLines[1].hasSuffix(": "), germanLines[1])
        XCTAssertFalse(germanLines.joined().contains("Beschwerde"))
    }

    func testASingleRemainingCycleUsesTheDateInsteadOfAllOneCycles() throws {
        let summary = TakenMedsOnDaySummary(
            day: 30,
            remainingCycleStarts: ["2026-03-01"],
            groups: [
                TakenMedsGroup(
                    cycleStarts: ["2026-03-01"],
                    items: [TakenMedItem(medicationId: "m1", name: "Estrogel", doseLabel: "1 pump", count: 1)]
                ),
            ],
            inlineGroups: [],
            cycleLines: [
                TakenMedsCycleLine(
                    cycleStart: "2026-03-01",
                    items: [TakenMedItem(medicationId: "m1", name: "Estrogel", doseLabel: "1 pump", count: 1)]
                ),
            ],
            noneTaken: false,
            allMatch: true,
            hasChangeOnDay: false,
            showAllButton: false
        )
        let english = try app(language: .en)
        XCTAssertEqual(
            TrendsTakenMedsCopy.inlineLines(summary, app: english),
            ["Mar 1: Estrogel 1 pump"]
        )
        XCTAssertFalse(TrendsTakenMedsCopy.barLine(summary, app: english).contains("All 1"))
        let german = try app(language: .de)
        let line = TrendsTakenMedsCopy.barLine(summary, app: german)
        XCTAssertTrue(line.contains("Estrogel"), line)
        XCTAssertTrue(line.contains("1 Hub"), line)
        XCTAssertFalse(line.contains("Alle 1"), line)
        XCTAssertFalse(line.contains("Beschwerde"), line)
    }

    func testMatchingCyclesStillUseAllNWhenMoreThanOneRemain() throws {
        let summary = TakenMedsOnDaySummary(
            day: 7,
            remainingCycleStarts: ["2026-03-01", "2026-02-01", "2026-01-04"],
            groups: [
                TakenMedsGroup(
                    cycleStarts: ["2026-03-01", "2026-02-01", "2026-01-04"],
                    items: [TakenMedItem(medicationId: "m1", name: "Estrogel", doseLabel: "1 pump", count: 1)]
                ),
            ],
            inlineGroups: [],
            cycleLines: [],
            noneTaken: false,
            allMatch: true,
            hasChangeOnDay: false,
            showAllButton: true
        )
        let english = try app(language: .en)
        XCTAssertEqual(
            TrendsTakenMedsCopy.inlineLines(summary, app: english),
            ["All 3 cycles: Estrogel 1 pump"]
        )
        let german = try app(language: .de)
        XCTAssertEqual(
            TrendsTakenMedsCopy.inlineLines(summary, app: german),
            ["Alle 3 Zyklen: Estrogel 1 Hub"]
        )
    }

    func testSheetCycleValueOmitsTheDateAndColon() throws {
        let filled = TakenMedsCycleLine(
            cycleStart: "2026-03-01",
            items: [TakenMedItem(medicationId: "m1", name: "Estrogel", doseLabel: "2 pumps", count: 1)]
        )
        let empty = TakenMedsCycleLine(cycleStart: "2026-02-01", items: [])
        let english = try app(language: .en)
        XCTAssertEqual(TrendsTakenMedsCopy.cycleDate(filled.cycleStart, app: english), "Mar 1")
        XCTAssertEqual(TrendsTakenMedsCopy.cycleValue(filled, app: english), "Estrogel 2 pumps")
        XCTAssertEqual(TrendsTakenMedsCopy.cycleValue(empty, app: english), "No medications logged")
        XCTAssertFalse(TrendsTakenMedsCopy.cycleValue(filled, app: english).contains(":"))
        let german = try app(language: .de)
        let germanDate = TrendsTakenMedsCopy.cycleDate(filled.cycleStart, app: german)
        XCTAssertFalse(germanDate.hasSuffix(":"), germanDate)
        XCTAssertTrue(TrendsTakenMedsCopy.cycleValue(filled, app: german).contains("2 Hub"))
        XCTAssertEqual(
            TrendsTakenMedsCopy.cycleValue(empty, app: german),
            "Keine Medikamente eingetragen"
        )
    }

    func testNoneTakenUsesTheShortEmptyCopy() throws {
        let summary = TakenMedsOnDaySummary(
            day: 7,
            remainingCycleStarts: ["2026-03-01", "2026-02-01"],
            groups: [TakenMedsGroup(cycleStarts: ["2026-03-01", "2026-02-01"], items: [])],
            inlineGroups: [],
            cycleLines: [],
            noneTaken: true,
            allMatch: true,
            hasChangeOnDay: false,
            showAllButton: true
        )
        XCTAssertEqual(
            TrendsTakenMedsCopy.inlineLines(summary, app: try app(language: .en)),
            ["No medications logged"]
        )
        XCTAssertEqual(
            TrendsTakenMedsCopy.inlineLines(summary, app: try app(language: .de)),
            ["Keine Medikamente eingetragen"]
        )
    }

    private func app(language: AppLanguage) throws -> AppModel {
        let suite = "perimedi.trends-meds-copy.\(language.rawValue).\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defaults.removePersistentDomain(forName: suite)
        let container = try ModelContainer(
            for: PersistenceController.schema,
            configurations: [
                ModelConfiguration(
                    suite,
                    schema: PersistenceController.schema,
                    isStoredInMemoryOnly: true,
                    cloudKitDatabase: .none
                ),
            ]
        )
        let locale = LocaleController()
        locale.language = language
        return AppModel(store: Store(container: container, foldDefaults: defaults), locale: locale)
    }
}
