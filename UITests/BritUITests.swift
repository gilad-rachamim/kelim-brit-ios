import XCTest

final class BritUITests: XCTestCase {
    private var app = XCUIApplication()

    override func setUp() { continueAfterFailure = true }

    private func launch() {
        // הווים נקראים באפליקציה רק בתוך #if DEBUG
        app.launchEnvironment = ["UITEST_RESET": "1"]
        // מדלג על מדריך הפתיחה (@AppStorage("seenGuide"))
        app.launchArguments = ["-seenGuide", "YES"]
        app.launch()
    }

    private func shot(_ name: String) {
        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        a.name = name
        a.lifetime = .keepAlways
        add(a)
    }

    private func audit(_ name: String) {
        shot(name)
        do {
            try app.performAccessibilityAudit { issue in
                print("AUDIT \(name): \(issue.compactDescription) | \(issue.element?.label ?? "-")")
                return true // מדווחים, לא מפילים
            }
        } catch { print("AUDIT \(name): failed to run \(error)") }
    }

    private func has(_ part: String, _ wait: TimeInterval = 20) -> Bool {
        app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", part)).firstMatch.waitForExistence(timeout: wait)
    }

    private func tap(_ label: String) {
        let button = app.buttons[label].firstMatch
        XCTAssertTrue(button.waitForExistence(timeout: 15), "missing button \(label)")
        for _ in 0..<5 where !button.isHittable { app.swipeUp() }
        button.tap()
    }

    func testFirstRunGuide() {
        app.launchArguments = ["-seenGuide", "NO"]
        app.launch()
        audit("0-guide")
    }

    func testComputeAndHonors() {
        launch()
        audit("1-start")
        tap("compute")
        XCTAssertTrue(app.staticTexts["britDate"].waitForExistence(timeout: 10))
        audit("2-date")
        app.swipeUp()
        shot("3-list")
        app.swipeUp()
        app.swipeUp()
        shot("4-honors")
    }
}
