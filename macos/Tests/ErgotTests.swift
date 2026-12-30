import SwiftUI
import WebKit
import XCTest

final class ErgotTests: XCTestCase {
    func fixture() throws -> Data {
        try Data(contentsOf: Bundle(for: Self.self).url(forResource: "NCT00288912", withExtension: "json")!)
    }

    // The saved NCT00288912 payload still posts the lost sign; a copy with it restored reads fixed.
    func testRegistry() throws {
        let data = try fixture()
        XCTAssertEqual(Check.ctgov(data, outcomes: [1], key: "ciUpperLimit", bad: "0.2"), .wrong(1, of: 1))
        let mended = String(decoding: data, as: UTF8.self).replacingOccurrences(of: "\"ciUpperLimit\": \"0.2\"", with: "\"ciUpperLimit\": \"-0.2\"")
        XCTAssertNotEqual(mended, String(decoding: data, as: UTF8.self))
        XCTAssertEqual(Check.ctgov(Data(mended.utf8), outcomes: [1], key: "ciUpperLimit", bad: "0.2"), .fixed)
        XCTAssertEqual(Check.ctgov(Data("{}".utf8), outcomes: [1], key: "ciUpperLimit", bad: "0.2"), .offline)
    }

    func testOEIS() {
        XCTAssertEqual(Check.oeis(seq: "A399346", drafts: "<a>A399346</a>", entry: ""), .review)
        XCTAssertEqual(Check.oeis(seq: "A399346", drafts: "", entry: "a(38)-a(130) from Joshua Trommel"), .accepted)
        XCTAssertEqual(Check.oeis(seq: "A399346", drafts: "", entry: "Michel Marcus"), .pending)
    }

    func testSummary() {
        let w = Watch(kind: "ctgov", outcomes: [1, 2])
        XCTAssertEqual(Check.summary([w, w], [.wrong(1, of: 2), .fixed]), .wrong(1, of: 4))
        XCTAssertEqual(Check.summary([w], [.fixed]), .fixed)
        XCTAssertNil(Check.summary([], []))
    }

    // The ledger the app bundles decodes, and the library scopes split it the way the sidebar says.
    func testLedger() throws {
        let url = URL(fileURLWithPath: #filePath).deletingLastPathComponent().appendingPathComponent("../../ledger/ledger.json")
        let rows = try JSONDecoder().decode(Ledger.self, from: Data(contentsOf: url)).rows
        XCTAssertGreaterThan(rows.count, 100)
        XCTAssertEqual(Set(rows.map(\.id)).count, rows.count, "ids are unique")
        XCTAssertTrue(rows.allSatisfy { Finding.kinds.contains($0.kind) })
        let proved = rows.filter { Scope.proved.holds($0) }
        XCTAssertTrue(proved.allSatisfy { $0.kind == "machine-checked" || $0.kind == "written" })
        XCTAssertTrue(rows.contains { $0.ids.contains { $0.id == "A386859" } })
        XCTAssertTrue(rows.first { $0.ids.contains { $0.id == "A386859" } }!.matches("a386859"))
        XCTAssertFalse(rows[0].matches("zzzz-not-in-any-row"))
    }

    // The Fieldbook list the app bundles: 92 fields, each once, with its question and source; a started field names its lane.
    func testFieldbook() throws {
        let url = URL(fileURLWithPath: #filePath).deletingLastPathComponent().appendingPathComponent("../../ledger/fields.json")
        let fields = try JSONDecoder().decode(Fieldbook.self, from: Data(contentsOf: url)).fields
        XCTAssertEqual(fields.count, 92)
        XCTAssertEqual(Set(fields.map(\.name)).count, 92, "names are unique")
        XCTAssertTrue(fields.allSatisfy { $0.question.hasSuffix("?") && !$0.source.isEmpty })
        XCTAssertEqual(fields.first?.domain, "Physics")
        XCTAssertEqual(fields.first { $0.name == "Nuclear physics" }?.lane, "physics")
        XCTAssertNil(fields.first { $0.name == "Algebra" }?.lane)
    }

    // The app's own path to the explain service, run only when asked: TEST_RUNNER_LIVE=1 TEST_RUNNER_LEDGER=<ledger.json>
    @MainActor func testLiveExplain() async throws {
        let env = ProcessInfo.processInfo.environment
        guard env["LIVE"] != nil else { throw XCTSkip("set TEST_RUNNER_LIVE") }
        let f = try JSONDecoder().decode(Ledger.self, from: Data(contentsOf: URL(fileURLWithPath: env["LEDGER"]!))).rows.first { $0.title.hasPrefix("Impossible ages") }!
        let text = try await Store.explain(f, age: 10)
        XCTAssertGreaterThan(text.count, 100)
        do { _ = try await Store.explain(f, age: 3); XCTFail("age 3 was accepted") } catch let e as Store.Refusal { XCTAssertTrue(e.message.contains("5 to 99"), e.message) }
        let store = Store(preview: [], findings: [f])
        let through = await store.refresh()
        XCTAssertTrue(through); XCTAssertGreaterThan(store.findings.count, 100)
        XCTAssertFalse(store.talks.isEmpty); XCTAssertFalse(store.profile?.bio.isEmpty ?? true)
    }

    func testOEISNotes() throws {
        func note(_ d: String, _ t: String, _ u: String, _ x: String) -> String { "<div class=discussnote>\n<div class=date>\(d)</div>\n <div class=time>\(t)</div>\n<pre class=note><span class=user>\(u)</span>: \(x)</pre></div>" }
        let now = ISO8601DateFormatter().date(from: "2026-12-13T12:00:00Z")!
        let a = note("Mon Dec 07", "23:01", "An Editor", "Is &#34;a(n) &lt;= 5&#34; clear?"), b = note("Tue Dec 08", "00:28", OEIS.author, "Yes"), r = note("Wed Dec 09", "02:00", OEIS.robot, "Reminder")
        XCTAssertEqual(OEIS.notes(a + a, now: now).map(\.text), ["Is \"a(n) <= 5\" clear?"])
        XCTAssertTrue(OEIS.waiting(OEIS.notes(a + r, now: now)))
        XCTAssertFalse(OEIS.waiting(OEIS.notes(b + a + r, now: now)))
        XCTAssertFalse(OEIS.waiting(OEIS.notes(a + note("", "23:40", OEIS.author, "Yes"), now: now)))  // the same day again: OEIS leaves the date blank
        XCTAssertEqual(OEIS.notes(note("Thu Dec 18", "10:00", "x", "y"), now: now).first.map { Calendar(identifier: .gregorian).component(.year, from: $0.date) }, 2025)
        XCTAssertEqual(OEIS.notes("<html>changed</html>", now: now), [])
        XCTAssertEqual(OEIS.bio("<div class=\"mw-content-ltr mw-parser-output\" lang=\"en\"><p>A &amp; B</p></div>"), "A & B")
        XCTAssertFalse(OEIS.valid("A1/../x"))
    }

    @MainActor func testTalkMarks() throws {
        let saved = UserDefaults.standard.dictionary(forKey: "talkMarks")
        defer { UserDefaults.standard.set(saved, forKey: "talkMarks") }
        let watch = Watch(kind: "oeis", seq: "A000001")
        let store = Store(preview: [Discovery(id: "d", lane: "cs", title: "T", plain: "", level: "", date: "", source: "", watch: [watch])])
        store.marks = [:]
        let first = Note(date: Date(timeIntervalSinceReferenceDate: 100), user: "An Editor", text: "Why?")
        store.notes["A000001"] = [first]
        let t = { store.talks[0] }  // read again after each change
        XCTAssertTrue(t().unread); XCTAssertTrue(t().waiting)
        store.mark(t(), read: true); XCTAssertFalse(t().unread); XCTAssertTrue(t().waiting)
        store.mark(t(), addressed: true); XCTAssertTrue(t().addressed); XCTAssertFalse(t().waiting)
        store.notes["A000001"] = [first, Note(date: Date(timeIntervalSinceReferenceDate: 200), user: "An Editor", text: "And?")]
        XCTAssertTrue(t().unread); XCTAssertTrue(t().waiting); XCTAssertFalse(t().addressed)
        XCTAssertEqual(OEIS.message("Sean A. Irvine").absoluteString, "https://oeis.org/wiki/User_talk:Sean_A._Irvine")
        XCTAssertTrue(WebSheet.allowed(OEIS.message("Zo\u{00E9} ?#")))
        // the first look is silent, then only a newer word from someone else is told
        store.marks = [:]
        XCTAssertEqual(Alerts.fresh([t()], told: nil).count, 0); XCTAssertEqual(Alerts.fresh([t()], told: ["A000001": 100]).count, 1); XCTAssertEqual(Alerts.fresh([t()], told: ["A000001": 200]).count, 0)
        XCTAssertEqual(OEIS.newMessage("Sean A. Irvine").absoluteString, "https://oeis.org/wiki/User_talk:Sean_A._Irvine?action=edit&section=new")
        XCTAssertNotNil(OEIS.link(pasted: " https://oeis.org/auth?token=1 \n"))
        for bad in ["http://oeis.org/auth", "https://oeis.org.evil.com/auth", "javascript:alert(1)", ""] { XCTAssertNil(OEIS.link(pasted: bad), bad) }
    }

    /// The reply goes in the discussion box and never in a box that edits the sequence; the email goes in the sign-in form.
    @MainActor func testScriptsFillOnlyTheRightBox() async throws {
        let v = WKWebView()
        func run(_ html: String, _ script: String, _ args: [String: String], _ read: String) async throws -> (Bool, String) {
            v.loadHTMLString(html, baseURL: nil)
            repeat { try await Task.sleep(nanoseconds: 50_000_000) } while v.isLoading
            let ok = try await v.callAsyncJavaScript(script, arguments: args, in: nil, contentWorld: .defaultClient) as? Bool
            return (ok ?? false, try await v.evaluateJavaScript(read) as? String ?? "")
        }
        let say = ["text": "Fixed, \"thanks\" </textarea>", "subject": "A000001"], all = "[...document.querySelectorAll('textarea')].map(t => t.value).join('|')"
        let edit = "<table><tr><td>COMMENTS</td><td><textarea name=Comments></textarea></td></tr><tr><td>DATA</td><td><textarea name=Data></textarea></td></tr>"
        var r = try await run(edit + "<tr><td>Discussion</td><td><textarea name=x></textarea></td></tr></table>", OEIS.fill, say, all)
        XCTAssertTrue(r.0); XCTAssertEqual(r.1, "||" + say["text"]!)
        r = try await run(edit + "</table>", OEIS.fill, say, all); XCTAssertFalse(r.0); XCTAssertEqual(r.1, "|")
        r = try await run("<input id=wpSummary><textarea id=wpTextbox1></textarea>", OEIS.fill, say, all + " + document.getElementById('wpSummary').value"); XCTAssertTrue(r.0); XCTAssertEqual(r.1, say["text"]! + "A000001")
        r = try await run("<textarea name=discussion>half written</textarea>", OEIS.fill, say, all); XCTAssertFalse(r.0); XCTAssertEqual(r.1, "half written")
        r = try await run("<form onsubmit='document.title = document.getElementById(\"signin-email\").value; return false'><input type=email id=signin-email></form>", OEIS.mail, ["email": "a@b.co"], "document.title")
        XCTAssertTrue(r.0); XCTAssertEqual(r.1, "a@b.co")
    }

    /// Off by default: asks this device's own model. TEST_RUNNER_LIVEPLAIN=1.
    func testLivePlainWords() async throws {
        try XCTSkipUnless(ProcessInfo.processInfo.environment["LIVEPLAIN"] != nil)
        for s in ["https://github.com/nulljosh/labs/blob/main/noema/cs/halters.c goes to a 404 page", "I don't think this is notable enough on its own; consider merging it as a comment in A004147 and recycling this draft.", "Please add a b-file and change the offset to 1,2."] {
            let said = await PlainWords.explain(s); print("PLAIN", said ?? "nil"); XCTAssertNotNil(said)
        }
    }

    func testAccountWords() {
        XCTAssertNotNil(Account.fault(email: "nobody", password: "longenough", new: false))
        XCTAssertNotNil(Account.fault(email: "a@b.ca", password: "", new: false))
        XCTAssertNotNil(Account.fault(email: "a@b.ca", password: "short", new: true))
        XCTAssertNil(Account.fault(email: "a@b.ca", password: "short", new: false))  // an old password may be shorter
        XCTAssertNil(Account.fault(email: "a@b.ca", password: "longenough", new: true))
        XCTAssertEqual(Account.say(400, "Email not confirmed"), "Open the link we emailed you first, then sign in.")
        XCTAssertFalse(Account.say(500, "D1_ERROR: no such table").contains("D1"))
    }

    /// Against a local jaybulb-api only: TEST_RUNNER_API=http://localhost:8787 TEST_RUNNER_API_USER=email TEST_RUNNER_API_PASS=password.
    @MainActor func testAccountSync() async throws {
        let env = ProcessInfo.processInfo.environment
        guard let api = env["API"].flatMap(URL.init(string:)), api.host == "localhost", let user = env["API_USER"], let pass = env["API_PASS"] else { throw XCTSkip("set TEST_RUNNER_API") }
        let keep = ["talkMarks", "marksOwner", "marksChanged"].map { ($0, UserDefaults.standard.object(forKey: $0)) }
        defer { for (k, v) in keep { UserDefaults.standard.set(v, forKey: k) } }
        for (k, _) in keep { UserDefaults.standard.removeObject(forKey: k) }
        var kept: Data?
        let account = Account(api: api, vault: Vault(read: { kept }, write: { kept = $0 }))
        await account.signIn(user, "wrong password"); XCTAssertTrue(account.failed); XCTAssertFalse(account.signedIn)
        await account.signIn(user, pass); XCTAssertEqual(account.email, user, account.message ?? "")
        XCTAssertEqual(Account(api: api, vault: Vault(read: { kept }, write: { _ in })).email, user)  // still signed in after a relaunch
        let a = Store(preview: []); a.marks = ["read/A000001": 5]
        await a.sync(account)
        var there = try await account.marks(); XCTAssertEqual(there?["read/A000001"], 5)
        UserDefaults.standard.removeObject(forKey: "marksOwner")  // a second device, signing in for the first time
        let b = Store(preview: []); b.marks = ["read/A000002": 7]
        await b.sync(account); XCTAssertEqual(b.marks, ["read/A000001": 5, "read/A000002": 7])
        b.marks["read/A000001"] = nil; UserDefaults.standard.set(true, forKey: "marksChanged")  // marked unread
        await b.sync(account); await a.sync(account)
        there = try await account.marks(); XCTAssertEqual(there, ["read/A000002": 7]); XCTAssertEqual(a.marks, there)
        await account.signOut(); XCTAssertFalse(account.signedIn); XCTAssertNil(kept)
    }

    func testLinksAndWebSheetStaySafe() {
        XCTAssertNil(Link.safe("file:///etc/passwd")); XCTAssertNil(Link.safe("javascript:alert(1)")); XCTAssertNil(Link.safe(""))
        XCTAssertEqual(Link.repo("ledger/a b?.md").absoluteString, "https://github.com/nulljosh/ergot/blob/main/ledger/a%20b%3F.md")
        for bad in ["http://oeis.org/login", "https://oeis.org.evil.com/", "https://evil.com/oeis.org", "https://notgithub.com/"] { XCTAssertFalse(WebSheet.allowed(URL(string: bad)!), bad) }
        for good in ["https://oeis.org/login", "https://github.com/login"] { XCTAssertTrue(WebSheet.allowed(URL(string: good)!), good) }
    }

    func testRank() {
        func f(_ id: String, _ kind: String, _ date: String, _ title: String, ids: [Ref] = []) -> Finding {
            Finding(id: id, date: date, lane: "cs", title: title, claim: "claim", level: "", kind: kind, check: "", literature: "", status: "", file: "", ids: ids)
        }
        let now = Days.iso.date(from: "2026-12-13")!, ref = Ref(kind: "oeis", id: "A399346", url: "")
        let all = [f("note", "note", "2026-12-12", "A note"), f("old", "observed", "2026-09-01", "Old"), f("proof", "machine-checked", "2026-10-28", "Proof"), f("new", "candidate", "2026-10-28", "Platypus", ids: [ref])]
        let order = { (q: String, newest: Bool) in Rank.sort(all, query: q, reported: ["A399346"], newest: newest, now: now).map(\.id) }
        XCTAssertEqual(order("", false), ["new", "proof", "note", "old"])
        XCTAssertEqual(order("", true).first, "note")
        XCTAssertEqual(order("a399346", false), ["new"])
        XCTAssertEqual(order("platypus nothing", false), [])
    }

    func testLab() throws {
        XCTAssertEqual(Lab.orbit(27).count, 112); XCTAssertEqual(Lab.orbit(27).max(), 9232)
        XCTAssertEqual(Lab.orbit(837_799).count - 1, 524)
        XCTAssertEqual(Lab.orbit(1), [1]); XCTAssertEqual(Lab.orbit(0), [])
        XCTAssertFalse(Lab.orbit(Int.max).isEmpty, "a start too big to triple stops instead of crashing")
        let slow = { (n: Int) in n > 1 && !(2..<n).contains { n % $0 == 0 } }  // plain division, to check the sieve
        for n in stride(from: 4, through: 300, by: 2) { XCTAssertEqual(Lab.pairs(n).map(\.0), (2...n / 2).filter { slow($0) && slow(n - $0) }, "\(n)") }
        XCTAssertTrue(Lab.pairs(7).isEmpty)
        for x in [true, false] { for y in [true, false] { XCTAssertEqual(Lab.rules(x, y).filter(\.1).count, 3) } }
        XCTAssertEqual(Lab.number("6,171", in: CollatzLab.range), 6171); XCTAssertNil(Lab.number("0", in: CollatzLab.range)); XCTAssertNil(Lab.number("99999999999999999999", in: CollatzLab.range))
    }

    static let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().appendingPathComponent("../..")

    // The app shows the same gene numbers and proofs as the site.
    func testSiteData() throws {
        let read = { (p: String) in try Data(contentsOf: Self.root.appendingPathComponent(p)) }
        let gene = try XCTUnwrap(Gene(read("biology/landing/results.json"), read("biology/landing/study.json")))
        XCTAssertTrue(gene.variants.allSatisfy { v in gene.study.variants.contains { $0.variant == v.variant } })
        let proofs = try XCTUnwrap(JSONDecoder().decode(Ledger.self, from: read("ledger/ledger.json")).proofs)
        let page = String(decoding: try read("landing/proofs/index.html"), as: UTF8.self)
        XCTAssertEqual(proofs.count, page.components(separatedBy: "<article class=\"proof\">").count - 1)
        XCTAssertTrue(proofs.allSatisfy { !$0.links.isEmpty && $0.links.allSatisfy { Link.safe($0.url) != nil } })
    }

    func testEntries() throws {
        XCTAssertEqual(try OEIS.sequences(Data("null".utf8)), [])
        XCTAssertThrowsError(try OEIS.sequences(Data("<html>".utf8)))
        let s = try XCTUnwrap(OEIS.sequences(Data(#"[{"number":45,"name":"Fib","data":"0,1,-1,2","offset":"0,4","xref":["Cf. A000045, A001622, A001622."]}]"#.utf8)).first)
        XCTAssertEqual(s.seq, "A000045"); XCTAssertEqual(s.terms.count, 4); XCTAssertEqual(s.related, ["A001622"])
        XCTAssertEqual(OEIS.search("a000045")?.absoluteString, "https://oeis.org/search?q=id:A000045&fmt=json")
        XCTAssertTrue(OEIS.search("1+1 & x")!.absoluteString.contains("q=1%2B1%20%26%20x&fmt")); XCTAssertNil(OEIS.search("  "))
        XCTAssertEqual(OEIS.link("_A. Bee_, <a href=\"/A000045/b.txt\">Table</a>").0, "A. Bee, Table")
        XCTAssertEqual(OEIS.link("<a href=\"/A000045/b.txt\">T</a>").1?.absoluteString, "https://oeis.org/A000045/b.txt")
        XCTAssertNil(OEIS.link("<a href=\"javascript:alert(1)\">T</a>").1)
        if let saved = ProcessInfo.processInfo.environment["ENTRY"] { XCTAssertGreaterThan(try OEIS.sequences(Data(contentsOf: URL(fileURLWithPath: saved))).first!.terms.count, 10) }
    }

    // Search, paging, new entries and cross-links against the real OEIS, run only when asked: TEST_RUNNER_LIVEOEIS=1
    @MainActor func testLiveSearch() async throws {
        guard ProcessInfo.processInfo.environment["LIVEOEIS"] != nil else { throw XCTSkip("set TEST_RUNNER_LIVEOEIS") }
        let f = Finder()
        func settle() async throws { for _ in 0..<100 where f.busy { try await Task.sleep(nanoseconds: 200_000_000) }; XCTAssertFalse(f.busy) }
        f.look("1,1,2"); f.look("1,1,2,5,14,42"); try await settle()
        XCTAssertEqual(f.found.first?.seq, "A000108"); XCTAssertEqual(f.found.count, 10); XCTAssertTrue(f.more)
        f.next(); try await settle(); XCTAssertGreaterThan(f.found.count, 10)
        await f.open("A000045"); XCTAssertEqual(f.trail.last?.seq, "A000045")
        let late = Task { await f.open("A000010") }; await Task.yield(); f.leave(); await late.value
        XCTAssertTrue(f.trail.isEmpty, "an entry that arrives after the reader moved on stays closed")
        f.look("a000040"); XCTAssertTrue(f.trail.isEmpty); try await settle(); XCTAssertEqual(f.found.map(\.seq), ["A000040"])
        f.look("987654,3,77777,1"); try await settle(); XCTAssertTrue(f.found.isEmpty); XCTAssertFalse(f.failed)
        await f.latest(); XCTAssertFalse(f.recent.isEmpty)
    }
}
