import SwiftData
import XCTest
import PeriMediDomain
@testable import PeriMedi

final class StaleSelectedDayTests: XCTestCase {
    private let periods = [
        Period(id: "oct", startDate: "2026-10-28"),
        Period(id: "nov", startDate: "2026-11-27"),
    ]

    func testSnapshotShowsTheNewCycleOnlyAfterTheSelectedDayCatchesToday() throws {
        XCTAssertNil(DateKeys.pinnedTodayKey)
        let stale = snapshot(selected: "2026-11-24")
        XCTAssertEqual(stale.windowStart, "2026-10-28")
        XCTAssertEqual(stale.selectedInfo.cycleDay, 28)
        XCTAssertEqual(stale.selectedDate, "2026-11-24")

        let launched = try XCTUnwrap(DateKeys.parseDateKey("2026-11-24"))
        let later = try XCTUnwrap(DateKeys.parseDateKey("2026-11-28"))
        var day = SelectedDay(today: DateKeys.todayKey(launched))
        XCTAssertEqual(day.resume(today: DateKeys.todayKey(later)), .today)
        let shown = snapshot(selected: day.date)
        XCTAssertEqual(shown.selectedDate, "2026-11-28")
        XCTAssertEqual(shown.windowStart, "2026-11-27")
        XCTAssertEqual(shown.selectedInfo.cycleDay, 2)
        XCTAssertFalse(shown.days.contains("2026-11-24"))
    }

    @MainActor
    func testAppModelReturnsToTodayOnAnyCalendarDayChange() throws {
        XCTAssertNil(DateKeys.pinnedTodayKey)
        let suite = "perimedi.stale-selected-day"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defaults.removePersistentDomain(forName: suite)
        defer { defaults.removePersistentDomain(forName: suite) }
        let container = try ModelContainer(
            for: PersistenceController.schema,
            configurations: [
                ModelConfiguration(
                    "stale-selected-day",
                    schema: PersistenceController.schema,
                    isStoredInMemoryOnly: true,
                    cloudKitDatabase: .none
                ),
            ]
        )
        let app = AppModel(store: Store(container: container, foldDefaults: defaults), locale: LocaleController())
        let launched = try XCTUnwrap(DateKeys.parseDateKey("2026-11-24"))
        let later = try XCTUnwrap(DateKeys.parseDateKey("2026-11-28"))
        let dayAfter = try XCTUnwrap(DateKeys.parseDateKey("2026-11-29"))

        app.selectDay(DateKeys.todayKey(launched), now: launched)
        let nonce = app.todayFocusNonce
        app.refreshSelectedDay(now: later)
        XCTAssertEqual(app.selectedDate, "2026-11-28")
        XCTAssertGreaterThan(app.todayFocusNonce, nonce)

        app.selectDay("2026-11-20", now: later)
        let held = app.todayFocusNonce
        app.refreshSelectedDay(now: later)
        XCTAssertEqual(app.selectedDate, "2026-11-20")
        XCTAssertEqual(app.todayFocusNonce, held)

        app.refreshSelectedDay(now: dayAfter)
        XCTAssertEqual(app.selectedDate, "2026-11-29")
        XCTAssertGreaterThan(app.todayFocusNonce, held)
        let marked = snapshot(selected: app.selectedDate, today: DateKeys.todayKey(dayAfter))
        XCTAssertEqual(marked.today, marked.selectedDate)
        XCTAssertEqual(marked.strip.first { $0.dateKey == marked.today }?.dateKey, "2026-11-29" as String?)
    }

    private func snapshot(selected: String, today: String = "2026-11-28") -> CycleSnapshot {
        CycleSnapshot.build(
            selectedDate: selected,
            today: today,
            medications: [],
            schedules: [],
            doseLogs: [],
            remarks: [],
            directory: .catalogOnly,
            periods: periods,
            settings: .default
        )
    }
}
