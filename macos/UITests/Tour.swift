import XCTest

/// Walks the iPhone app and saves a picture of each screen to SHOTS, with the buttons it could see in labels.txt.
/// It never fails on a missing button: the pictures are the result, and a person reads them.
final class Tour: XCTestCase {
    let app = XCUIApplication()
    let out = ProcessInfo.processInfo.environment["SHOTS"] ?? NSTemporaryDirectory()
    var count = 0
    var seen = ""

    override func setUp() {
        continueAfterFailure = true
        try? FileManager.default.createDirectory(atPath: out, withIntermediateDirectories: true)
    }

    override func tearDown() {
        try? seen.write(toFile: out + "/labels.txt", atomically: true, encoding: .utf8)
    }

    /// One picture, and a line for every button on screen.
    func shot(_ name: String) {
        count += 1
        let file = String(format: "%@/%02d-%@.png", out, count, name)
        try? XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: file))
        let labels = app.buttons.allElementsBoundByIndex.prefix(60).map { $0.label }.filter { !$0.isEmpty }
        seen += "\n== \(name)\n" + labels.joined(separator: "\n") + "\n"
    }

    /// Taps the first button or text with this label, if it shows up in time.
    @discardableResult func tap(_ label: String, wait: TimeInterval = 6) -> Bool {
        let button = app.buttons[label].firstMatch
        if button.waitForExistence(timeout: wait), button.isHittable { button.tap(); return true }
        let text = app.staticTexts[label].firstMatch
        if text.exists, text.isHittable { text.tap(); return true }
        seen += "(no \(label))\n"
        return false
    }

    func pause(_ seconds: TimeInterval) { Thread.sleep(forTimeInterval: seconds) }

    func testTour() {
        app.launch()
        pause(1); shot("splash")
        _ = app.buttons["Continue"].firstMatch.waitForExistence(timeout: 12)
        shot("welcome-1")
        tap("Continue"); pause(1); shot("welcome-2")
        tap("Continue"); pause(1); shot("welcome-3")
        tap("Open the ledger"); pause(3); shot("ledger")

        // the first long label is a result row
        let rows = app.buttons.allElementsBoundByIndex.filter { $0.label.count > 40 && $0.isHittable }
        if let row = rows.first {
            row.tap(); pause(2); shot("result")
            if tap("How it was checked", wait: 3) { pause(1); shot("how-checked") }
            app.swipeUp(); pause(1); shot("result-lower")
            if tap("Change reading age", wait: 3) { pause(4); shot("explained") }
            if tap("Back", wait: 2) { pause(1) }
        }
        shot("list-again")
        for menu in ["Menu", "Fields", "Everything"] where tap(menu, wait: 2) {
            pause(1); shot("menu-" + menu.lowercased()); break
        }

        // the bar along the bottom
        if !tap("Messages tab", wait: 3) { app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Messages,'")).firstMatch.tap() }
        pause(4); shot("messages")
        if let thread = app.buttons.allElementsBoundByIndex.first(where: { $0.label.count > 40 && $0.isHittable }) {
            thread.tap(); pause(2); shot("thread")
            if tap("Back", wait: 2) { pause(1) }
        }
        if tap("You tab") {
            pause(1); shot("you")
            if tap("Sign in to OEIS") { pause(2); shot("oeis-sign-in"); tap("Close"); pause(1) }
            if tap("Sign in to sync") { pause(2); shot("account-sign-in"); tap("Close"); pause(1) }
        }
        tap("Results tab"); pause(1); shot("results-again")

        // the same list after dark
        app.terminate()
        XCUIDevice.shared.appearance = .dark
        app.launchArguments = ["-welcomed", "YES"]
        app.launch(); pause(5); shot("ledger-dark")
        XCUIDevice.shared.appearance = .light
    }
}
