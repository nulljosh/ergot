import SwiftUI
import WebKit

/// One comment on an OEIS sequence we edited: what an editor asked, or what we answered.
struct Note: Hashable {
    let date: Date, user, text: String
}

struct Profile: Equatable { let name, bio: String }

/// OEIS has no API for comments or profiles, so these read its public pages. Kept pure so a test can feed them saved HTML.
enum OEIS {
    static let author = "Joshua Trommel"
    static let robot = "OEIS Server"
    static func valid(_ seq: String) -> Bool { seq.range(of: #"^A\d{6,7}$"#, options: .regularExpression) != nil }
    static func history(_ seq: String) -> URL { URL(string: "https://oeis.org/history?seq=\(valid(seq) ? seq : "")")! }
    static func draft(_ seq: String) -> URL { URL(string: "https://oeis.org/draft/\(valid(seq) ? seq : "")")! }
    static let profile = URL(string: "https://oeis.org/wiki/User:Joshua_Trommel")!
    static let login = URL(string: "https://oeis.org/login")!
    /// The wiki page where a message to this person goes. The name comes off a web page, so it is only ever a path on oeis.org.
    static func message(_ user: String) -> URL {
        let name = user.replacingOccurrences(of: " ", with: "_").addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? ""
        return URL(string: "https://oeis.org/wiki/User_talk:" + name) ?? profile
    }

    /// Every comment on the page, oldest first. The page repeats them under each revision, so repeats are dropped.
    static func notes(_ html: String, now: Date = Date()) -> [Note] {
        let pattern = #"<div class=date>([^<]*)</div>\s*<div class=time>([^<]*)</div>\s*<pre class=note><span class=user>(.*?)</span>:?(.*?)</pre>"#
        var seen = Set<Note>(), day = ""
        for m in groups(html, pattern) {
            if !m[0].isEmpty { day = m[0] }  // a second comment on the same day leaves its date blank
            guard let date = when(day, m[1], now: now) else { continue }
            seen.insert(Note(date: date, user: plain(m[2]), text: plain(m[3])))
        }
        return seen.sorted { ($0.date, $0.text) < ($1.date, $1.text) }
    }

    static func bio(_ html: String) -> String {
        groups(html, #"<div class="[^"]*mw-parser-output[^>]*>(.*?)</div>"#).first.map { plain($0[0]) } ?? ""
    }

    /// The last word is an editor's, so the thread waits on us. Automatic reminders don't count.
    static func waiting(_ notes: [Note]) -> Bool {
        notes.last { $0.user != robot }.map { $0.user != author } ?? false
    }

    /// "Wed Oct 28" and "12:16" carry no year: take the latest year that isn't in the future and has that weekday.
    static func when(_ day: String, _ time: String, now: Date) -> Date? {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX"); f.timeZone = TimeZone(identifier: "America/New_York")
        f.dateFormat = "EEE MMM d yyyy HH:mm"; f.isLenient = false
        let year = Calendar(identifier: .gregorian).component(.year, from: now)
        for y in stride(from: year, to: year - 12, by: -1) {
            if let d = f.date(from: "\(day) \(y) \(time)"), d <= now.addingTimeInterval(86_400), f.string(from: d).hasPrefix(day.prefix(3)) { return d }
        }
        return nil
    }

    static func plain(_ s: String) -> String {
        var t = s.replacingOccurrences(of: "<[^>]+>", with: "", options: .regularExpression)
        for m in Set(groups(t, #"&#(\d{1,6});"#).map { $0[0] }) {
            if let n = UInt32(m), let c = Unicode.Scalar(n) { t = t.replacingOccurrences(of: "&#\(m);", with: String(Character(c))) }
        }
        for (a, b) in [("&lt;", "<"), ("&gt;", ">"), ("&quot;", "\""), ("&nbsp;", " "), ("&amp;", "&")] { t = t.replacingOccurrences(of: a, with: b) }
        return t.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    static func groups(_ s: String, _ pattern: String) -> [[String]] {
        guard let re = try? NSRegularExpression(pattern: pattern, options: .dotMatchesLineSeparators) else { return [] }
        return re.matches(in: s, range: NSRange(s.startIndex..., in: s)).map { m in
            (1..<m.numberOfRanges).map { Range(m.range(at: $0), in: s).map { String(s[$0]) } ?? "" }
        }
    }
}

/// One sequence we edited, with its comments.
struct Talk: Identifiable {
    let seq, title: String
    let notes: [Note]
    let status: Status
    var seen = true  // its approval has been read
    var readAt: Double = 0, doneAt: Double = 0  // the time of the latest comment when it was marked, so a newer one reopens the thread
    var id: String { "oeis/" + seq }
    var waiting: Bool { status != .accepted && !addressed && OEIS.waiting(notes) }  // once accepted, nobody is waiting
    var last: Note? { notes.last { $0.user != OEIS.robot } }
    var latest: Double { last?.date.timeIntervalSinceReferenceDate ?? 0 }
    var theirs: Bool { last.map { $0.user != OEIS.author } ?? false }  // the last word is someone else's, so there is something to mark
    var addressed: Bool { theirs && doneAt >= latest }
    var unread: Bool { theirs && max(readAt, doneAt) < latest || status == .accepted && !seen }
}

extension Store {
    /// Threads waiting on us first, then the latest word.
    var talks: [Talk] {
        discoveries.flatMap { d in
            d.watch.enumerated().compactMap { i, w in
                guard w.kind == "oeis", let seq = w.seq, OEIS.valid(seq) else { return nil }
                return Talk(seq: seq, title: w.title ?? d.title, notes: notes[seq] ?? [], status: status["\(d.id)/\(i)"] ?? .checking,
                            seen: marks["in/" + seq] != nil, readAt: marks["read/" + seq] ?? 0, doneAt: marks["done/" + seq] ?? 0)
            }
        }
        .sorted { a, b in
            if a.waiting != b.waiting { return a.waiting }
            if a.unread != b.unread { return a.unread }
            return (a.last?.date ?? .distantPast) > (b.last?.date ?? .distantPast)
        }
    }

    /// Messages that want a look: an editor waiting on us, a comment not read yet, or an edit that just went in.
    var unread: Int { talks.filter { $0.waiting || $0.unread }.count }

    /// Marks stay on this device, or with your account if you signed in; OEIS is never told.
    func mark(_ t: Talk, read: Bool) { keep(["read/" + t.seq: read ? t.latest : nil, "in/" + t.seq: read && t.status == .accepted ? 1 : nil]) }
    func mark(_ t: Talk, addressed: Bool) { keep(["done/" + t.seq: addressed ? t.latest : nil]) }
    func markAllRead() {
        keep(talks.filter(\.unread).reduce(into: [:]) { out, t in
            out["read/" + t.seq] = .some(t.latest)
            if t.status == .accepted { out["in/" + t.seq] = .some(1) }
        })
    }
    private func keep(_ new: [String: Double?]) {
        for (k, v) in new { marks[k] = v }
        UserDefaults.standard.set(marks, forKey: "talkMarks")
        UserDefaults.standard.set(true, forKey: "marksChanged")  // until the account has them
        changed += 1
    }

    /// The first time, everything already accepted is old news. After that an acceptance is a new message.
    func seed() {
        guard marks["seeded"] == nil, !status.isEmpty else { return }
        for t in talks where t.status == .accepted { marks["in/" + t.seq] = 1 }
        marks["seeded"] = 1
        UserDefaults.standard.set(marks, forKey: "talkMarks")
    }

    /// Bring this device and the account together: a change made here goes up, otherwise what the account holds comes down.
    /// ponytail: the last device to change a mark wins; merge per mark if two devices ever get used at once.
    func sync(_ account: Account) async {
        guard account.signedIn else { UserDefaults.standard.removeObject(forKey: "marksOwner"); return }
        do {
            let theirs = try await account.marks() ?? [:], mine = UserDefaults.standard.string(forKey: "marksOwner") == account.email
            let dirty = UserDefaults.standard.bool(forKey: "marksChanged")
            let next = !mine ? marks.merging(theirs, uniquingKeysWith: max) : dirty ? marks : theirs  // a first sign-in keeps both sides
            if next != theirs { try await account.save(marks: next) }
            guard account.signedIn else { return }
            if next != marks { marks = next; UserDefaults.standard.set(marks, forKey: "talkMarks") }
            UserDefaults.standard.set(false, forKey: "marksChanged")
            UserDefaults.standard.set(account.email, forKey: "marksOwner")
        } catch {}  // tried again after the next check or change
    }
}

struct TalkRow: View {
    let t: Talk
    let on: Bool
    var body: some View {
        let last = t.last.map { "\($0.user), \($0.date.formatted(.dateTime.month(.abbreviated).day()))" } ?? t.seq
        // The heading above already says new or needs a reply, so the row says what happened and who spoke last.
        Row(title: t.title, note: t.status.label + " \u{00B7} " + last, color: t.waiting ? Theme.orange : t.unread ? Theme.sky : Theme.color(t.status), on: on)
    }
}

struct TalkDetail: View {
    let t: Talk
    @EnvironmentObject var store: Store
    @AppStorage("oeisSignedIn") private var signedIn = false
    @State private var sheet: WebPage?
    @State private var signing = false

    var body: some View {
        let people = t.notes.filter { $0.user != OEIS.robot }
        DetailFrame {
            VStack(alignment: .leading, spacing: 8) {
                Text("OEIS \(t.seq)").font(.system(size: pt(13))).foregroundStyle(Theme.sub).textSelection(.enabled)
                Text(t.title).font(.system(size: pt(26), weight: .bold)).tracking(-0.4).fixedSize(horizontal: false, vertical: true).accessibilityAddTraits(.isHeader)
                HStack(spacing: 8) {
                    Circle().fill(t.waiting ? Theme.orange : Theme.color(t.status)).frame(width: 8, height: 8)
                    Text(t.waiting ? "Needs a reply" : t.addressed ? "Answered" : t.status.label).font(.system(size: pt(13), weight: .semibold)).foregroundStyle(t.waiting ? Theme.orange : Theme.color(t.status))
                }
            }
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 8) { actions }
                VStack(alignment: .leading, spacing: 8) { actions }
            }
            if people.isEmpty { Text("No comments on this one.").font(.system(size: pt(16))).foregroundStyle(Theme.sub) }
            ForEach(people, id: \.self) { n in Bubble(n: n) { sheet = WebPage(url: OEIS.newMessage(n.user)) } }
            let reminders = t.notes.count - people.count
            if reminders > 0 { Text("\(reminders) automatic \(reminders == 1 ? "reminder" : "reminders") hidden").font(.system(size: pt(12))).foregroundStyle(Theme.sub) }
            if !finished || editor != nil { Composer(t: t, send: send) }
        }
        .sheet(item: $sheet, onDismiss: { Task { await store.reload(t.seq) } }) { WebSheet(page: $0) }
        .sheet(isPresented: $signing) { SignIn() }
    }

    private var finished: Bool { t.status == .accepted }
    private var editor: String? { t.notes.last { $0.user != OEIS.author && $0.user != OEIS.robot }?.user }

    /// An accepted sequence has no discussion left, and opening its edit page would start a new change. So it goes to the person.
    private func send(_ text: String) {
        guard signedIn else { signing = true; return }
        let url = finished ? editor.map(OEIS.newMessage) ?? OEIS.draft(t.seq) : OEIS.draft(t.seq)
        sheet = WebPage(url: url, script: OEIS.fill, values: ["text": text, "subject": t.seq])
    }

    @ViewBuilder private var actions: some View {
        SoftButton(title: "Open on OEIS", icon: "arrow.up.right") { sheet = WebPage(url: OEIS.draft(t.seq)) }
        if !t.addressed, t.theirs || t.unread {
            SoftButton(title: t.unread ? "Mark read" : "Mark unread", icon: t.unread ? "envelope.open" : "envelope.badge") { store.mark(t, read: t.unread) }
        }
        if t.theirs { SoftButton(title: t.addressed ? "Not answered yet" : "Mark answered", icon: t.addressed ? "arrow.uturn.backward" : "checkmark") { store.mark(t, addressed: !t.addressed) } }
    }
}

struct ProfileDetail: View {
    @EnvironmentObject var store: Store
    @AppStorage("oeisSignedIn") private var signedIn = false
    @State private var sheet: WebPage?
    @State private var signing = false

    var body: some View {
        DetailFrame {
            VStack(alignment: .leading, spacing: 8) {
                Text("OEIS profile").font(.system(size: pt(13))).foregroundStyle(Theme.sub)
                Text(OEIS.author).font(.system(size: pt(26), weight: .bold)).tracking(-0.4).accessibilityAddTraits(.isHeader)
                if let bio = store.profile?.bio, !bio.isEmpty { Text(bio).font(.system(size: pt(16))).lineSpacing(6).fixedSize(horizontal: false, vertical: true) }
            }
            HStack(spacing: 12) {
                SoftButton(title: signedIn ? "Sign out" : "Sign in to OEIS", icon: signedIn ? "rectangle.portrait.and.arrow.right" : "person.crop.circle") {
                    if signedIn { WebSheet.forget { signedIn = false } } else { signing = true }
                }
                SoftButton(title: "Open profile", icon: "arrow.up.right") { sheet = WebPage(url: OEIS.profile) }
            }
            Text("Reading needs no account. Sign in to reply to editors. OEIS emails you a link instead of asking for a password.")
                .font(.system(size: pt(14))).lineSpacing(4).foregroundStyle(Theme.sub).fixedSize(horizontal: false, vertical: true)
        }
        .sheet(item: $sheet) { WebSheet(page: $0) }
        .sheet(isPresented: $signing) { SignIn() }
    }
}

struct SoftButton: View {
    let title, icon: String
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            Label(title, systemImage: icon).font(.system(size: pt(14), weight: .semibold)).foregroundStyle(Theme.link)
                .padding(.horizontal, 16).frame(minHeight: hit(36)).background(Theme.raised, in: Capsule()).contentShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}

/// A page to show, and what to type into it once it loads.
struct WebPage: Identifiable {
    let url: URL
    var script: String?
    var values: [String: String] = [:]
    var id: String { url.absoluteString + (script ?? "") }
}

/// OEIS inside the app. It only ever shows the sites its sign-in needs; any other link opens in the browser.
struct WebSheet: View {
    let page: WebPage
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var open
    @State private var host = "oeis.org"
    @State private var filled = false

    static func allowed(_ url: URL) -> Bool {
        guard url.scheme == "https", let h = url.host?.lowercased() else { return false }
        return h == "oeis.org" || h.hasSuffix(".oeis.org") || h == "github.com"
    }

    static func forget(_ done: @escaping () -> Void) {
        WKWebsiteDataStore.default().removeData(ofTypes: WKWebsiteDataStore.allWebsiteDataTypes(), modifiedSince: .distantPast, completionHandler: done)
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                Label(host, systemImage: "lock.fill").font(.system(size: pt(13), weight: .medium)).foregroundStyle(Theme.sub)
                Spacer()
                Button { open(page.url) } label: { Text("Open in browser").frame(minHeight: hit(0)).contentShape(Rectangle()) }
                Button { dismiss() } label: { Text("Close").frame(minHeight: hit(0)).contentShape(Rectangle()) }.keyboardShortcut(.cancelAction)
            }
            .buttonStyle(.plain).font(.system(size: pt(13), weight: .medium)).foregroundStyle(Theme.link)
            .padding(.horizontal, 16).frame(minHeight: 48)
            Theme.line.frame(height: 1)
            if let text = page.values["text"] {
                HStack(spacing: 12) {
                    Text(filled ? "Your reply is in the box. Read it, then save it on this page." : "Your reply isn\u{2019}t on this page yet. Open the discussion box, then paste it in.")
                        .font(.system(size: pt(13))).fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 0)
                    if !filled { SoftButton(title: "Copy reply", icon: "doc.on.doc") { copy(text) } }
                }
                .padding(.horizontal, 16).padding(.vertical, 8).background(Theme.surface)
            }
            Web(page: page, host: $host, away: { open($0) }, done: { filled = true })
        }
        #if os(macOS)
        .frame(minWidth: 400, idealWidth: 860, minHeight: 480, idealHeight: 640)
        #endif
    }
}

struct Web {
    let page: WebPage
    @Binding var host: String
    let away: (URL) -> Void
    var done: () -> Void = {}

    func make(_ c: Coordinator) -> WKWebView {
        let v = WKWebView()
        v.navigationDelegate = c
        v.load(URLRequest(url: page.url))
        return v
    }
    func makeCoordinator() -> Coordinator { Coordinator(self) }

    final class Coordinator: NSObject, WKNavigationDelegate {
        let web: Web
        private var ran = false
        init(_ web: Web) { self.web = web }

        func webView(_ v: WKWebView, decidePolicyFor a: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
            guard let url = a.request.url else { return decisionHandler(.cancel) }
            if a.targetFrame?.isMainFrame == false || WebSheet.allowed(url) { return decisionHandler(.allow) }
            decisionHandler(.cancel)
            if url.scheme == "https" { web.away(url) }
        }

        func webView(_ v: WKWebView, didFinish n: WKNavigation!) {
            web.host = v.url?.host ?? "oeis.org"
            guard v.url?.host == "oeis.org" else { return }
            v.evaluateJavaScript("!!document.querySelector('.loginbar') && !document.querySelector('.loginbar a[href^=\"/login\"]')") { r, _ in
                if let yes = r as? Bool { UserDefaults.standard.set(yes, forKey: "oeisSignedIn") }
            }
            guard let script = web.page.script, !ran else { return }  // tried on each page until it finds its box, then never again
            v.callAsyncJavaScript(script, arguments: web.page.values, in: nil, in: .defaultClient) { [weak self] r in
                if case .success(let ok) = r, ok as? Bool == true { self?.ran = true; self?.web.done() }
            }
        }
    }
}

#if os(macOS)
extension Web: NSViewRepresentable {
    func makeNSView(context: Context) -> WKWebView { make(context.coordinator) }
    func updateNSView(_ v: WKWebView, context: Context) {}
}
#else
extension Web: UIViewRepresentable {
    func makeUIView(context: Context) -> WKWebView { make(context.coordinator) }
    func updateUIView(_ v: WKWebView, context: Context) {}
}
#endif
