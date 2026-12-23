import XCTest
@testable import Brit

final class BritTests: XCTestCase {
    func testStoreRequirements() {
        let info = Bundle.main.infoDictionary ?? [:]
        XCTAssertFalse((info["CFBundleDisplayName"] as? String ?? "").isEmpty)
        // אפל דוחה העלאה בלי ארבעת הכיוונים
        XCTAssertEqual((info["UISupportedInterfaceOrientations"] as? [String])?.count, 4)
    }

    private func day(_ y: Int, _ m: Int, _ d: Int) -> Date {
        BritDate.gregorian.date(from: DateComponents(year: y, month: m, day: d, hour: 12))!
    }

    private func check(_ birth: Date, _ time: BirthTime, _ csec: Bool, _ expected: Date, line: UInt = #line) {
        XCTAssertTrue(BritDate.gregorian.isDate(BritDate.brit(birth: birth, time: time, cesarean: csec).date, inSameDayAs: expected), line: line)
    }

    func testEighthDay() {
        check(day(2026, 12, 7), .day, false, day(2026, 12, 14))     // יום שני
        check(day(2026, 12, 7), .night, false, day(2026, 12, 15))
        check(day(2026, 12, 7), .twilight, false, day(2026, 12, 15))
    }

    func testShabbatRules() {
        // 12.12.2026 שבת
        check(day(2026, 12, 12), .day, false, day(2026, 12, 19))     // בזמנה, בשבת
        check(day(2026, 12, 12), .day, true, day(2026, 12, 20))      // קיסרי נדחה
        check(day(2026, 12, 11), .twilight, false, day(2026, 12, 20)) // ערב שבת בין השמשות
    }

    func testRoshHashana() {
        // א׳ תשרי תשפ״ז = 12.9.2026 (שבת), ב׳ = 13.9
        XCTAssertTrue(BritDate.isYomTov(day(2026, 9, 12)))
        check(day(2026, 9, 5), .day, true, day(2026, 9, 14))
        XCTAssertTrue(BritDate.isYomTov(day(2027, 4, 22)))           // ט״ו בניסן תשפ״ז
        XCTAssertTrue(BritDate.isYomTov(day(2027, 6, 11)))           // שבועות תשפ״ז
    }
}
