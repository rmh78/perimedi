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

    func testNewCalendarDayWhileBackgroundedMovesToTodayUnlessShePickedAnotherDay() {
        XCTAssertNil(DateKeys.pinnedTodayKey)
        let launchedToday = DateKeys.todayKey(clock("2026-11-24"))
        let foregroundToday = DateKeys.todayKey(clock("2026-11-28"))
        XCTAssertEqual(launchedToday, "2026-11-24")
        XCTAssertEqual(foregroundToday, "2026-11-28")

        var following = SelectedDay(today: launchedToday)
        XCTAssertEqual(following.date, "2026-11-24")
        XCTAssertEqual(following.resume(today: launchedToday), .today)
        XCTAssertEqual(following.date, "2026-11-24")
        XCTAssertEqual(following.resume(today: foregroundToday), .today)
        XCTAssertEqual(following.date, "2026-11-28")

        var picked = SelectedDay(today: launchedToday)
        picked.pick("2026-11-20", today: launchedToday)
        XCTAssertEqual(picked.resume(today: launchedToday), .kept)
        XCTAssertEqual(picked.date, "2026-11-20")
        XCTAssertEqual(picked.resume(today: foregroundToday), .kept)
        XCTAssertEqual(picked.date, "2026-11-20")

        var backOnToday = SelectedDay(today: launchedToday)
        backOnToday.pick("2026-11-20", today: launchedToday)
        backOnToday.pick(launchedToday, today: launchedToday)
        XCTAssertEqual(backOnToday.resume(today: foregroundToday), .today)
        XCTAssertEqual(backOnToday.date, "2026-11-28")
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
