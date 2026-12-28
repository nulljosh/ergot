import SwiftUI
import XCTest

/// Pictures of every screen, for looking at. Not a check.
extension ErgotTests {
    // Renders every screen to PNG without launching the app, for a look before anyone sees it.
    // TEST_RUNNER_SHOT=<folder> TEST_RUNNER_CATALOG=<discoveries.json> TEST_RUNNER_LEDGER=<ledger.json>
    @MainActor func testShot() async throws {
        let env = ProcessInfo.processInfo.environment
        guard let out = env["SHOT"] else { throw XCTSkip("set TEST_RUNNER_SHOT") }
        let all = try JSONDecoder().decode(Catalog.self, from: Data(contentsOf: URL(fileURLWithPath: env["CATALOG"]!))).discoveries
        let rows = try JSONDecoder().decode(Ledger.self, from: Data(contentsOf: URL(fileURLWithPath: env["LEDGER"]!))).rows
        let store = Store(preview: all, findings: rows)
        for d in all {
            for (i, w) in d.watch.enumerated() {
                store.status["\(d.id)/\(i)"] = w.kind == "oeis" ? .review : .wrong((w.outcomes ?? []).count, of: (w.outcomes ?? []).count)
            }
        }
        store.checked = Date()
        if env["STORE"] != nil { store.status = [:] }  // a status that can't be read must not fall back to the made-up one
        if env["FILM"] != nil || env["STORE"] != nil {  // the film and the store show live statuses and comments, never made-up ones
            let live = await store.refresh()
            if env["STORE"] != nil { XCTAssertTrue(live, "store pictures need the network") }
        }
        if let saved = env["OEIS"], let html = try? String(contentsOfFile: saved) { store.notes["A399346"] = OEIS.notes(html) }
        store.profile = Profile(name: OEIS.author, bio: "Independent developer in Vancouver running a small open math and physics lab that checks results by computation")
        store.gene = Gene(try? Data(contentsOf: Self.root.appendingPathComponent("biology/landing/results.json")), try? Data(contentsOf: Self.root.appendingPathComponent("biology/landing/study.json")))
        store.proofs = try JSONDecoder().decode(Ledger.self, from: Data(contentsOf: URL(fileURLWithPath: env["LEDGER"]!))).proofs ?? []
        let account = Account(vault: Vault(read: { nil }, write: { _ in }))
        let finder = Finder()
        if let saved = env["ENTRY"] { finder.found = try OEIS.sequences(Data(contentsOf: URL(fileURLWithPath: saved))) }
        let sample = "Sample text, only for this picture. It shows where the plain-English version of a result sits on the page."
        let shots: [(String, CGFloat, CGFloat, Bool, AnyView)] = [
            ("wide", 1120, 740, false, AnyView(ContentView())),
            ("dark", 1120, 740, true, AnyView(ContentView(scope: .lane("cs")))),
            ("messages", 1120, 740, false, AnyView(ContentView(scope: .messages))),
            ("messages-medium", 700, 640, true, AnyView(ContentView(scope: .messages))),
            ("header", 690, 500, false, AnyView(ContentView(scope: .lane("cs")))),
            ("oeis", 1120, 740, false, AnyView(ContentView(scope: .oeis))),
            ("profile", 1120, 740, true, AnyView(ContentView(scope: .oeis, picked: "oeis/profile"))),
            ("medium", 820, 700, false, AnyView(ContentView(scope: .reported))),
            ("small-list", 430, 700, false, AnyView(ContentView())),
            ("small-page", 430, 700, true, AnyView(ContentView(reading: true))),
            ("explain", 680, 740, false, AnyView(FindingDetail(f: rows[0], sample: sample).background(Theme.bg).foregroundStyle(Theme.text))),
            ("collatz", 1120, 820, false, AnyView(ContentView(scope: .lab))),
            ("goldbach", 1120, 740, true, AnyView(ContentView(scope: .lab, picked: "try/goldbach"))),
            ("sat", 430, 740, false, AnyView(ContentView(scope: .lab, picked: "try/sat", reading: true))),
            ("gene", 1120, 820, false, AnyView(ContentView(scope: .lab, picked: "try/gene"))),
            ("proofs", 1120, 740, true, AnyView(ContentView(scope: .proved))),
            ("tools", 1120, 740, false, AnyView(ContentView(scope: .oeis, picked: "oeis/more"))),
            ("entry", 1120, 820, false, AnyView(ContentView(scope: .oeis, query: "1,1,2,5,14,42", finder: finder))),
            ("splash", 700, 500, true, AnyView(Splash(step: 1))),
            ("splash-end", 700, 500, true, AnyView(Splash(step: 5))),
            ("welcome0", 960, 640, true, AnyView(Welcome(page: 0) {})),
            ("welcome1", 420, 560, true, AnyView(Welcome(page: 1) {})),
        ]
        func save(_ name: String, _ w: CGFloat, _ h: CGFloat, _ dark: Bool, _ view: AnyView, scale: CGFloat = 1.5, opaque: Bool = false) throws {
            let r = ImageRenderer(content: view.environmentObject(store).environmentObject(account).environment(\.colorScheme, dark ? .dark : .light).frame(width: w, height: h))
            r.scale = scale
            r.isOpaque = opaque
            var image: CGImage?
            NSAppearance(named: dark ? .darkAqua : .aqua)!.performAsCurrentDrawingAppearance { image = r.cgImage }
            let rep = NSBitmapImageRep(cgImage: try XCTUnwrap(image))
            try rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: out + "/" + name + ".png"))
        }
        for (name, w, h, dark, view) in shots { try save(name, w, h, dark, view) }
        // The "How it was checked" steps, open, in both looks.
        UserDefaults.standard.set(true, forKey: "fold.checked")
        for dark in [false, true] {
            try save(dark ? "checked-dark" : "checked", 680, 1180, dark, AnyView(FindingDetail(f: rows[0]).background(Theme.bg).foregroundStyle(Theme.text)))
        }
        UserDefaults.standard.removeObject(forKey: "fold.checked")

        // Mac App Store pictures, with TEST_RUNNER_STORE=1: 2560 x 1600 and no transparency, as the store asks.
        if env["STORE"] != nil {
            let pages: [(String, Bool, ContentView)] = [
                ("store-1-ledger", false, ContentView()),
                ("store-2-reported", false, ContentView(scope: .reported)),
                ("store-3-messages", false, ContentView(scope: .messages)),
                ("store-4-try", false, ContentView(scope: .lab)),
                ("store-5-proved", true, ContentView(scope: .proved)),
            ]
            for (name, dark, page) in pages { try save(name, 1280, 800, dark, AnyView(page), scale: 2, opaque: true) }
        }

        // Frames for the demo film: FILM is a folder; each name is "<order>-<milliseconds>". scripts/film.sh joins them.
        guard let film = env["FILM"] else { return }
        var n = 0
        func frame(_ ms: Int, _ dark: Bool, _ view: some View, w: CGFloat = 1120) throws {
            n += 1
            try save("../" + (film as NSString).lastPathComponent + "/" + String(format: "%03d-%d", n, ms), w, 740, dark, AnyView(view))
        }
        try frame(2600, false, ContentView())
        try frame(2400, false, ContentView(scope: .lane("medicine")))
        try frame(2600, false, ContentView(scope: .oeis))
        try frame(2400, false, ContentView(query: "magnets"))
        try frame(2800, false, ContentView(scope: .lab))
        try frame(2400, false, ContentView(scope: .proved))
        for w in stride(from: CGFloat(1120), through: 430, by: -30) { try frame(60, false, ContentView(), w: w) }
        try frame(900, false, ContentView(), w: 430)
        for w in stride(from: CGFloat(430), through: 1120, by: 30) { try frame(60, true, ContentView(), w: w) }
        try frame(2200, true, ContentView())
        for i in 0..<5 { try frame(300, true, Splash(step: i)) }
        try frame(1200, true, Splash(step: 5))
    }
}
