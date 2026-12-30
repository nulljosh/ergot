import SwiftUI
import XCTest

/// Clicks the real buttons with real mouse events, in a window this test owns and keeps off screen.
/// Nothing leaves the process, so it needs no Accessibility permission; links are caught, not opened.
@MainActor final class ClickTests: XCTestCase {
    final class Panel: NSWindow {
        override var canBecomeKey: Bool { true }
        override var isKeyWindow: Bool { true }
        override func constrainFrameRect(_ r: NSRect, to s: NSScreen?) -> NSRect { r }
    }
    final class Caught { var urls: [URL] = [] }

    static let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    var window: Panel!
    let caught = Caught()
    let account = Account(vault: Vault(read: { nil }, write: { _ in }))  // never the reader's own Keychain
    var tour: Tour?

    override func setUp() async throws {
        for k in UserDefaults.standard.dictionaryRepresentation().keys where k.hasPrefix("fold.") || ["newest", "allFields", "age", "welcomed"].contains(k) {
            UserDefaults.standard.removeObject(forKey: k)
        }
    }
    override func tearDown() async throws { tour?.close(); tour = nil; window?.orderOut(nil); window = nil }

    func store() throws -> Store {
        let at = { Self.root.appendingPathComponent($0) }
        let ledger = try JSONDecoder().decode(Ledger.self, from: Data(contentsOf: at("ledger/ledger.json")))
        let s = Store(preview: try JSONDecoder().decode(Catalog.self, from: Data(contentsOf: at("ledger/discoveries.json"))).discoveries, findings: ledger.rows)
        s.proofs = ledger.proofs ?? []
        s.gene = Gene(try? Data(contentsOf: at("biology/landing/results.json")), try? Data(contentsOf: at("biology/landing/study.json")))
        return s
    }

    func show(_ view: some View, _ w: CGFloat = 1120, _ h: CGFloat = 740) async {
        _ = NSApplication.shared
        let caught = caught
        let root = view.environmentObject(account).environment(\.openURL, OpenURLAction { caught.urls.append($0); return .handled })
        window = Panel(contentRect: tour?.frame ?? NSRect(x: -6000, y: 0, width: w, height: h), styleMask: [.borderless], backing: .buffered, defer: false)
        if tour != nil { window.level = .floating; window.hasShadow = true }
        window.isReleasedWhenClosed = false
        window.contentView = NSHostingView(rootView: root)
        window.orderFrontRegardless()
        // SwiftUI builds its accessibility tree only once something asks for it, as VoiceOver would.
        NSApp.perform(NSSelectorFromString("accessibilitySetValue:forAttribute:"), with: true as NSNumber, with: "AXEnhancedUserInterface")
        await settle(0.8)
    }
    func settle(_ s: Double = 0.45) async { try? await Task.sleep(nanoseconds: UInt64(s * 1e9)) }

    struct Node { let role, says: String, frame: NSRect }

    /// Everything VoiceOver would read, in the window or its open sheet. SwiftUI's nodes answer by name, not by protocol.
    func nodes(_ from: Any? = nil) -> [Node] {
        guard let o = (from ?? (window.attachedSheet ?? window).contentView) as? NSObject else { return [] }
        func ask(_ k: String) -> Any? { o.responds(to: NSSelectorFromString(k)) ? o.value(forKey: k) : nil }
        let says = ["accessibilityLabel", "accessibilityTitle", "accessibilityValue"].compactMap { ask($0) as? String }.filter { !$0.isEmpty }.joined(separator: " | ")
        let me = Node(role: ask("accessibilityRole") as? String ?? "", says: says, frame: (ask("accessibilityFrame") as? NSValue)?.rectValue ?? .zero)
        return [me] + ((ask("accessibilityChildren") as? [Any]) ?? []).flatMap { nodes($0) }
    }
    func sees(_ s: String, file: StaticString = #filePath, line: UInt = #line) {
        let all = nodes().map(\.says)
        XCTAssertTrue(all.contains { $0.contains(s) }, "\"\(s)\" is not on show. On show: \(all.filter { !$0.isEmpty }.map { $0.prefix(60) })", file: file, line: line)
    }
    /// A picture of the window, or of its open sheet, as it really draws. TEST_RUNNER_PICS is a folder.
    func snap(_ name: String) {
        guard let dir = ProcessInfo.processInfo.environment["PICS"], let v = (window.attachedSheet ?? window).contentView, let rep = v.bitmapImageRepForCachingDisplay(in: v.bounds) else { return }
        v.cacheDisplay(in: v.bounds, to: rep)
        try? rep.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: dir + "/" + name + ".png"))
    }
    func wait(for s: String, _ seconds: Double, file: StaticString = #filePath, line: UInt = #line) async {
        let end = Date().addingTimeInterval(seconds)
        while Date() < end, !nodes().contains(where: { $0.says.contains(s) }) { await settle(0.25) }
        sees(s, file: file, line: line)
    }

    /// A left click in the middle of the button that starts with `s`, or any other element that does.
    func click(_ s: String, file: StaticString = #filePath, line: UInt = #line) async {
        let w = window.attachedSheet ?? window!
        let hits = nodes().filter { $0.says.hasPrefix(s) }
        guard let n = hits.first(where: { $0.role == "AXButton" }) ?? hits.first else { return XCTFail("nothing reads \"\(s)\"", file: file, line: line) }
        var f = w.convertFromScreen(n.frame)
        if tour != nil, f.midY < 24 || f.midY > w.contentView!.bounds.height - 24 { await scroll(w, f); f = w.convertFromScreen((nodes().first { $0.says == n.says && $0.role == n.role } ?? n).frame) }
        let p = NSPoint(x: f.midX, y: f.midY)
        if let tour, w.contentView!.bounds.contains(p) { await tour.point(at: w.convertPoint(toScreen: p)) }
        guard w.contentView!.bounds.contains(p) else { return XCTFail("\"\(s)\" is outside the window at \(p)", file: file, line: line) }
        for t in [NSEvent.EventType.leftMouseDown, .leftMouseUp] {
            w.sendEvent(NSEvent.mouseEvent(with: t, location: p, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: w.windowNumber, context: nil, eventNumber: 0, clickCount: 1, pressure: t == .leftMouseDown ? 1 : 0)!)
            await settle(0.05)
        }
        await settle(tour.map { max(0.45, $0.pace * 1.6) } ?? 0.45)
    }

    /// Brings something below the fold into view, by scrolling the column it is in.
    func scroll(_ w: NSWindow, _ f: NSRect) async {
        func views(_ v: NSView) -> [NSScrollView] { ((v as? NSScrollView).map { [$0] } ?? []) + v.subviews.flatMap(views) }
        guard let v = views(w.contentView!).first(where: { let r = $0.convert($0.bounds, to: nil); return r.minX <= f.midX && f.midX <= r.maxX }) else { return }
        let clip = v.contentView, by = w.contentView!.bounds.height / 2 - f.midY
        for _ in 0..<20 {
            clip.scroll(to: NSPoint(x: 0, y: max(0, clip.bounds.minY + by / 20))); v.reflectScrolledClipView(clip)
            await settle(0.02)
        }
        await settle(0.3)
    }

    /// Types into the text field that says `s`, replacing what is there.
    func type(_ text: String, into s: String, file: StaticString = #filePath, line: UInt = #line) async {
        func fields(_ v: NSView) -> [NSTextField] { ((v as? NSTextField).map { [$0] } ?? []) + v.subviews.flatMap(fields) }
        guard let f = fields(window.contentView!).first(where: { $0.isEditable && ($0.placeholderString ?? $0.placeholderAttributedString?.string ?? "").contains(s) }) else { return XCTFail("no field \"\(s)\"", file: file, line: line) }
        window.makeFirstResponder(f)
        f.currentEditor()?.selectAll(nil)
        for c in tour == nil ? [text] : text.map(String.init) {
            (f.currentEditor() as? NSTextView)?.insertText(c, replacementRange: NSRange(location: NSNotFound, length: 0))
            if let tour { await settle(tour.pace * 0.12) }
        }
        await settle(tour.map { max(0.45, $0.pace * 1.6) } ?? 0.45)
    }

    /// Runs something that copies, then puts the reader's own clipboard back.
    func copied(_ work: () async -> Void) async -> String? {
        let board = NSPasteboard.general
        let kept = (board.pasteboardItems ?? []).map { i -> NSPasteboardItem in
            let n = NSPasteboardItem(); for t in i.types { if let d = i.data(forType: t) { n.setData(d, forType: t) } }; return n
        }
        let before = board.changeCount
        await work()
        guard board.changeCount != before else { return nil }
        let got = board.string(forType: .string)
        board.clearContents(); board.writeObjects(kept)
        return got
    }

    func testSidebarAndSort() async throws {
        let s = try store()
        await show(ContentView().environmentObject(s), 1120, 860)
        sees("Change reading age"); sees("146 results")
        for (name, proof) in [("Messages", "Open on OEIS"), ("Reported", "Read the work"), ("OEIS", "Open profile"), ("Proofs", "A proof covers every case"), ("May be new", "Open in the ledger"), ("Try it", "Will you always reach 1"), ("Medicine", "Open in the ledger"), ("Everything", "Open in the ledger")] {
            await click(name); sees(proof)
        }
        await click("All fields"); sees("Show fewer")
        await click("Show fewer"); sees("All fields")
        await click("Top"); sees("Newest")
        await click("Newest"); sees("Top")
    }

    func testFinding() async throws {
        let s = try store(), f = s.list(.all, query: "", newest: false)[1]
        await show(ContentView().environmentObject(s))
        await click(String(f.title.prefix(30)))
        await click("Change reading age"); sees("For age 12"); await click("Close the explanation")
        await click("The exact claim"); await click("The exact claim")
        await click("How it was checked"); sees("How strong it is")
        await click("How it was checked")
        await click(f.ids.count == 1 ? "1 source" : "\(f.ids.count) sources")
        let r = try XCTUnwrap(f.ids.first { $0.page != nil })
        let got = await copied { await self.click("Copy \(r.id)") }
        XCTAssertEqual(got, r.id)
        await click("Open \(r.id) on"); XCTAssertEqual(caught.urls.last, r.page)
        await click(f.ids.count == 1 ? "1 source" : "\(f.ids.count) sources")
        await click("Open in the ledger"); XCTAssertEqual(caught.urls.last, f.source)
    }

    func testMessages() async throws {
        let saved = UserDefaults.standard.dictionary(forKey: "talkMarks")
        defer { UserDefaults.standard.set(saved, forKey: "talkMarks"); UserDefaults.standard.removeObject(forKey: "marksChanged") }
        let s = try store(); s.marks = [:]; s.checked = Date()
        let asked = Note(date: Date(timeIntervalSinceReferenceDate: 100), user: "An Editor", text: "Why this one?")
        for (d, w) in s.discoveries.flatMap({ d in d.watch.indices.map { (d, $0) } }) { s.status["\(d.id)/\(w)"] = .accepted }
        s.seed(); XCTAssertEqual(s.unread, 0)
        await show(ContentView(scope: .messages).environmentObject(s)); sees("all caught up")
        s.status["pp/0"] = .review; s.notes["A399346"] = [asked]; s.marks["in/A332718"] = nil
        await settle(); sees("Needs a reply"); sees("New"); sees("Why this one?"); sees("In review \u{00B7} An Editor"); XCTAssertEqual(s.unread, 2); await settle(0.5); snap("messages-live")
        await click("Mark all read"); XCTAssertEqual(s.unread, 1)  // read, but an editor still waits
        await click("Mark answered"); XCTAssertEqual(s.unread, 0); sees("all caught up")
        // a narrow window has no sidebar, so the count sits by the title and nothing spills
        s.marks["in/A332718"] = nil
        await show(ContentView(scope: .lane("cs")).environmentObject(s), 700, 640); snap("narrow-live")
        let left = try XCTUnwrap(nodes().first { $0.says.hasPrefix("51 results") }); XCTAssertEqual(window.convertFromScreen(left.frame).minX, 24, accuracy: 1)  // the count must not push the header sideways
        await click("Messages, 1 new"); sees("Mark all read")
    }

    /// A reply is written in the app; signed out, sending it asks for a sign-in first and the draft is kept.
    func testReply() async throws {
        let d = UserDefaults.standard, marks = d.dictionary(forKey: "talkMarks")
        defer { d.set(marks, forKey: "talkMarks"); for k in ["oeisSignedIn", "oeisEmail", "draft/A399346"] { d.removeObject(forKey: k) } }
        d.set(false, forKey: "oeisSignedIn"); d.set("", forKey: "oeisEmail"); d.set("", forKey: "draft/A399346")
        let s = try store(); s.checked = Date(); s.status["pp/0"] = .review
        s.notes["A399346"] = [Note(date: Date(timeIntervalSinceReferenceDate: 100), user: "An Editor", text: "Why this one?"), Note(date: Date(timeIntervalSinceReferenceDate: 50), user: OEIS.author, text: "Here is the draft.")]
        await show(ContentView(scope: .messages, picked: "talk/A399346").environmentObject(s)); await settle(0.5)
        sees("Why this one?"); sees("Here is the draft."); sees("You press Save"); snap("reply")
        await type("Because it is new.", into: "Write a reply"); snap("reply-typed")
        await click("Send reply"); await settle(0.6); XCTAssertNotNil(window.attachedSheet); sees("Sign in to OEIS"); snap("sign-in")
        XCTAssertEqual(d.string(forKey: "draft/A399346"), "Because it is new.")
        await click("Close"); await settle(0.6)
        await click("You tab"); sees("Sign in to OEIS"); sees("Sign in to sync"); snap("you")
        await click("Sign in to OEIS"); await settle(0.6); sees("Email me a link"); await click("Close"); await settle(0.6)
        await click("Sign in to sync"); await settle(0.6); sees("Forgot password?"); await click("Close"); await settle(0.6)
        await click("Results tab"); sees("146 results")
    }

    /// The list header at its narrowest, with the longest field name: every label keeps to one line, inside the column.
    func testHeaderFits() async throws {
        await show(ContentView(scope: .lane("cs")).environmentObject(try store()), 690, 640)
        let left = try XCTUnwrap(nodes().first { $0.says.hasPrefix("51 results") }); XCTAssertEqual(window.convertFromScreen(left.frame).minX, 24, accuracy: 1)
        for label in ["Top", "Computer science"] {
            let n = try XCTUnwrap(nodes().first { $0.says.hasPrefix(label) }, label), f = window.convertFromScreen(n.frame)
            XCTAssertLessThan(f.height, 34, label); XCTAssertLessThanOrEqual(f.maxX, 280, label)
        }
    }

    func testAccountForm() async throws {
        await show(ContentView().environmentObject(try store()))
        await click("You tab"); await click("Sign in to sync"); await settle(0.6); sees("You don\u{2019}t need an account to read")
        func press(_ s: String) async throws {  // the sheet has its own "Sign in", behind it the sidebar's
            await click(s); await settle(0.3)
        }
        try await press("Sign in"); sees("Enter your email address."); snap("account-error")
        try await press("Create an account"); sees("I have an account"); window.appearance = NSAppearance(named: .darkAqua); await settle(); snap("account-new-dark"); window.appearance = nil
        try await press("I have an account"); sees("Forgot password?")
        try await press("Close"); XCTAssertNil(window.attachedSheet)
    }

    func testReportAndProofLinks() async throws {
        let s = try store(), d = s.discoveries[0], p = s.proofs[0]
        await show(ContentView(scope: .reported).environmentObject(s))
        await click("Open \(d.watch[0].seq ?? "") on"); XCTAssertEqual(caught.urls.last, d.watch[0].page)
        await click("Read the work"); XCTAssertEqual(caught.urls.last, Link.repo(d.source))
        await click("Proofs")
        for l in p.links { await click(l.name); XCTAssertEqual(caught.urls.last?.absoluteString, l.url) }
    }

    func testTryIt() async throws {
        await show(ContentView(scope: .lab).environmentObject(try store()), 1120, 900)
        sees("111")
        await click("6,171"); sees("261")
        await type("7", into: "Start at"); sees("16")
        await type("x", into: "Start at"); sees("Type a whole number from 1")
        await click("Two primes, one even number"); sees("42 = 5 + 37")
        await click("28"); sees("28 = 5 + 23")
        await type("9", into: "Even number"); sees("Type an even number")
        await click("Simple rules, no way out"); sees("3 of 4 rules hold")
        await click("True"); sees("3 of 4 rules hold")
        await click("One letter, a different protein"); sees("Valine")
        await click("c.20A>G"); sees("Glycine")
        await click("c.21G>A"); sees("same amino acid")
    }

    func testSearch() async throws {
        await show(ContentView().environmentObject(try store()))
        await type("platypus", into: "Search"); sees("prints")
        await type("zzzz", into: "Search"); sees("Nothing matches")
        await click("Clear the search"); sees("Open in the ledger")
    }

    func testNarrowWindow() async throws {
        let s = try store(), f = s.list(.all, query: "", newest: false)[1]
        await show(ContentView().environmentObject(s), 430, 700)
        await click(String(f.title.prefix(30))); sees("Change reading age")
        await click("Back"); sees("Top")
    }

    func testWelcome() async throws {
        var done = 0
        await show(Welcome { done += 1 }, 960, 640)
        await click("Continue"); sees("See how sure we are")
        await click("Continue"); sees("Follow what we report")
        XCTAssertEqual(done, 0)
        await click("Open the ledger"); XCTAssertEqual(done, 1)
        await show(Welcome { done += 1 }, 960, 640)
        await click("Skip"); XCTAssertEqual(done, 2)
    }

    /// The screens that need OEIS itself. TEST_RUNNER_LIVEOEIS=1 turns it on.
    func testLiveOEIS() async throws {
        guard ProcessInfo.processInfo.environment["LIVEOEIS"] != nil else { throw XCTSkip("set TEST_RUNNER_LIVEOEIS=1") }
        let s = try store()
        await show(ContentView(scope: .oeis).environmentObject(s), 1120, 1100)
        for (from, open) in [("Joshua Trommel", "Open profile"), ("More on OEIS", "Send in a sequence"), (nil, "Index")] as [(String?, String)] {
            if let from { await click(from) }
            await click(open)
            XCTAssertNotNil(window.attachedSheet, "\(open) shows no page")
            await click("Open in browser"); XCTAssertEqual(caught.urls.last?.host, "oeis.org")
            await click("Close"); await settle(0.6)
            XCTAssertNil(window.attachedSheet, "Close leaves \(open) up")
        }
        await type("A000108", into: "Search"); await wait(for: "Copy terms", 25)
        let got = await copied { await self.click("Copy terms") }
        XCTAssertEqual(got?.hasPrefix("1,1,2,5,14,42"), true)
        await click("Formulas, "); sees("a(n)")
        await click("Formulas, ")
        await click("Related sequences, ")
        let next = try XCTUnwrap(nodes().first { $0.role == "AXButton" && $0.says.range(of: #"^A\d{6}$"#, options: .regularExpression) != nil }).says
        await click(next); await wait(for: "OEIS \(next)", 25)
        await click("Back"); sees("OEIS A000108")
    }
}
