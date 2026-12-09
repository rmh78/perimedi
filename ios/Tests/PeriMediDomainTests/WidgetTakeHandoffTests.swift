import XCTest
@testable import PeriMediDomain

final class WidgetTakeHandoffTests: XCTestCase {
    func testEnqueueKeepsOneReceiptAndDropsABlank() {
        let receipt = WidgetTakeReceipt(medicationId: "m1", day: "2026-12-09")
        let once = WidgetTakeHandoff.enqueue(receipt, into: [])
        XCTAssertEqual(WidgetTakeHandoff.enqueue(receipt, into: once), once)
        XCTAssertEqual(
            WidgetTakeHandoff.enqueue(WidgetTakeReceipt(medicationId: "", day: "2026-12-09"), into: once),
            once
        )
    }

    func testDueKeepsTodayAndDropsOtherDays() {
        let queued = [
            WidgetTakeReceipt(medicationId: "m1", day: "2026-12-09"),
            WidgetTakeReceipt(medicationId: "m1", day: "2026-12-09"),
            WidgetTakeReceipt(medicationId: "m2", day: "2026-12-08"),
            WidgetTakeReceipt(medicationId: "m3", day: "2026-12-09"),
        ]
        XCTAssertEqual(
            WidgetTakeHandoff.due(queued, on: "2026-12-09"),
            [
                WidgetTakeReceipt(medicationId: "m1", day: "2026-12-09"),
                WidgetTakeReceipt(medicationId: "m3", day: "2026-12-09"),
            ]
        )
    }

    func testMarkingTakenShowsTheCheckThenTheRowIsGone() {
        let now = Date(timeIntervalSince1970: 1_758_960_000)
        let day = DateKeys.toDateKey(now)
        let row = DoseWidgetSnapshot.Row(
            medicationId: "m1",
            name: "Estrogen",
            doseLabel: "1 mg",
            color: "#d43d6c",
            icon: "pill",
            earliestTimeOfDay: "20:00"
        )
        let snapshot = DoseWidgetSnapshot(
            version: DoseWidgetSnapshot.schemaVersion,
            chrome: DoseWidgetChrome(
                brandTitle: "PeriMedi",
                emptyTitle: "Nothing to take today",
                emptyBody: "none",
                takeAction: "Take",
                stillToTake: "Still to take today",
                doneTitle: "All taken for today"
            ),
            date: day,
            meds: [row],
            nextDate: DateKeys.addDaysKey(day, 1),
            nextMeds: [],
            ack: nil,
            finishedToday: false
        )
        let marked = snapshot.markingTaken(medicationId: "m1", at: now)
        let face = marked?.face(at: now)
        XCTAssertEqual(face?.showsCheck, true)
        XCTAssertEqual(face?.rows.map(\.medicationId), ["m1"])
        XCTAssertEqual(marked?.markingTaken(medicationId: "m1", at: now), nil)
        let later = now.addingTimeInterval(DoseWidgetAck.duration + 0.1)
        XCTAssertEqual(marked?.face(at: later).rows.isEmpty, true)
        XCTAssertEqual(marked?.face(at: later).emptyTitle, "All taken for today")
    }
}
