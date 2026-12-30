import SwiftUI
import XCTest

extension ClickTests {
    /// The whole app, clicked slowly on screen with a pointer and captions. TEST_RUNNER_TOUR=1.0 sets the pace in seconds; 0 rehearses off screen.
    func testTour() async throws {
        guard let pace = ProcessInfo.processInfo.environment["TOUR"].flatMap(Double.init) else { throw XCTSkip("set TEST_RUNNER_TOUR") }
        _ = NSApplication.shared
        let t = Tour(pace: pace); tour = t
        var step = 0
        t.leaving = { [unowned self] in if window != nil { step += 1; snap(String(format: "tour-%02d", step)) } }  // with TEST_RUNNER_PICS, a picture of each screen as the tour leaves it
        let s = try store()
        t.say("Opening. The splash, then the welcome")
        Task { await s.refresh() }
        await show(Entrance { ContentView() }.environmentObject(s).frame(minWidth: 420, minHeight: 560))  // the app sets the same smallest size
        await wait(for: "Every claim", 8); await settle(0.6)
        await click("Continue"); sees("See how sure we are")
        await click("Continue"); sees("Follow what we report")
        await click("Open the ledger"); await wait(for: "Change reading age", 5)

        t.say("Everything: 146 results, strongest first")
        await click("Top"); sees("Newest"); await click("Newest"); sees("Top")
        let f = s.list(.all, query: "", newest: false)[1]
        await click(String(f.title.prefix(30)))
        t.say("How it was checked, and its sources")
        await click("How it was checked"); sees("How strong it is"); await click("How it was checked")
        let sources = f.ids.count == 1 ? "1 source" : "\(f.ids.count) sources", r = try XCTUnwrap(f.ids.first { $0.page != nil })
        await click(sources)
        let got = await copied { await self.click("Copy \(r.id)") }; XCTAssertEqual(got, r.id)
        await click(sources)
        if pace > 0 {
            t.say("Every result in plain words, rewritten for any age")
            await click("Change reading age"); await wait(for: "Written by AI", 120); await settle(pace * 4)
            await click("Close the explanation")
        }
        t.say("Search")
        await type("platypus", into: "Search"); sees("prints")
        await type("zzzz", into: "Search"); sees("Nothing matches")
        await click("Clear the search")

        t.say("Reported: what we sent, checked live")
        await click("Reported"); sees("Read the work")
        await click("292 study results"); sees("ClinicalTrials.gov")

        t.say("Messages: what editors said, live")
        await click("Messages"); await wait(for: "Open on OEIS", 60); sees("on OEIS")
        await click("How long before a simple on-off")
        await click("Open on OEIS"); await settle(pace * 3); XCTAssertNotNil(window.attachedSheet)
        await click("Close"); await settle(0.6)
        await click("OEIS"); await click("Joshua Trommel"); sees("Open profile")
        await click("More on OEIS"); sees("Send in a sequence")
        t.say("Search all of OEIS: the Catalan numbers")
        await type("A000108", into: "Search"); await wait(for: "Copy terms", 25); await settle(pace)
        let terms = await copied { await self.click("Copy terms") }; XCTAssertEqual(terms?.hasPrefix("1,1,2,5,14,42"), true)
        await click("Related sequences, ")
        let next = try XCTUnwrap(nodes().first { $0.role == "AXButton" && $0.says.range(of: #"^A\d{6}$"#, options: .regularExpression) != nil }).says
        await click(next); await wait(for: "OEIS \(next)", 25); await settle(pace)
        await click("Back"); sees("OEIS A000108")
        await click("Clear the search")

        t.say("Proofs, in plain language")
        await click("Proofs"); sees("A proof covers every case")
        let proof = s.proofs[1].title   // read first: Swift 5.9 won't pass actor state into an async call
        await click(proof); sees(proof)
        t.say("May be new: results with no match in print")
        await click("May be new"); sees("Open in the ledger")

        t.say("Try it: Collatz")
        await click("Try it"); await click("6,171"); sees("261")
        await type("97", into: "Start at"); sees("118")
        t.say("Try it: Goldbach")
        await click("Two primes, one even number"); await click("100"); sees("100 = 3 + 97")
        t.say("Try it: a puzzle with no answer")
        await click("Simple rules, no way out"); await click("True"); sees("3 of 4 rules hold")
        t.say("Try it: change one letter of a gene")
        await click("One letter, a different protein"); await click("c.20A>G"); sees("Glycine"); await click("c.21G>A"); sees("same amino acid")

        t.say("Fields")
        await click("All fields"); sees("Show fewer"); await click("Medicine"); sees("Open in the ledger"); await click("Show fewer")
        t.say("Dark and light")
        for look in [NSAppearance.Name.darkAqua, .aqua] { window.appearance = NSAppearance(named: look); await settle(max(0.5, pace * 2)); t.leaving() }
        t.say("A narrow window becomes one column")
        let full = window.frame
        for i in 0...20 { window.setFrame(NSRect(x: full.minX, y: full.minY, width: full.width - (full.width - 430) * CGFloat(i) / 20, height: full.height), display: true); await settle(0.02) }
        await settle(pace)
        let m = s.list(.lane("medicine"), query: "", newest: false)[1]
        await click(String(m.title.prefix(30))); sees("Change reading age"); t.leaving(); await click("Back"); sees("Top")
        window.setFrame(full, display: true)
        t.say("Done: \(testRun?.failureCount ?? 0) problems found"); await settle(pace * 4)
    }
}

/// The pointer and the captions for `testTour`.
@MainActor final class Tour {
    let pace: Double, frame: NSRect
    private let ring: NSWindow, caption: NSWindow, text = NSTextField(labelWithString: "")

    init(pace: Double) {
        self.pace = pace
        let v = pace > 0 ? (NSScreen.main?.visibleFrame ?? .zero) : NSRect(x: -6000, y: 0, width: 1400, height: 960)
        let h = min(900, v.height - 76)
        frame = NSRect(x: v.midX - 560, y: v.minY + 8, width: 1120, height: h)
        func pane(_ r: NSRect) -> NSWindow {
            let w = NSWindow(contentRect: r, styleMask: [.borderless], backing: .buffered, defer: false)
            w.isReleasedWhenClosed = false; w.isOpaque = false; w.backgroundColor = .clear; w.ignoresMouseEvents = true; w.level = .statusBar
            w.contentView!.wantsLayer = true
            return w
        }
        ring = pane(NSRect(x: frame.midX, y: frame.midY, width: 34, height: 34))
        let l = ring.contentView!.layer!
        l.cornerRadius = 17; l.borderWidth = 4; l.borderColor = NSColor.systemOrange.cgColor; l.backgroundColor = NSColor.systemOrange.withAlphaComponent(0.25).cgColor
        caption = pane(NSRect(x: frame.minX, y: frame.maxY + 10, width: frame.width, height: 48))
        let c = caption.contentView!.layer!
        c.cornerRadius = 12; c.backgroundColor = NSColor.black.withAlphaComponent(0.85).cgColor
        text.font = .systemFont(ofSize: 22, weight: .semibold); text.textColor = .white; text.alignment = .center
        text.frame = NSRect(x: 16, y: 9, width: frame.width - 32, height: 30)
        caption.contentView!.addSubview(text)
        if pace > 0 { caption.orderFrontRegardless(); ring.orderFrontRegardless() }
    }
    var leaving: () -> Void = {}
    func say(_ s: String) { leaving(); text.stringValue = s; print("TOUR", s) }
    func point(at p: NSPoint) async {
        let from = ring.frame.origin, to = NSPoint(x: p.x - 17, y: p.y - 17), steps = pace > 0 ? 30 : 1
        for i in 1...steps {
            let k = CGFloat(i) / CGFloat(steps), e = k * k * (3 - 2 * k)
            ring.setFrameOrigin(NSPoint(x: from.x + (to.x - from.x) * e, y: from.y + (to.y - from.y) * e))
            try? await Task.sleep(nanoseconds: UInt64(pace * 0.6 / Double(steps) * 1e9))
        }
        if pace > 0 { ring.orderFrontRegardless() }
        try? await Task.sleep(nanoseconds: UInt64(pace * 0.4 * 1e9))
    }
    func close() { ring.orderOut(nil); caption.orderOut(nil) }
}
