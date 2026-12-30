import SwiftUI

/// An OEIS entry, from the site's own JSON.
struct Entry: Decodable, Identifiable, Hashable {
    let number: Int
    let name, data: String
    var keyword, offset, author, time: String?
    var comment, reference, link, formula, example, maple, mathematica, program, xref, ext: [String]?

    var id: String { "seq/" + seq }
    var seq: String { "A" + String(repeating: "0", count: max(0, 6 - String(number).count)) + String(number) }
    var terms: [String] { data.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty } }
    var first: Int { offset.flatMap { Int($0.split(separator: ",").first ?? "") } ?? 0 }
    /// Every program, each language under its name.
    var programs: [String] {
        let a = maple ?? [], b = mathematica ?? []
        return (a.isEmpty ? [] : ["(Maple)"] + a) + (b.isEmpty ? [] : ["(Mathematica)"] + b) + (program ?? [])
    }
    var credits: String {
        var out: [String] = []
        if let author { out.append("By " + OEIS.credit(author)) }
        if let keyword { out.append("Keywords: " + keyword.replacingOccurrences(of: ",", with: ", ")) }
        return (out + ["From OEIS, CC BY-SA 4.0"]).joined(separator: "\n")
    }
    /// Sequences this one points to, in order, without itself.
    var related: [String] {
        var seen: Set<String> = [seq]
        return OEIS.groups((xref ?? []).joined(separator: " "), #"\b(A\d{6,7})\b"#).map { $0[0] }.filter { seen.insert($0).inserted }
    }
}

extension OEIS {
    /// OEIS's search understands terms, words and A-numbers; a bare A-number is looked up exactly.
    static func search(_ q: String, from start: Int = 0) -> URL? {
        let q = q.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty, q.count <= 300 else { return nil }
        var c = URLComponents(string: "https://oeis.org/search")!
        c.queryItems = [URLQueryItem(name: "q", value: valid(q.uppercased()) ? "id:" + q.uppercased() : q), URLQueryItem(name: "fmt", value: "json")]
        if start > 0 { c.queryItems!.append(URLQueryItem(name: "start", value: String(start))) }
        c.percentEncodedQuery = c.percentEncodedQuery?.replacingOccurrences(of: "+", with: "%2B")  // a plus sign would read as a space
        return c.url
    }
    static let newest = URL(string: "https://oeis.org/search?q=keyword:new&sort=created&fmt=json")!

    /// No match comes back as the word null.
    static func sequences(_ data: Data) throws -> [Entry] { try JSONDecoder().decode([Entry]?.self, from: data) ?? [] }

    /// A link line: its words, and where it goes.
    static func link(_ s: String) -> (String, URL?) {
        let href = groups(s, #"<a href="([^"]+)""#).first.flatMap { URL(string: plain($0[0]), relativeTo: URL(string: "https://oeis.org"))?.absoluteURL }
        return (credit(plain(s)), href.flatMap { ["http", "https"].contains($0.scheme) ? $0 : nil })
    }
    /// OEIS writes people as _Name_.
    static func credit(_ s: String) -> String { s.replacingOccurrences(of: #"\b_([^_]+)_(?![A-Za-z0-9])"#, with: "$1", options: .regularExpression) }

    static let tools: [(String, String, String)] = [
        ("Send in a sequence", "plus", "Submit.html"), ("Index", "list.bullet", "wiki/Index_to_OEIS"), ("Plot two", "chart.xyaxis.line", "plot2.html"),
        ("Listen", "music.note", "play.html"), ("Superseeker", "envelope", "ol.html"), ("Webcam", "play.rectangle", "webcam"),
        ("Transforms", "function", "transforms.html"), ("Wiki", "book", "wiki/Main_Page"), ("Register", "person.badge.plus", "account"),
    ]
}

/// What the OEIS column found, kept apart from the store so typing doesn't redraw the whole app.
@MainActor final class Finder: ObservableObject {
    @Published var found: [Entry] = []
    @Published var recent: [Entry] = []
    @Published var trail: [Entry] = []   // entries opened from another entry, so Back works
    @Published var busy = false
    @Published var more = false
    @Published var failed = false
    private var job: Task<Void, Never>?
    private var query = ""
    private var visit = 0           // goes up when the reader moves on, so a late answer is dropped
    private var asked = Date.distantPast

    func leave() { visit += 1; if !trail.isEmpty { trail = [] } }

    /// Waits for a pause in the typing, then asks once.
    func look(_ q: String) {
        job?.cancel(); query = q; leave(); found = []; more = false; failed = false
        guard let url = OEIS.search(q) else { busy = false; return }
        busy = true
        job = Task {
            try? await Task.sleep(nanoseconds: 600_000_000)
            guard !Task.isCancelled else { return }
            await load(url, after: [])
        }
    }
    func next() {
        guard !busy, let url = OEIS.search(query, from: found.count) else { return }
        busy = true
        let have = found
        job = Task { await load(url, after: have) }
    }
    private func load(_ url: URL, after have: [Entry]) async {
        let got = try? OEIS.sequences(await Store.get(url))
        guard !Task.isCancelled else { return }
        busy = false; failed = got == nil
        guard let got else { return }
        let known = Set(have.map(\.number))
        found = have + got.filter { !known.contains($0.number) }
        more = got.count == 10
    }
    func latest() async {
        guard Date().timeIntervalSince(asked) > 3600, let got = try? OEIS.sequences(await Store.get(OEIS.newest)), !got.isEmpty else { return }
        asked = Date()
        if got != recent { recent = got }
    }
    func open(_ seq: String) async {
        visit += 1
        let mine = visit
        guard OEIS.valid(seq), let url = OEIS.search(seq), let s = try? OEIS.sequences(await Store.get(url)).first, mine == visit else { return }
        trail.append(s)
    }
}

struct SequenceRow: View {
    let s: Entry
    let on: Bool
    var body: some View { Row(title: s.name, note: "\(s.seq) \u{00B7} " + s.terms.prefix(8).joined(separator: ", "), color: Theme.sky, on: on) }
}

struct SequenceDetail: View {
    let s: Entry
    @ObservedObject var finder: Finder
    @Environment(\.openURL) private var open
    @State private var sheet: WebPage?
    @State private var copied = false

    var body: some View {
        DetailFrame {
            head
            Text(s.terms.joined(separator: ", ")).font(.system(size: pt(15), design: .monospaced)).lineSpacing(5).fixedSize(horizontal: false, vertical: true).textSelection(.enabled)
            buttons
            TermChart(values: s.terms.compactMap(Double.init), first: s.first).frame(height: 180)
            VStack(alignment: .leading, spacing: 0) {
                section("Comments", s.comment)
                section("Formulas", s.formula)
                section("Examples", s.example, code: true)
                section("Programs", s.programs, code: true)
                links
                section("References", s.reference)
                related
                section("History of changes", s.ext)
                Theme.line.frame(height: 1)
            }
            Prose(s.credits, quiet: true)
        }
        .sheet(item: $sheet) { WebSheet(page: $0) }
    }

    var head: some View {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 12) {
                    if !finder.trail.isEmpty {
                        Button { finder.trail.removeLast() } label: { Label("Back", systemImage: "chevron.left").font(.system(size: pt(13), weight: .medium)).foregroundStyle(Theme.link).contentShape(Rectangle()) }.buttonStyle(.plain)
                    }
                    Text("OEIS \(s.seq)").font(.system(size: pt(13))).foregroundStyle(Theme.sub).textSelection(.enabled)
                }
                Text(s.name).font(.system(size: s.name.count > 120 ? 20 : 26, weight: .bold)).tracking(-0.4).fixedSize(horizontal: false, vertical: true).textSelection(.enabled)
            }
    }

    var buttons: some View {
            HStack(spacing: 12) {
                SoftButton(title: copied ? "Copied" : "Copy terms", icon: copied ? "checkmark" : "doc.on.doc") {
                    #if os(macOS)
                    NSPasteboard.general.clearContents(); NSPasteboard.general.setString(s.data, forType: .string)
                    #else
                    UIPasteboard.general.string = s.data
                    #endif
                    copied = true
                    Task { try? await Task.sleep(nanoseconds: 1_400_000_000); copied = false }
                }
                SoftButton(title: "Open on OEIS", icon: "arrow.up.right") { sheet = WebPage(url: URL(string: "https://oeis.org/" + s.seq)!) }
            }
    }

    @ViewBuilder var links: some View {
                if let links = s.link, !links.isEmpty {
                    Fold("Links, \(links.count)", key: "seq.links") {
                        LazyVStack(alignment: .leading, spacing: 8) {
                            ForEach(links.indices, id: \.self) { i in
                                let (text, url) = OEIS.link(links[i])
                                if let url {
                                    Button { open(url) } label: { Text(text).font(.system(size: pt(14))).foregroundStyle(Theme.link).multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true) }.buttonStyle(.plain).help(url.absoluteString)
                                } else { Prose(text, quiet: true) }
                            }
                        }
                    }
                }
    }

    @ViewBuilder var related: some View {
                if !s.related.isEmpty {
                    Fold("Related sequences, \(s.related.count)", key: "seq.related") {
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 88), alignment: .leading)], alignment: .leading, spacing: 8) {
                            ForEach(s.related, id: \.self) { r in
                                Button { Task { await finder.open(r) } } label: { Text(r).font(.system(size: pt(14), design: .monospaced)).foregroundStyle(Theme.link).contentShape(Rectangle()) }.buttonStyle(.plain)
                            }
                        }
                    }
                }
    }

    @ViewBuilder func section(_ title: String, _ lines: [String]?, code: Bool = false) -> some View {
        if let lines, !lines.isEmpty {
            Fold(code ? title : "\(title), \(lines.count)", key: "seq." + title) {
                LazyVStack(alignment: .leading, spacing: code ? 3 : 12) {
                    ForEach(lines.indices, id: \.self) { i in
                        Text(code ? lines[i] : OEIS.credit(OEIS.plain(lines[i]))).font(.system(size: code ? 12.5 : 15, design: code ? .monospaced : .default)).lineSpacing(code ? 1 : 4)
                            .fixedSize(horizontal: false, vertical: true).textSelection(.enabled)
                    }
                }
            }
        }
    }
}

/// The listed terms as dots, on a log scale once they run past a thousand. Negative terms keep their sign.
struct TermChart: View {
    let values: [Double], first: Int
    var body: some View {
        let big = (values.map(abs).max() ?? 0) > 1000
        let ys = values.map { big ? ($0 < 0 ? -1 : 1) * log10(abs($0) + 1) : $0 }
        let low = min(0, ys.min() ?? 0), high = max(low + 1, ys.max() ?? 1)
        VStack(alignment: .leading, spacing: 8) {
            GeometryReader { g in
                let zero = g.size.height * CGFloat(high / (high - low))
                Path { $0.move(to: CGPoint(x: 0, y: zero)); $0.addLine(to: CGPoint(x: g.size.width, y: zero)) }.stroke(Theme.line, lineWidth: 1)
                Path { p in
                    for (i, y) in ys.enumerated() {
                        let x = 3 + (g.size.width - 6) * CGFloat(i) / CGFloat(max(1, ys.count - 1)), v = g.size.height * CGFloat((high - y) / (high - low))
                        p.addEllipse(in: CGRect(x: x - 2.5, y: v - 2.5, width: 5, height: 5))
                    }
                }.fill(Theme.accent)
            }
            Text("n = \(first) to \(first + max(0, values.count - 1))" + (big ? ", log scale" : "")).font(.system(size: pt(12))).foregroundStyle(Theme.sub)
        }
        .accessibilityElement().accessibilityLabel("Plot of the first \(values.count) terms")
    }
}

/// The rest of OEIS, opened inside the app.
struct ToolsDetail: View {
    @State private var sheet: WebPage?
    var body: some View {
        DetailFrame {
            VStack(alignment: .leading, spacing: 8) {
                Text("OEIS").font(.system(size: pt(13))).foregroundStyle(Theme.sub)
                Text("More on OEIS").font(.system(size: pt(26), weight: .bold)).tracking(-0.4).accessibilityAddTraits(.isHeader)
            }
            Prose("These open here, on OEIS\u{2019}s own pages.")
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 170), spacing: 12)], spacing: 12) {
                ForEach(OEIS.tools, id: \.2) { name, icon, path in
                    Button { sheet = WebPage(url: URL(string: "https://oeis.org/" + path)!) } label: {
                        HStack(spacing: 8) {
                            Image(systemName: icon).frame(width: pt(24)).accessibilityHidden(true)  // one width, so the names line up
                            Text(name).lineLimit(1)
                        }
                            .font(.system(size: pt(14), weight: .medium)).foregroundStyle(Theme.text)
                            .padding(.horizontal, 16).frame(maxWidth: .infinity, minHeight: 48, alignment: .leading)
                            .background(Theme.surface, in: RoundedRectangle(cornerRadius: 12)).overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(Theme.line)).contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .sheet(item: $sheet) { WebSheet(page: $0) }
    }
}
