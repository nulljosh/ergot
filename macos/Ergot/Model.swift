import Foundation

/// Addresses come from a file on the internet, so a bad one must never crash the app or open anything but a web page.
enum Link {
    static func safe(_ s: String) -> URL? { URL(string: s).flatMap { $0.scheme == "https" && $0.host != nil ? $0 : nil } }
    static func part(_ s: String) -> String { s.addingPercentEncoding(withAllowedCharacters: .alphanumerics.union(CharacterSet(charactersIn: "-_./"))) ?? "" }
    static func repo(_ file: String) -> URL { safe("https://github.com/nulljosh/ergot/blob/main/" + part(file)) ?? URL(string: "https://github.com/nulljosh/ergot")! }
}

enum Days {
    static let iso: DateFormatter = { let f = DateFormatter(); f.dateFormat = "yyyy-MM-dd"; f.locale = Locale(identifier: "en_US_POSIX"); return f }()
}

/// One row of ../ledger/discoveries.json: a result, its claim level, and where it went outside the lab.
struct Discovery: Decodable, Identifiable, Hashable {
    let id, lane, title, plain, level, date, source: String
    let watch: [Watch]
}

struct Catalog: Decodable { let discoveries: [Discovery] }

/// One row of ../ledger/fields.json: a Fieldbook field, the one question Ergot asks of it, and what it is checked against.
/// `lane` is the folder that has started the study; nil means the question is set and the study is not started.
struct Field: Decodable, Identifiable, Hashable {
    let domain, name: String
    let lane: String?
    let question, source: String
    var id: String { name }

    init(from decoder: Decoder) throws {  // each field is a row of five values, not an object
        var row = try decoder.unkeyedContainer()
        domain = try row.decode(String.self)
        name = try row.decode(String.self)
        if try row.decodeNil() { lane = nil } else { lane = try row.decode(String.self) }
        question = try row.decode(String.self)
        source = try row.decode(String.self)
    }
}

struct Fieldbook: Decodable { let fields: [Field] }

/// One row of ../ledger/ledger.json, itself generated from every ledger*.md: everything the lab has found, newest first.
struct Finding: Decodable, Identifiable, Hashable {
    let id, date, lane, title, claim, level, kind, check, literature, status, file: String
    let ids: [Ref]
    var plain: String?   // the result in everyday words, from ../ledger/simple.json

    /// The six claim classes, strongest first; `kind` is one of them.
    static let kinds = ["machine-checked", "written", "candidate", "literature", "observed", "note"]

    var source: URL { Link.repo(file) }
    var day: Date? { Days.iso.date(from: date) }

    func matches(_ q: String) -> Bool {
        q.isEmpty || [title, plain ?? "", claim, lane, level, check, literature, status].contains { $0.localizedCaseInsensitiveContains(q) }
            || ids.contains { $0.id.localizedCaseInsensitiveContains(q) }
    }
}

/// An identifier named in a ledger row (OEIS A-number, NCT, PMID, PMC, DOI, arXiv), with its public page.
struct Ref: Decodable, Hashable {
    let kind, id, url: String
    var page: URL? { Link.safe(url) }
    var name: String {
        ["oeis": "OEIS", "nct": "ClinicalTrials.gov", "pmid": "PubMed", "pmc": "PubMed Central", "doi": "DOI",
         "arxiv": "arXiv"][kind] ?? kind
    }
}

/// Which findings to show first. Deterministic, and every term is something a reader would name.
enum Rank {
    static let weight = ["machine-checked": 5.0, "candidate": 4.5, "written": 4.0, "literature": 2.5, "observed": 2.0, "note": 0.5]

    /// Strong or new evidence first, a lift for results that went outside the lab, and up to two points for being recent.
    static func score(_ f: Finding, reported: Set<String>, now: Date = Date()) -> Double {
        let age = f.day.map { max(0, now.timeIntervalSince($0) / 86_400) } ?? 365
        let out = f.ids.contains { reported.contains($0.id) } ? 1.5 : 0
        let chore = f.claim.prefix(140).range(of: #"\b(chunks?|report (sent|drafted|readied)|re-?run)\b"#, options: [.regularExpression, .caseInsensitive]) != nil ? 3.0 : 0
        return (weight[f.kind] ?? 1) + out + 2 * exp(-age / 45) - chore
    }

    /// Every word must appear somewhere; an exact id counts most, then the title, then the claim. Nil when a word is missing.
    static func match(_ f: Finding, _ query: String) -> Double? {
        var total = 0.0
        for w in query.lowercased().split(separator: " ").map(String.init) {
            if f.ids.contains(where: { $0.id.lowercased() == w }) { total += 12 }
            else if f.title.lowercased().contains(w) { total += 6 }
            else if f.claim.lowercased().contains(w) || f.plain?.lowercased().contains(w) == true { total += 2 }
            else if f.matches(w) || Theme.laneName(f.lane).lowercased().contains(w) { total += 1 }
            else { return nil }
        }
        return total
    }

    /// Best first. With `mix`, a field that just had several turns waits, so one busy field can't fill the first screen.
    static func sort(_ all: [Finding], query: String, reported: Set<String>, newest: Bool, mix: Bool = false, now: Date = Date()) -> [Finding] {
        let hits = all.enumerated().compactMap { i, f in match(f, query).map { (i: i, f: f, s: newest ? 0 : $0 + score(f, reported: reported, now: now)) } }
        if newest { return hits.sorted { $0.f.date != $1.f.date ? $0.f.date > $1.f.date : $0.i < $1.i }.map(\.f) }
        var rest = hits.sorted { $0.s != $1.s ? $0.s > $1.s : $0.i < $1.i }
        guard mix, query.isEmpty else { return rest.map(\.f) }
        var out: [Finding] = []
        while !rest.isEmpty {
            let recent = out.suffix(4).map(\.lane)
            var best = 0, top = -Double.infinity
            for (k, h) in rest.enumerated() {
                let s = h.s - 1.2 * Double(recent.filter { $0 == h.f.lane }.count)
                if s > top { (best, top) = (k, s) }
            }
            out.append(rest.remove(at: best).f)
        }
        return out
    }
}

struct Ledger: Decodable { let rows: [Finding]; var proofs: [Proof]? }

/// Something we sent to an outside service, and what to look for there to tell whether it landed.
struct Watch: Decodable, Hashable {
    let kind: String          // "oeis" or "ctgov"
    var seq: String?          // OEIS A-number
    var sent: String?         // what the OEIS edit adds
    var title: String?        // set when one result went out as two sequences, so their messages can be told apart
    var nct: String?          // ClinicalTrials.gov study
    var outcomes: [Int]?      // outcome measures, numbered from 1 in posted order
    var key: String?          // the field that is wrong
    var bad: String?          // its wrong value, still there until the registry fixes it
    var fix: String?          // what it should read

    var name: String { kind == "oeis" ? "OEIS \(seq ?? "")" : "ClinicalTrials.gov \(nct ?? "")" }

    var page: URL {
        kind == "oeis" ? URL(string: "https://oeis.org/\(Link.part(seq ?? ""))")!
                       : URL(string: "https://clinicaltrials.gov/study/\(Link.part(nct ?? ""))?tab=results")!
    }

    var api: URL {
        kind == "oeis" ? URL(string: "https://oeis.org/search?q=id:\(Link.part(seq ?? ""))&fmt=json")!
                       : URL(string: "https://clinicaltrials.gov/api/v2/studies/\(Link.part(nct ?? ""))?fields=OutcomeMeasuresModule")!
    }

    /// One line on what was sent or what is wrong, in plain words.
    var what: String {
        if kind == "oeis" { return "Sent: \(sent ?? "an edit")" }
        let n = (outcomes ?? []).map(String.init), one = n.count == 1
        let list = (one ? "Result " : "Results ") + (one ? n[0] : n.dropLast().joined(separator: ", ") + " and " + (n.last ?? ""))
        if let fix { return "\(list): the \(key == "ciLowerLimit" ? "bottom" : "top") of the range says \(bad ?? ""), should be \(fix)" }
        return "\(list) \(one ? "is" : "are") labelled \u{201C}\(bad ?? "")\u{201D}"
    }
}

enum Status: Equatable {
    case checking, offline
    case review, accepted, pending            // an OEIS edit
    case wrong(Int, of: Int), fixed           // registry cells still wrong, or all corrected

    var label: String {
        switch self {
        case .checking: return "Checking"
        case .offline: return "Offline"
        case .review: return "In review"
        case .accepted: return "Accepted"
        case .pending: return "Not in yet"
        case let .wrong(n, total): return total == 1 ? "Still wrong" : "\(n) of \(total) still wrong"
        case .fixed: return "Fixed"
        }
    }
}

/// Pure readers for each service's reply, kept apart from the network so a test can feed them saved payloads.
enum Check {
    /// OEIS: our edit is in review while the draft list names the sequence, accepted once the entry credits us.
    static func oeis(seq: String, drafts: String, entry: String, author: String = "Joshua Trommel") -> Status {
        if drafts.contains(seq) { return .review }
        return entry.contains(author) ? .accepted : .pending
    }

    /// ClinicalTrials.gov: count the listed outcome measures that still carry the wrong value anywhere inside them.
    static func ctgov(_ data: Data, outcomes: [Int], key: String, bad: String) -> Status {
        guard let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let results = root["resultsSection"] as? [String: Any],
              let module = results["outcomeMeasuresModule"] as? [String: Any],
              let measures = module["outcomeMeasures"] as? [Any] else { return .offline }
        let wrong = outcomes.filter { $0 >= 1 && $0 <= measures.count && holds(measures[$0 - 1], key: key, value: bad) }
        return wrong.isEmpty ? .fixed : .wrong(wrong.count, of: outcomes.count)
    }

    static func holds(_ node: Any, key: String, value: String) -> Bool {
        if let d = node as? [String: Any] {
            if let v = d[key], "\(v)" == value { return true }
            return d.values.contains { holds($0, key: key, value: value) }
        }
        if let a = node as? [Any] { return a.contains { holds($0, key: key, value: value) } }
        return false
    }

    /// A discovery's overall state: any registry cell still wrong wins, then review, then done.
    static func summary(_ watches: [Watch], _ all: [Status]) -> Status? {
        if all.isEmpty { return nil }
        if all.contains(.checking) { return .checking }
        let wrong = all.reduce(0) { acc, s in
            if case let .wrong(n, _) = s { return acc + n }
            return acc
        }
        if wrong > 0 { return .wrong(wrong, of: watches.reduce(0) { $0 + ($1.outcomes ?? []).count }) }
        if all.contains(.offline) { return .offline }
        if all.contains(.review) { return .review }
        if all.contains(.pending) { return .pending }
        return all.allSatisfy({ $0 == .fixed }) ? .fixed : .accepted
    }
}

@MainActor
final class Store: ObservableObject {
    @Published var discoveries: [Discovery] = []
    @Published var fields: [Field] = []
    @Published var findings: [Finding] = []
    @Published var status: [String: Status] = [:]   // keyed by "discovery id/watch index"
    @Published var checked: Date?
    @Published var notes: [String: [Note]] = [:]    // OEIS comments by sequence
    @Published var profile: Profile?
    @Published var marks = UserDefaults.standard.dictionary(forKey: "talkMarks") as? [String: Double] ?? [:]  // comments read or addressed
    @Published var proofs: [Proof] = []
    @Published var changed = 0  // counts marks made here, so the account can be told
    var gene = Gene.bundled
    private var busy = false
    private var listKey = "", listed: [Finding] = []

    static let remote = URL(string: "https://raw.githubusercontent.com/nulljosh/ergot/main/ledger/discoveries.json")!
    static let remoteLedger = URL(string: "https://raw.githubusercontent.com/nulljosh/ergot/main/ledger/ledger.json")!

    init(preview: [Discovery]? = nil, findings: [Finding]? = nil) {
        if let preview { discoveries = preview; self.findings = findings ?? []; return }
        if let url = Bundle.main.url(forResource: "discoveries", withExtension: "json"),
           let data = try? Data(contentsOf: url), let c = try? JSONDecoder().decode(Catalog.self, from: data) {
            discoveries = c.discoveries
        }
        if let url = Bundle.main.url(forResource: "ledger", withExtension: "json"),
           let data = try? Data(contentsOf: url), let l = try? JSONDecoder().decode(Ledger.self, from: data) {
            self.findings = l.rows; proofs = l.proofs ?? []
        }
        if let url = Bundle.main.url(forResource: "fields", withExtension: "json"),
           let data = try? Data(contentsOf: url), let b = try? JSONDecoder().decode(Fieldbook.self, from: data) {
            fields = b.fields
        }
    }

    /// Fields by how many findings they hold, most first; ties go by name.
    var lanes: [String] {
        let n = Dictionary(grouping: findings, by: \.lane).mapValues(\.count)
        return Set(findings.map(\.lane) + discoveries.map(\.lane)).sorted { (n[$0] ?? 0, $1) > (n[$1] ?? 0, $0) }
    }

    struct Refusal: Error { let message: String }

    /// A finding in plain English for a reader of the given age. The length guards against an id that now names another row.
    nonisolated static func explain(_ f: Finding, age: Int) async throws -> String {
        var c = URLComponents(string: "https://ergot.jaybulb.com/api/plain")!
        c.queryItems = [URLQueryItem(name: "id", value: f.id), URLQueryItem(name: "age", value: "\(age)"), URLQueryItem(name: "len", value: "\(f.claim.utf16.count)")]
        struct Reply: Decodable { let text, error: String? }
        var req = URLRequest(url: c.url!)
        req.timeoutInterval = 120  // it is written, then checked against the record, and sometimes written again
        let (data, _) = try await session.data(for: req)
        let reply = try JSONDecoder().decode(Reply.self, from: data)
        if let text = reply.text { return text }
        throw Refusal(message: reply.error ?? "That didn\u{2019}t load.")
    }

    func statuses(_ d: Discovery) -> [Status] { d.watch.indices.map { status["\(d.id)/\($0)"] ?? .checking } }
    func summary(_ d: Discovery) -> Status? { Check.summary(d.watch, statuses(d)) }

    /// One thread again, after a reply went out.
    func reload(_ seq: String) async {
        if let data = try? await Self.get(OEIS.history(seq)) { notes[seq] = OEIS.notes(String(decoding: data, as: UTF8.self)) }
    }

    /// Pull the newest list from GitHub, then check every watch and read the OEIS comments. Anything that fails keeps
    /// what was there before. Returns false when nothing at all got through, so the caller can try again soon.
    @discardableResult func refresh() async -> Bool {
        guard !busy else { return true }
        busy = true
        defer { busy = false }
        if let data = try? await Self.get(Self.remote), let c = try? JSONDecoder().decode(Catalog.self, from: data), !c.discoveries.isEmpty, c.discoveries != discoveries {
            discoveries = c.discoveries
        }
        if let data = try? await Self.get(Self.remoteLedger), let l = try? JSONDecoder().decode(Ledger.self, from: data), !l.rows.isEmpty {
            if l.rows != findings { listKey = ""; findings = l.rows }
            if let p = l.proofs, !p.isEmpty, p != proofs { proofs = p }
        }
        let drafts = (try? await Self.get(URL(string: "https://oeis.org/draft?user=Joshua%20Trommel")!)).map { String(decoding: $0, as: UTF8.self) }
        var watches = discoveries.flatMap { d in d.watch.enumerated().map { ("\(d.id)/\($0.offset)", $0.element) } }[...]
        var got: [String: Status] = [:]
        await withTaskGroup(of: (String, Status).self) { group in  // four at a time, so a public registry never sees a burst
            for _ in 0..<4 { if let (k, w) = watches.popFirst() { group.addTask { (k, await Self.check(w, drafts: drafts)) } } }
            for await (k, s) in group {
                got[k] = s
                if let (k, w) = watches.popFirst() { group.addTask { (k, await Self.check(w, drafts: drafts)) } }
            }
        }
        var next = status
        for (k, s) in got where s != .offline || next[k] == nil || next[k] == .checking { next[k] = s }
        if next != status { status = next }
        for seq in Set(discoveries.flatMap(\.watch).filter { $0.kind == "oeis" }.compactMap(\.seq)).sorted() where OEIS.valid(seq) {
            if let data = try? await Self.get(OEIS.history(seq)) { notes[seq] = OEIS.notes(String(decoding: data, as: UTF8.self)) }
        }
        if let data = try? await Self.get(OEIS.profile) { profile = Profile(name: OEIS.author, bio: OEIS.bio(String(decoding: data, as: UTF8.self))) }
        seed()
        await Alerts.tell(talks, unread: unread)
        let through = got.isEmpty || got.values.contains { $0 != .offline }
        if through { checked = Date() }
        return through
    }

    /// The list for one screen, kept until something it depends on changes: a redraw asks for it several times.
    func list(_ scope: Scope, query: String, newest: Bool) -> [Finding] {
        let key = "\(scope)|\(newest)|\(query)|\(findings.count)|\(findings.first?.id ?? "")|\(discoveries.count)"
        if key != listKey {
            listKey = key
            listed = Rank.sort(findings.filter(scope.holds), query: query, reported: reported, newest: newest, mix: !scope.isLane)
        }
        return listed
    }

    /// Results that also went to OEIS or a registry.
    var reported: Set<String> { Set(discoveries.flatMap(\.watch).compactMap { $0.seq ?? $0.nct }) }

    nonisolated static func check(_ w: Watch, drafts: String?) async -> Status {
        guard let data = try? await get(w.api) else { return .offline }
        if w.kind == "oeis" {
            guard let drafts else { return .offline }
            return Check.oeis(seq: w.seq ?? "", drafts: drafts, entry: String(decoding: data, as: UTF8.self))
        }
        return Check.ctgov(data, outcomes: w.outcomes ?? [], key: w.key ?? "", bad: w.bad ?? "")
    }

    /// No cookies and nothing kept on disk; only https; and a reply too big to be one of ours is refused.
    nonisolated static let session: URLSession = {
        let c = URLSessionConfiguration.ephemeral
        c.timeoutIntervalForRequest = 30
        c.httpCookieStorage = nil
        c.httpAdditionalHeaders = ["User-Agent": "Ergot/2.2 (+https://ergot.jaybulb.com)"]  // OEIS refuses blank agents
        return URLSession(configuration: c)
    }()

    nonisolated static func get(_ url: URL) async throws -> Data {
        guard url.scheme == "https" else { throw URLError(.unsupportedURL) }
        let (data, response) = try await session.data(from: url)
        guard (response as? HTTPURLResponse)?.statusCode == 200, data.count < 12_000_000 else { throw URLError(.badServerResponse) }
        return data
    }
}
