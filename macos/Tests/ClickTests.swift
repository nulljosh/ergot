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
        let root = view.environment(\.openURL, OpenURLAction { caught.urls.append($0); return .handled })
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
        guard let f = fields(window.contentView!).first(where: { $0.isEditable && ($0.placeholderString ?? "").contains(s) }) else { return XCTFail("no field \"\(s)\"", file: file, line: line) }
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
        await show(ContentView().environmentObject(s))
        sees("Explain it simply")
        for (name, proof) in [("Reported", "Read the work"), ("OEIS", "Reply on OEIS"), ("Proofs", "A proof covers every case"), ("Candidates", "Open in the ledger"), ("Try it", "Will you always reach 1"), ("Medicine", "Open in the ledger"), ("Everything", "Open in the ledger")] {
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
        await type("platypus", into: "Search"); sees("latypus")
        await type("zzzz", into: "Search"); sees("Nothing matches")
        await click("Clear the search"); sees("Open in the ledger")
    }

    func testNarrowWindow() async throws {
        let s = try store(), f = s.list(.all, query: "", newest: false)[1]
        await show(ContentView().environmentObject(s), 430, 700)
        await click(String(f.title.prefix(30))); sees("Explain it simply")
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
        await show(ContentView(scope: .oeis).environmentObject(s), 1120, 1000)
        for (from, open) in [(nil, "Reply on OEIS"), ("Joshua Trommel", "Sign in to OEIS"), (nil, "Open profile"), ("More on OEIS", "Send in a sequence"), (nil, "Index")] as [(String?, String)] {
            if let from { await click(from) }
            await click(open)
            XCTAssertNotNil(window.attachedSheet, "\(open) shows no page")
            await click("Open in browser"); XCTAssertEqual(caught.urls.last?.host, "oeis.org")
            await click("Done"); await settle(0.6)
            XCTAssertNil(window.attachedSheet, "Done leaves \(open) up")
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
