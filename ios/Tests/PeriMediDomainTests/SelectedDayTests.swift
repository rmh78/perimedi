import XCTest
@testable import PeriMediDomain

final class SelectedDayTests: XCTestCase {
    private let settings = CycleSettings(averageCycleLength: 28, averagePeriodLength: 5)
    private let periods = [
        Period(id: "oct", startDate: "2026-10-28"),
        Period(id: "nov", startDate: "2026-11-27"),
    ]

    override func tearDown() {
        DateKeys.pinnedTodayKey = nil
        super.tearDown()
    }

    func testPickedDaySurvivesOnlyTheCalendarDayItWasChosen() {
        XCTAssertNil(DateKeys.pinnedTodayKey)
        let chosenOn = DateKeys.todayKey(clock("2026-11-24"))
        let nextDay = DateKeys.todayKey(clock("2026-11-25"))
        let dayAfter = DateKeys.todayKey(clock("2026-11-26"))
        XCTAssertEqual(chosenOn, "2026-11-24")
        XCTAssertEqual(nextDay, "2026-11-25")
        XCTAssertEqual(dayAfter, "2026-11-26")

        var following = SelectedDay(today: chosenOn)
        XCTAssertEqual(following.resume(today: chosenOn), .today)
        XCTAssertEqual(following.date, "2026-11-24")
        XCTAssertEqual(following.resume(today: nextDay), .today)
        XCTAssertEqual(following.date, "2026-11-25")

        var picked = SelectedDay(today: chosenOn)
        picked.pick("2026-11-20", today: chosenOn)
        XCTAssertEqual(picked.resume(today: chosenOn), .kept)
        XCTAssertEqual(picked.date, "2026-11-20")
        XCTAssertEqual(picked.resume(today: nextDay), .today)
        XCTAssertEqual(picked.date, "2026-11-25")
        XCTAssertEqual(picked.resume(today: dayAfter), .today)
        XCTAssertEqual(picked.date, "2026-11-26")

        var backOnToday = SelectedDay(today: chosenOn)
        backOnToday.pick("2026-11-20", today: chosenOn)
        backOnToday.pick(chosenOn, today: chosenOn)
        XCTAssertEqual(backOnToday.resume(today: nextDay), .today)
        XCTAssertEqual(backOnToday.date, "2026-11-25")
    }

    func testAddingAPeriodThatStartsANewCycleShowsThatCycleWithoutRestart() {
        XCTAssertNil(DateKeys.pinnedTodayKey)
        var day = SelectedDay(today: DateKeys.todayKey(clock("2026-11-24")))
        XCTAssertEqual(day.resume(today: DateKeys.todayKey(clock("2026-11-28"))), .today)

        let shown = CycleLogic.cycleWindowForDate(
            dateKey: day.date,
            periods: periods,
            settings: settings
        )
        XCTAssertEqual(day.date, "2026-11-28")
        XCTAssertEqual(shown.start, "2026-11-27")
        XCTAssertEqual(CycleLogic.getCycleDay(dateKey: day.date, periods: periods), 2)

        let stale = CycleLogic.cycleWindowForDate(
            dateKey: "2026-11-24",
            periods: periods,
            settings: settings
        )
        XCTAssertEqual(stale.start, "2026-10-28")
        XCTAssertEqual(CycleLogic.getCycleDay(dateKey: "2026-11-24", periods: periods), 28)
    }

    private func clock(_ key: String) -> Date {
        guard let date = DateKeys.parseDateKey(key) else {
            XCTFail("clock \(key)")
            return Date(timeIntervalSince1970: 0)
        }
        return date
    }
}
