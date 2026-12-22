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
    var readAt: Double = 0, doneAt: Double = 0  // the time of the latest comment when it was marked, so a newer one reopens the thread
    var id: String { "oeis/" + seq }
    var waiting: Bool { status != .accepted && !addressed && OEIS.waiting(notes) }  // once accepted, nobody is waiting
    var last: Note? { notes.last { $0.user != OEIS.robot } }
    var latest: Double { last?.date.timeIntervalSinceReferenceDate ?? 0 }
    var theirs: Bool { last.map { $0.user != OEIS.author } ?? false }  // the last word is someone else's, so there is something to mark
    var addressed: Bool { theirs && doneAt >= latest }
    var unread: Bool { theirs && max(readAt, doneAt) < latest }
}

extension Store {
    /// Threads waiting on us first, then the latest word.
    var talks: [Talk] {
        discoveries.flatMap { d in
            d.watch.enumerated().compactMap { i, w in
                guard w.kind == "oeis", let seq = w.seq, OEIS.valid(seq) else { return nil }
                return Talk(seq: seq, title: d.title, notes: notes[seq] ?? [], status: status["\(d.id)/\(i)"] ?? .checking,
                            readAt: marks["read/" + seq] ?? 0, doneAt: marks["done/" + seq] ?? 0)
            }
        }
        .sorted { a, b in
            if a.waiting != b.waiting { return a.waiting }
            return (a.last?.date ?? .distantPast) > (b.last?.date ?? .distantPast)
        }
    }

    /// Marks stay on this device; OEIS is never told.
    func mark(_ t: Talk, read: Bool) { keep("read/" + t.seq, read ? t.latest : nil) }
    func mark(_ t: Talk, addressed: Bool) { keep("done/" + t.seq, addressed ? t.latest : nil) }
    private func keep(_ key: String, _ value: Double?) {
        marks[key] = value
        UserDefaults.standard.set(marks, forKey: "talkMarks")
    }
}

struct TalkRow: View {
    let t: Talk
    let on: Bool
    var body: some View {
        let last = t.last.map { "\($0.user), \($0.date.formatted(.dateTime.month(.abbreviated).day()))" } ?? t.status.label
        let state = (t.unread ? "Unread \u{00B7} " : "") + (t.waiting ? "Needs a reply \u{00B7} " : t.addressed ? "Addressed \u{00B7} " : "")
        Row(title: t.title, note: t.seq + " \u{00B7} " + state + last, color: t.waiting ? Theme.orange : Theme.color(t.status), on: on)
    }
}

struct TalkDetail: View {
    let t: Talk
    @EnvironmentObject var store: Store
    @State private var sheet: WebPage?

    var body: some View {
        let people = Array(t.notes.filter { $0.user != OEIS.robot }.reversed())  // newest first
        DetailFrame {
            VStack(alignment: .leading, spacing: 10) {
                Text("OEIS \(t.seq)").font(.system(size: pt(13))).foregroundStyle(Theme.sub).textSelection(.enabled)
                Text(t.title).font(.system(size: pt(26), weight: .bold)).tracking(-0.4).fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 6) {
                    Circle().fill(t.waiting ? Theme.orange : Theme.color(t.status)).frame(width: 8, height: 8)
                    Text(t.waiting ? "Needs a reply" : t.addressed ? "Addressed" : t.status.label).font(.system(size: pt(13), weight: .semibold)).foregroundStyle(t.waiting ? Theme.orange : Theme.color(t.status))
                }
            }
            SoftButton(title: t.status == .accepted ? "Open on OEIS" : "Reply on OEIS", icon: "arrowshape.turn.up.left") { sheet = WebPage(url: OEIS.draft(t.seq)) }
            if t.theirs {
                HStack(spacing: 12) {
                    if !t.addressed {
                        SoftButton(title: t.unread ? "Mark read" : "Mark unread", icon: t.unread ? "envelope.open" : "envelope.badge") { store.mark(t, read: t.unread) }
                    }
                    SoftButton(title: t.addressed ? "Reopen" : "Mark addressed", icon: t.addressed ? "arrow.uturn.backward" : "checkmark") { store.mark(t, addressed: !t.addressed) }
                }
            }
            if people.isEmpty { Text("No comments on this one.").font(.system(size: pt(16))).foregroundStyle(Theme.sub) }
            ForEach(people, id: \.self) { n in
                VStack(alignment: .leading, spacing: 6) {
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text(n.user == OEIS.author ? "You" : n.user).font(.system(size: pt(14), weight: .semibold))
                        Text(n.date.formatted(.dateTime.month(.abbreviated).day().year().hour().minute())).font(.system(size: pt(12))).foregroundStyle(Theme.sub)
                        if n.user != OEIS.author {
                            Spacer(minLength: 8)
                            Button("Message") { sheet = WebPage(url: OEIS.message(n.user)) }
                                .buttonStyle(.plain).font(.system(size: pt(13), weight: .semibold)).foregroundStyle(Theme.link)
                                .accessibilityLabel("Message \(n.user)")
                        }
                    }
                    Text(n.text).font(.system(size: pt(15))).lineSpacing(5).fixedSize(horizontal: false, vertical: true).textSelection(.enabled)
                }
                .padding(.horizontal, 16).padding(.vertical, 14).frame(maxWidth: .infinity, alignment: .leading)
                .background(n.user == OEIS.author ? Theme.raised.opacity(0.6) : Theme.surface, in: RoundedRectangle(cornerRadius: 12))
            }
            let reminders = t.notes.count - people.count
            if reminders > 0 { Text("\(reminders) automatic \(reminders == 1 ? "reminder" : "reminders") hidden").font(.system(size: pt(12))).foregroundStyle(Theme.sub) }
        }
        .sheet(item: $sheet) { WebSheet(page: $0) }
    }
}

struct ProfileDetail: View {
    @EnvironmentObject var store: Store
    @AppStorage("oeisSignedIn") private var signedIn = false
    @State private var sheet: WebPage?

    var body: some View {
        DetailFrame {
            VStack(alignment: .leading, spacing: 10) {
                Text("OEIS profile").font(.system(size: pt(13))).foregroundStyle(Theme.sub)
                Text(OEIS.author).font(.system(size: pt(26), weight: .bold)).tracking(-0.4)
                if let bio = store.profile?.bio, !bio.isEmpty { Text(bio).font(.system(size: pt(16))).lineSpacing(6).fixedSize(horizontal: false, vertical: true) }
            }
            HStack(spacing: 12) {
                SoftButton(title: signedIn ? "Sign out" : "Sign in to OEIS", icon: signedIn ? "rectangle.portrait.and.arrow.right" : "person.crop.circle") {
                    if signedIn { WebSheet.forget { signedIn = false } } else { sheet = WebPage(url: OEIS.login) }
                }
                SoftButton(title: "Open profile", icon: "arrow.up.right") { sheet = WebPage(url: OEIS.profile) }
            }
            Text("Reading needs no account. Sign in to reply to editors. You sign in on OEIS\u{2019}s own page, and Ergot never sees your password. GitHub or an emailed link work best here.")
                .font(.system(size: pt(14))).lineSpacing(4).foregroundStyle(Theme.sub).fixedSize(horizontal: false, vertical: true)
        }
        .sheet(item: $sheet) { WebSheet(page: $0) }
    }
}

struct SoftButton: View {
    let title, icon: String
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            Label(title, systemImage: icon).font(.system(size: pt(14), weight: .semibold)).foregroundStyle(Theme.link)
                .padding(.horizontal, 14).frame(minHeight: hit(36)).background(Theme.raised, in: Capsule()).contentShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}

struct WebPage: Identifiable { let url: URL; var id: String { url.absoluteString } }

/// OEIS inside the app. It only ever shows the sites its sign-in needs; any other link opens in the browser.
struct WebSheet: View {
    let page: WebPage
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var open
    @State private var host = "oeis.org"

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
                Button("Open in browser") { open(page.url) }
                Button("Done") { dismiss() }.keyboardShortcut(.cancelAction)
            }
            .padding(.horizontal, 16).frame(height: 48)
            Theme.line.frame(height: 1)
            Web(url: page.url, host: $host, away: { open($0) })
        }
        #if os(macOS)
        .frame(minWidth: 400, idealWidth: 860, minHeight: 480, idealHeight: 640)
        #endif
    }
}

struct Web {
    let url: URL
    @Binding var host: String
    let away: (URL) -> Void

    func make(_ c: Coordinator) -> WKWebView {
        let v = WKWebView()
        v.navigationDelegate = c
        v.load(URLRequest(url: url))
        return v
    }
    func makeCoordinator() -> Coordinator { Coordinator(self) }

    final class Coordinator: NSObject, WKNavigationDelegate {
        let web: Web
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
