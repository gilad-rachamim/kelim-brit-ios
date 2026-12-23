import Foundation

enum BirthTime: String, Codable, CaseIterable, Identifiable {
    case day = "ביום, לפני השקיעה"
    case twilight = "בין השקיעה לצאת הכוכבים"
    case night = "אחרי צאת הכוכבים"
    var id: String { rawValue }
}

struct BritResult: Equatable {
    let date: Date
    let notes: [String]
}

/// חישוב לתכנון לפי לוח ארץ ישראל. בכל ספק – המוהל או הרב קובעים.
enum BritDate {
    static let gregorian: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "Asia/Jerusalem")!
        return c
    }()

    static let hebrew: Calendar = {
        var c = Calendar(identifier: .hebrew)
        c.timeZone = TimeZone(identifier: "Asia/Jerusalem")!
        c.locale = Locale(identifier: "he_IL")
        return c
    }()

    static func add(_ days: Int, _ date: Date) -> Date { gregorian.date(byAdding: .day, value: days, to: date)! }
    static func isShabbat(_ date: Date) -> Bool { gregorian.component(.weekday, from: date) == 7 }

    /// יום טוב בארץ ישראל. בלוח העברי של אפל תשרי הוא חודש 1, ניסן 8, סיוון 10
    static func isYomTov(_ date: Date) -> Bool {
        let c = hebrew.dateComponents([.month, .day], from: date)
        switch (c.month!, c.day!) {
        case (1, 1), (1, 2), (1, 10), (1, 15), (1, 22), (8, 15), (8, 21), (10, 6): return true
        default: return false
        }
    }

    /// birth: תאריך הלידה הלועזי לפי השעון (עד חצות)
    static func brit(birth: Date, time: BirthTime, cesarean: Bool) -> BritResult {
        let noon = gregorian.date(bySettingHour: 12, minute: 0, second: 0, of: birth)!
        // בין השמשות: סופרים מהיום המאוחר מבין השניים
        let counted = time == .day ? noon : add(1, noon)
        var date = add(7, counted)
        var notes: [String] = []
        if time == .twilight { notes.append("לידה בין השמשות היא ספק, לכן הספירה מהיום המאוחר. חשוב לברר עם המוהל את שעת הלידה המדויקת.") }
        if time == .twilight || cesarean {
            var moved = false
            while isShabbat(date) || isYomTov(date) { date = add(1, date); moved = true }
            if moved { notes.append("\(cesarean ? "לידה בניתוח" : "לידה בספק") אינה דוחה שבת ויום טוב, ולכן הברית נדחית.") }
        } else if isShabbat(date) {
            notes.append("ברית בזמנה נערכת גם בשבת. מתאמים מוהל שמגיע ברגל.")
        } else if isYomTov(date) {
            notes.append("ברית בזמנה נערכת גם ביום טוב.")
        }
        notes.append("בריאות התינוק קודמת: צהבת, משקל או כל חשש – דוחים לפי הרופא והמוהל.")
        return BritResult(date: date, notes: notes)
    }

    static func hebrewText(_ date: Date) -> String {
        let f = DateFormatter()
        f.calendar = hebrew
        f.timeZone = hebrew.timeZone
        f.locale = Locale(identifier: "he_IL")
        f.dateFormat = "EEEE, d בMMMM"
        return f.string(from: date)
    }

    static func civilText(_ date: Date) -> String {
        let f = DateFormatter()
        f.calendar = gregorian
        f.timeZone = gregorian.timeZone
        f.locale = Locale(identifier: "he_IL")
        f.dateFormat = "d בMMMM yyyy"
        return f.string(from: date)
    }
}
