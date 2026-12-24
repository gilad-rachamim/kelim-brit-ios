import SwiftUI
import EventKit
import EventKitUI
import UserNotifications

let royal = Color(red: 0.07, green: 0.18, blue: 0.45)
let sand = Color(red: 0.72, green: 0.54, blue: 0.14)
let mist = Color(red: 0.94, green: 0.96, blue: 0.99)

@main
struct BritApp: App {
    @AppStorage("seenGuide") private var seenGuide = false

    var body: some Scene {
        WindowGroup {
            PathView()
                .fullScreenCover(isPresented: Binding(get: { !seenGuide }, set: { seenGuide = !$0 })) {
                    GuideView { seenGuide = true }.sky()
                }
                .sky()
                .task {
                    #if DEBUG
                    if ProcessInfo.processInfo.environment["UITEST_RESET"] != nil {
                        ["birth", "time", "cesarean", "done", "honors", "chosen"].forEach { UserDefaults.standard.removeObject(forKey: $0) }
                    }
                    #endif
                }
        }
    }
}

extension View {
    func sky() -> some View {
        environment(\.layoutDirection, .rightToLeft)
            .environment(\.locale, Locale(identifier: "he_IL"))
            .preferredColorScheme(.light)
            .tint(royal)
    }
}

let checklist = [
    "לתאם מוהל מוסמך", "לקבוע שעה ומקום", "לוודא מניין", "כיסא אליהו וכרית", "יין לברכה",
    "בגד לתינוק וחיתולים", "לשאול את המוהל מה להכין לחבישה", "להזמין את המשפחה", "לסגור כיבוד לסעודת מצווה", "לבחור שם",
]

let honorRoles = [
    "קוואטרית – מביאה את התינוק", "קוואטר", "מניח על כיסא אליהו", "מרים מכיסא אליהו", "מניח על ברכי הסנדק",
    "סנדק", "מוהל", "מברך את הברכות וקורא את השם", "עומד לברכות",
]

/// הדרך מהלידה עד הברית, מלמעלה למטה: תאריך, שמונה ימים, הכנות וכיבודים.
struct PathView: View {
    @AppStorage("seenGuide") private var seenGuide = false
    @AppStorage("birth") private var birth = 0.0
    @AppStorage("time") private var time = BirthTime.day
    @AppStorage("cesarean") private var cesarean = false
    @AppStorage("chosen") private var chosen = false
    @AppStorage("done") private var done = ""
    @AppStorage("honors") private var honorsData = Data()
    @State private var calendar = false
    @State private var reminder = ""

    private var birthDate: Date { birth == 0 ? Date() : Date(timeIntervalSinceReferenceDate: birth) }
    private var result: BritResult { BritDate.brit(birth: birthDate, time: time, cesarean: cesarean) }
    private var honors: [String: String] { (try? JSONDecoder().decode([String: String].self, from: honorsData)) ?? [:] }
    private var doneSet: Set<String> { Set(done.split(separator: "|").map(String.init)) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    box("מתי נולד?") {
                        DatePicker("תאריך", selection: Binding(get: { birthDate }, set: {
                            birth = $0.timeIntervalSinceReferenceDate
                            chosen = true
                        }), in: ...Date(), displayedComponents: .date)
                        .lineLimit(1).minimumScaleFactor(0.5)
                        .environment(\.calendar, BritDate.gregorian)
                        .environment(\.timeZone, BritDate.gregorian.timeZone)
                        ForEach(BirthTime.allCases) { t in
                            row(t.rawValue, on: time == t, icon: "largecircle.fill.circle") { time = t }
                        }
                        Toggle("נולד בניתוח קיסרי", isOn: $cesarean).accessibilityIdentifier("cesarean")
                        if !chosen {
                            Button { birth = Date().timeIntervalSinceReferenceDate; chosen = true } label: {
                                Text("לחשב את יום הברית").bold().frame(maxWidth: .infinity, minHeight: 40).foregroundStyle(.white)
                            }
                            .buttonStyle(.borderedProminent)
                            .accessibilityIdentifier("compute")
                        }
                    }
                    if chosen {
                        outcome
                        days
                        box("לפני הברית") {
                            ForEach(checklist, id: \.self) { item in
                                row(item, on: doneSet.contains(item), icon: "checkmark.circle.fill") {
                                    var s = doneSet
                                    if s.contains(item) { s.remove(item) } else { s.insert(item) }
                                    done = s.sorted().joined(separator: "|")
                                }
                            }
                        }
                        box("כיבודים") {
                            ForEach(honorRoles, id: \.self) { role in
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(role).font(.subheadline.bold())
                                    TextField("שם המכובד", text: Binding(get: { honors[role] ?? "" }, set: { name in
                                        var h = honors
                                        h[role] = name
                                        honorsData = (try? JSONEncoder().encode(h)) ?? Data()
                                    }))
                                    .textFieldStyle(.roundedBorder)
                                    .accessibilityLabel(role)
                                }
                            }
                            ShareLink(item: summary) {
                                Label("לשלוח למוהל ולמשפחה", systemImage: "square.and.arrow.up").frame(maxWidth: .infinity, minHeight: 40)
                            }
                            .buttonStyle(.bordered)
                        }
                    }
                    Text("כלי לתכנון לפי לוח ארץ ישראל; בכל שאלה למעשה שואלים את המוהל או הרב. מיזם הכלים של גילעד רחמים, בחינם ובלי הרשמה. הפרטים נשארים בטלפון.")
                        .font(.footnote).multilineTextAlignment(.center)
                    HStack(spacing: 24) {
                        Link("כתבו לנו", destination: URL(string: "mailto:info@hakelim.com")!)
                        Link("פרטיות", destination: URL(string: "https://hakelim.com/kelim/pratiut/")!)
                    }
                    .font(.footnote)
                }
                .padding(16)
                .foregroundStyle(royal)
            }
            .scrollDismissesKeyboard(.interactively)
            .background(mist.ignoresSafeArea())
            .navigationTitle("עד הברית")
            .toolbar {
                Button { seenGuide = false } label: { Image(systemName: "questionmark.circle") }
                    .accessibilityLabel("איך זה עובד")
            }
            .sheet(isPresented: $calendar) { EventEditor(date: result.date) }
        }
    }

    private var outcome: some View {
        VStack(spacing: 8) {
            Text("הברית").font(.headline)
            Text(BritDate.hebrewText(result.date)).font(.system(.title, design: .serif).weight(.bold)).multilineTextAlignment(.center)
                .accessibilityIdentifier("britDate")
            Text(BritDate.civilText(result.date)).font(.title3)
            ForEach(result.notes, id: \.self) { Text($0).font(.callout).multilineTextAlignment(.center) }
            Button { calendar = true } label: { Label("להוסיף ליומן", systemImage: "calendar.badge.plus").foregroundStyle(.white) }
                .buttonStyle(.borderedProminent)
            Button { remind() } label: { Label("להזכיר לי יום לפני", systemImage: "bell") }
            if !reminder.isEmpty { Text(reminder).font(.footnote) }
        }
        .frame(maxWidth: .infinity)
        .padding(18)
        .background(.white, in: RoundedRectangle(cornerRadius: 22))
        .overlay(RoundedRectangle(cornerRadius: 22).stroke(sand, lineWidth: 3))
    }

    /// שמונת הימים כשביל של נקודות זהב
    private var days: some View {
        let start = BritDate.add(-7, result.date)
        let today = BritDate.gregorian.startOfDay(for: Date())
        return HStack(spacing: 4) {
            ForEach(0..<8, id: \.self) { i in
                let day = BritDate.gregorian.startOfDay(for: BritDate.add(i, start))
                VStack(spacing: 4) {
                    Circle().fill(day <= today ? sand : .white)
                        .overlay(Circle().stroke(sand, lineWidth: day == today ? 4 : 2))
                        .frame(width: 26, height: 26)
                    Text("\(i + 1)").font(.caption.bold())
                }
                .frame(maxWidth: .infinity)
            }
        }
        .padding(.vertical, 6)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("שמונת הימים עד הברית")
    }

    private var summary: String {
        var lines = ["ברית מילה בעזרת ה׳: \(BritDate.hebrewText(result.date)), \(BritDate.civilText(result.date))"]
        let filled = honorRoles.filter { !(honors[$0] ?? "").isEmpty }
        if !filled.isEmpty {
            lines.append("")
            lines.append("כיבודים:")
            lines += filled.map { "\($0): \(honors[$0]!)" }
        }
        return lines.joined(separator: "\n")
    }

    private func remind() {
        let center = UNUserNotificationCenter.current()
        let when = BritDate.add(-1, result.date)
        center.requestAuthorization(options: [.alert, .sound]) { ok, _ in
            guard ok else {
                Task { @MainActor in reminder = "כדי לקבל תזכורת מאשרים התראות בהגדרות הטלפון." }
                return
            }
            var parts = BritDate.gregorian.dateComponents([.year, .month, .day], from: when)
            parts.hour = 10
            parts.timeZone = BritDate.gregorian.timeZone
            let content = UNMutableNotificationContent()
            content.title = "מחר הברית"
            content.body = "כדאי לעבור על ההכנות והכיבודים."
            content.sound = .default
            center.add(UNNotificationRequest(identifier: "brit", content: content,
                                             trigger: UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)))
            Task { @MainActor in reminder = "נקבעה תזכורת ל-\(BritDate.civilText(when)) בעשר בבוקר." }
        }
    }

    private func box<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title).font(.title3.bold())
            content()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(.white, in: RoundedRectangle(cornerRadius: 18))
    }

    private func row(_ text: String, on: Bool, icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: on ? icon : "circle").foregroundStyle(on ? sand : royal.opacity(0.6))
                Text(text).multilineTextAlignment(.leading)
                Spacer(minLength: 0)
            }
            .frame(minHeight: 32)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(on ? .isSelected : [])
    }
}

/// חלון היומן של אפל – לא צריך הרשאה
struct EventEditor: UIViewControllerRepresentable {
    let date: Date
    @Environment(\.dismiss) private var dismiss

    func makeCoordinator() -> Coordinator { Coordinator(close: dismiss) }

    func makeUIViewController(context: Context) -> EKEventEditViewController {
        let store = EKEventStore()
        let event = EKEvent(eventStore: store)
        event.title = "ברית מילה"
        event.isAllDay = true
        event.startDate = date
        event.endDate = date
        let vc = EKEventEditViewController()
        vc.eventStore = store
        vc.event = event
        vc.editViewDelegate = context.coordinator
        return vc
    }

    func updateUIViewController(_ controller: EKEventEditViewController, context: Context) {}

    final class Coordinator: NSObject, EKEventEditViewDelegate {
        let close: DismissAction
        init(close: DismissAction) { self.close = close }
        func eventEditViewController(_ controller: EKEventEditViewController, didCompleteWith action: EKEventEditViewAction) { close() }
    }
}

/// הדרכה ראשונה: מזל טוב, ושלוש שורות.
struct GuideView: View {
    let finish: () -> Void

    var body: some View {
        ScrollView {
            VStack(spacing: 22) {
                HStack {
                    Spacer()
                    Button("דלג", action: finish)
                }
                Text("מזל טוב!").font(.system(size: 54, weight: .bold, design: .serif)).foregroundStyle(sand)
                Text("כמה פרטים על הלידה, ויש לכם דרך מסודרת עד הברית.").font(.title3).multilineTextAlignment(.center)
                VStack(alignment: .leading, spacing: 18) {
                    Label("יום הברית לפי התאריך העברי", systemImage: "calendar")
                    Label("רשימת הכנות שמסמנים", systemImage: "checklist")
                    Label("חלוקת כיבודים ושליחה למוהל", systemImage: "person.2")
                }
                .font(.title3.bold())
                Text("תזכורת נקבעת רק אם תבקשו.")
                Button(action: finish) {
                    Text("מתחילים").font(.title3.bold()).frame(maxWidth: .infinity, minHeight: 48).foregroundStyle(.white)
                }
                .buttonStyle(.borderedProminent)
                .accessibilityIdentifier("guideDone")
            }
            .padding(24)
            .foregroundStyle(royal)
        }
        .background(mist.ignoresSafeArea())
    }
}
