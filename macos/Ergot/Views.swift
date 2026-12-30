import SwiftUI
#if os(macOS)
import AppKit
#else
import UIKit
#endif

/// Colours from brand/tokens.css. Apple's greys behind, system blue to press. Sky is for what was only seen or is in review, so it never looks proved.
/// Text and icon sizes. On iPhone and iPad they follow the reader's text size; the Mac has no such setting.
func pt(_ n: CGFloat) -> CGFloat {
    #if os(iOS)
    UIFontMetrics(forTextStyle: n < 20 ? .body : .title1).scaledValue(for: n)
    #else
    n
    #endif
}

/// The least height of something to press: a fingertip needs 44 points, a pointer 28.
func hit(_ n: CGFloat) -> CGFloat {
    #if os(iOS)
    max(44, n)
    #else
    max(28, n)
    #endif
}

enum Theme {
    static let bg = dyn(0xFFFFFF, 0x1C1C1E), surface = dyn(0xF5F5F7, 0x2C2C2E), raised = dyn(0xE8E8ED, 0x3A3A3C)
    static let line = dyn(0xD2D2D7, 0x48484A), text = dyn(0x1D1D1F, 0xF5F5F7), sub = dyn(0x636366, 0xAEAEB2)
    static let accent = Color(hex: 0x0071E3), link = dyn(0x0066CC, 0x2997FF), sky = dyn(0x0071A4, 0x70D7FF)
    static let green = dyn(0x177A2A, 0x30D158), orange = dyn(0xC93400, 0xFF9F0A), yellow = dyn(0x816600, 0xFFD60A)
    static let red = dyn(0xD70015, 0xFF6961)
    static let purple = dyn(0x8944AB, 0xDA8FFF)

    static func dyn(_ light: UInt32, _ dark: UInt32) -> Color {
        #if os(macOS)
        return Color(nsColor: NSColor(name: nil) { a in
            NSColor(hex: a.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua ? dark : light)
        })
        #else
        return Color(uiColor: UIColor(dynamicProvider: { t in
            UIColor(hex: t.userInterfaceStyle == .dark ? dark : light)
        }))
        #endif
    }

    static func glyph(_ lane: String) -> String {
        ["cs": "cpu", "medicine": "stethoscope", "astronomy": "moon.stars", "math": "function", "physics": "atom",
         "chemistry": "testtube.2", "biology": "leaf", "statistics": "chart.bar", "earth": "globe.americas",
         "information": "antenna.radiowaves.left.and.right", "ai": "brain", "philosophy": "text.bubble"][lane] ?? "circle"
    }

    static func laneName(_ lane: String) -> String {
        ["cs": "Computer science", "medicine": "Medicine", "astronomy": "Astronomy", "math": "Math", "physics": "Physics",
         "chemistry": "Chemistry", "biology": "Biology", "statistics": "Statistics", "earth": "Earth science",
         "information": "Information", "ai": "AI", "philosophy": "Philosophy"][lane] ?? lane.capitalized
    }

    static func color(_ s: Status) -> Color {
        switch s {
        case .wrong: return orange
        case .fixed, .accepted: return green
        case .review: return sky
        case .pending: return yellow
        case .checking, .offline: return sub
        }
    }

    /// A claim class's name and colour. Strength reads left to right: proved, then candidate, then seen.
    static func kind(_ k: String) -> (String, Color) {
        switch k {
        case "machine-checked": return ("Computer-checked proof", green)
        case "written": return ("Proof on paper", green)
        case "candidate": return ("May be new", orange)
        case "literature": return ("Matches known work", purple)
        case "observed": return ("Seen in our checks", sky)
        default: return ("Note", sub)
        }
    }
}

/// A ScrollView, or a plain stack when the test renders the window to PNG: ImageRenderer cannot draw AppKit-backed scrolling.
struct Scroll<Content: View>: View {
    static var flat: Bool { ProcessInfo.processInfo.environment["SHOT"] != nil }
    @ViewBuilder let content: Content
    var body: some View {
        if Self.flat { Color.clear.overlay(alignment: .top) { content.fixedSize(horizontal: false, vertical: true) }.clipped() } else { ScrollView { content } }
    }
}

#if os(macOS)
extension NSColor {
    convenience init(hex: UInt32) {
        self.init(srgbRed: CGFloat(hex >> 16 & 0xFF) / 255, green: CGFloat(hex >> 8 & 0xFF) / 255, blue: CGFloat(hex & 0xFF) / 255, alpha: 1)
    }
}

extension Color {
    init(hex: UInt32) { self.init(nsColor: NSColor(hex: hex)) }
}
#else
extension UIColor {
    convenience init(hex: UInt32) {
        self.init(red: CGFloat(hex >> 16 & 0xFF) / 255, green: CGFloat(hex >> 8 & 0xFF) / 255, blue: CGFloat(hex & 0xFF) / 255, alpha: 1)
    }
}

extension Color {
    init(hex: UInt32) { self.init(uiColor: UIColor(hex: hex)) }
}
#endif

/// What the middle column lists.
enum Scope: Hashable {
    case all, messages, reported, oeis, proved, candidates, lab, fields, you, lane(String)

    var title: String {
        switch self {
        case .all: return "Everything"
        case .messages: return "Messages"
        case .reported: return "Reported"
        case .oeis: return "OEIS"
        case .proved: return "Proofs"
        case .candidates: return "May be new"
        case .lab: return "Try it"
        case .fields: return "Fieldbook"
        case .you: return "You"
        case let .lane(l): return Theme.laneName(l)
        }
    }

    func holds(_ f: Finding) -> Bool {
        switch self {
        case .all, .reported, .oeis: return true
        case .messages, .lab, .fields, .you: return false
        case .proved: return f.kind == "machine-checked" || f.kind == "written"
        case .candidates: return f.kind == "candidate"
        case let .lane(l): return f.lane == l
        }
    }
}

/// True when the window is too narrow for more than one column.
private struct NarrowKey: EnvironmentKey { static let defaultValue = false }
extension EnvironmentValues { var narrow: Bool { get { self[NarrowKey.self] } set { self[NarrowKey.self] = newValue } } }

@MainActor
struct ContentView: View {
    @EnvironmentObject var store: Store
    @StateObject var finder: Finder
    @State var scope: Scope
    @State var picked: String?
    @State var query: String
    let sample: String?  // an explanation to show in pictures
    @State var reading: Bool   // one-column windows show the list or the page, never both
    #if os(iOS)
    @State private var column = NavigationSplitViewColumn.content
    @Environment(\.dynamicTypeSize) private var textSize
    @Environment(\.horizontalSizeClass) private var width  // read here, because each iPad column calls itself compact
    #endif

    init(scope: Scope = .all, picked: String? = nil, query: String = "", reading: Bool = false, sample: String? = nil, finder: Finder? = nil) {
        _finder = StateObject(wrappedValue: finder ?? Finder())
        self.sample = sample
        _scope = State(initialValue: scope)
        _picked = State(initialValue: picked)
        _query = State(initialValue: query)
        _reading = State(initialValue: reading)
    }

    @AppStorage("newest") private var newest = false

    var findings: [Finding] { store.list(scope, query: query, newest: newest) }
    var reports: [Discovery] {
        store.discoveries.filter { query.isEmpty || $0.title.localizedCaseInsensitiveContains(query) || $0.plain.localizedCaseInsensitiveContains(query) }
    }

    var body: some View {
        #if os(macOS)
        VStack(spacing: 0) {
        GeometryReader { g in
            let w = g.size.width, side = w >= 1000, two = w >= 680
            HStack(spacing: 0) {
                if side {
                    Sidebar(scope: $scope).frame(width: 232)
                    Theme.line.frame(width: 1)
                }
                if scope == .you {
                    YouPage()
                } else if two || !reading {
                    listColumn(menu: !side)
                        .frame(width: two ? min(max(w * 0.3, 280), 380) : w)
                        .background(Theme.surface)
                }
                if scope != .you, two { Theme.line.frame(width: 1) }
                if scope != .you, two || reading {
                    detailColumn.environment(\.narrow, !two)
                        .overlay(alignment: .topLeading) {
                            if !two {
                                Button { reading = false } label: {
                                    Label("Back", systemImage: "chevron.left").font(.system(size: pt(14), weight: .medium)).foregroundStyle(Theme.link)
                                        .frame(height: 32).contentShape(Rectangle())
                                }
                                .buttonStyle(.plain).keyboardShortcut("[").padding(.leading, 24).padding(.top, 40)
                            }
                        }
                }
            }
            .frame(width: w, height: g.size.height)
        }
        Theme.line.frame(height: 1)
        TabBar(scope: $scope)
        }
        .background(Theme.bg)
        .foregroundStyle(Theme.text)
        .ignoresSafeArea()
        .onChange(of: scope) { _ in picked = nil; reading = false }
        #else
        VStack(spacing: 0) {
        if scope == .you {
            YouPage()
        } else {
        NavigationSplitView(preferredCompactColumn: $column) {
            // Every tap moves on, even on the section already open: a phone that went back to the menu must get in again.
            Sidebar(scope: Binding(get: { scope }, set: { scope = $0; column = .content }))
        } content: {
            listColumn(menu: false)
                .background(Theme.surface)
        } detail: {
            detailColumn.background(Theme.bg)
        }
        }
        Theme.line.frame(height: 1)
        TabBar(scope: Binding(get: { scope }, set: { scope = $0; column = .content }))
        }
        .background(Theme.bg)
        .foregroundStyle(Theme.text)
        .onChange(of: scope) { _ in picked = nil; query = "" }  // a phone hides the search box on the way, so an old search would be a surprise
        .environment(\.narrow, width == .compact)
        .id(textSize)  // pt() is read once per draw, so a new text size draws everything again
        #endif
    }

    func listColumn(menu: Bool) -> some View {
        VStack(spacing: 0) {
            ListHeader(title: scope.title, note: note, scope: menu ? $scope : nil, newest: [.messages, .reported, .oeis, .lab, .fields].contains(scope) ? nil : $newest, query: $query, prompt: scope == .oeis ? "Search all of OEIS" : "Search", readAll: scope == .messages && store.unread > 0)
            rows
        }
        .onChange(of: query) { q in if scope == .oeis { picked = nil; finder.look(q) } }
        .onChange(of: picked) { _ in finder.leave() }
        .onChange(of: scope) { s in finder.look(s == .oeis ? query : "") }
        .task(id: scope) { if scope == .oeis { await finder.latest() } }
    }

    var note: String {
        func count(_ n: Int, _ one: String, _ many: String) -> String { "\(n) \(n == 1 ? one : many)" }
        if scope == .lab { return count(labs.count, "thing to try", "things to try") }
        if scope == .fields { return count(fields.count, "question", "questions") }
        if scope == .proved { return count(proofs.count + findings.count, "proof", "proofs") }
        guard [.messages, .reported, .oeis].contains(scope) else { return count(findings.count, "result", "results") }
        return store.checked.map { "Checked \($0.formatted(date: .omitted, time: .shortened))" } ?? "Checking"
    }

    /// Findings under their day, newest first, so no row has to repeat its date.
    var days: [(String, [Finding])] {
        guard newest else { return [("", findings)] }
        return findings.reduce(into: []) { out, f in
            if out.last?.0 == f.date { out[out.count - 1].1.append(f) } else { out.append((f.date, [f])) }
        }
    }

    /// Phones and iPads use a List so the NavigationSplitView can push the detail on selection; the Mac keeps its scroll list.
    var rows: some View {
        #if os(macOS)
        Scroll {
            LazyVStack(alignment: .leading, spacing: 4) {
                if scope == .reported {
                    ForEach(reports) { d in
                        ReportRow(d: d, on: d.id == (reports.first { $0.id == picked } ?? reports.first)?.id)
                            .press { picked = d.id; reading = true }
                    }
                } else if scope == .messages {
                    VStack(alignment: .leading, spacing: 4) { messageRows }  // not lazy: a lazy stack kept a row's old status when it moved to another group
                } else if scope == .oeis {
                    oeisRows
                } else if scope == .lab {
                    labRows
                } else if scope == .fields {
                    fieldRows
                } else {
                    if scope == .proved { proofRows }
                    let days = days, current = currentFinding?.id
                    ForEach(days, id: \.0) { date, group in
                        if !date.isEmpty {
                            Text(day(date)).font(.system(size: pt(12), weight: .medium)).foregroundStyle(Theme.sub)
                                .padding(.horizontal, 12).padding(.top, date == days.first?.0 ? 0 : 24).padding(.bottom, 8)
                        }
                        ForEach(group) { f in
                            FindingRow(f: f, lead: scope.isLane ? nil : f.lane, on: proof == nil && f.id == current)
                                .press { picked = f.id; reading = true }
                        }
                    }
                }
                if shown == 0 {
                    Text(query.isEmpty ? "Nothing here yet." : "Nothing matches \u{201C}\(query)\u{201D}.")
                        .font(.body).foregroundStyle(Theme.sub).padding(.top, 32)
                }
            }
            .padding(.horizontal, 12).padding(.bottom, 24)
        }
        #else
        List(selection: $picked) {
            Group {
                if scope == .reported {
                    ForEach(reports) { d in
                        ReportRow(d: d, on: d.id == (reports.first { $0.id == picked } ?? reports.first)?.id).tag(d.id)
                    }
                } else if scope == .messages {
                    messageRows
                } else if scope == .oeis {
                    oeisRows
                } else if scope == .lab {
                    labRows
                } else if scope == .fields {
                    fieldRows
                } else {
                    if scope == .proved { proofRows }
                    ForEach(findings) { f in
                        FindingRow(f: f, lead: scope.isLane ? nil : f.lane, on: proof == nil && f.id == currentFinding?.id).tag(f.id)
                    }
                }
                if shown == 0 {
                    Text(query.isEmpty ? "Nothing here yet." : "Nothing matches \u{201C}\(query)\u{201D}.")
                        .font(.body).foregroundStyle(Theme.sub).padding(.top, 32)
                }
            }
            .listRowBackground(Color.clear).listRowSeparator(.hidden)  // these belong to the rows; on the List they do nothing
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        #endif
    }

    var shown: Int {
        switch scope {
        case .messages: return talks.count + fixes.count
        case .reported: return reports.count
        case .oeis: return 1
        case .lab: return labs.count
        case .fields: return fields.count
        case .proved: return proofs.count + findings.count
        default: return findings.count
        }
    }

    func has(_ parts: [String]) -> Bool { query.isEmpty || parts.contains { $0.localizedCaseInsensitiveContains(query) } }
    var labs: [Lab] { Lab.allCases.filter { has([$0.title, $0.note]) } }
    var fields: [Field] { scope == .fields ? store.fields.filter { has([$0.name, $0.domain, $0.question, $0.source]) } : [] }
    var field: Field? { fields.first { $0.id == picked } ?? fields.first }
    var fieldDomains: [String] { fields.reduce(into: [String]()) { if !$0.contains($1.domain) { $0.append($1.domain) } } }
    var proofs: [Proof] { scope == .proved ? store.proofs.filter { has([$0.title, $0.text, $0.level]) } : [] }
    var lab: Lab? { labs.first { $0.id == picked } ?? labs.first }
    var proof: Proof? { scope == .proved ? proofs.first { $0.id == picked } ?? (picked == nil || !findings.contains { $0.id == picked } ? proofs.first : nil) : nil }

    func heading(_ s: String, top: CGFloat = 24) -> some View {
        Text(s).font(.system(size: pt(12), weight: .medium)).foregroundStyle(Theme.sub).padding(.horizontal, 12).padding(.top, top).padding(.bottom, 8).accessibilityAddTraits(.isHeader)
    }

    @ViewBuilder var labRows: some View {
        ForEach(labs) { l in
            Row(title: l.title, note: l.note, color: l.open ? Theme.orange : Theme.sky, on: l == lab).tag(l.id).press { picked = l.id; reading = true }
        }
    }

    /// Each Fieldbook domain under its heading; the dot is filled once a lane has started the field.
    @ViewBuilder var fieldRows: some View {
        ForEach(fieldDomains, id: \.self) { dom in
            heading(dom, top: dom == fieldDomains.first ? 0 : 24)
            ForEach(fields.filter { $0.domain == dom }) { f in
                Row(title: f.question, note: f.name, color: f.lane == nil ? Theme.sub : Theme.sky, on: f.id == field?.id)
                    .tag(f.id).press { picked = f.id; reading = true }
            }
        }
    }

    @ViewBuilder var proofRows: some View {
        ForEach(["Proved", "Checked against known results"], id: \.self) { g in
            let group = proofs.filter { $0.group == g }
            if !group.isEmpty {
                heading(g, top: g == proofs.first?.group ? 0 : 24)
                ForEach(group) { p in Row(title: p.title, note: p.level, color: p.color, on: p.id == proof?.id).tag(p.id).press { picked = p.id; reading = true } }
            }
        }
        if !findings.isEmpty { heading("In the ledger", top: proofs.isEmpty ? 0 : 24) }
    }

    /// A search asks OEIS itself; with no search, your threads come first, then what is new there.
    @ViewBuilder var oeisRows: some View {
        if query.isEmpty { mineRows } else {
            ForEach(finder.found) { s in SequenceRow(s: s, on: s.id == sequence?.id).tag(s.id).press { finder.leave(); picked = s.id; reading = true } }
            if finder.busy { HStack(spacing: 8) { if !Scroll<EmptyView>.flat { ProgressView().controlSize(.small) }; Text("Asking OEIS").font(.system(size: pt(13))).foregroundStyle(Theme.sub) }.padding(12) }
            else if finder.more { Button("Show more") { finder.next() }.buttonStyle(.plain).font(.system(size: pt(13), weight: .medium)).foregroundStyle(Theme.link).padding(12) }
            else if finder.failed { Button("OEIS didn\u{2019}t answer. Try again") { finder.look(query) }.buttonStyle(.plain).font(.system(size: pt(13), weight: .medium)).foregroundStyle(Theme.link).padding(12) }
            else if finder.found.isEmpty { Text("OEIS has nothing for that.").font(.system(size: pt(14))).foregroundStyle(Theme.sub).padding(12) }
        }
    }

    var sequence: Entry? {
        finder.trail.last ?? (query.isEmpty ? finder.recent.first { $0.id == picked } : finder.found.first { $0.id == picked } ?? finder.found.first)
    }

    @ViewBuilder var mineRows: some View {
        Row(title: OEIS.author, note: "Your profile", color: Theme.sky, on: picked == "oeis/profile" || picked == nil)
            .tag("oeis/profile").press { finder.leave(); picked = "oeis/profile"; reading = true }
        Row(title: "More on OEIS", note: "Send one in, plots, music, index", color: Theme.sky, on: picked == "oeis/more")
            .tag("oeis/more").press { finder.leave(); picked = "oeis/more"; reading = true }
        if !finder.recent.isEmpty {
            heading("New on OEIS")
            ForEach(finder.recent) { s in SequenceRow(s: s, on: s.id == picked).tag(s.id).press { finder.leave(); picked = s.id; reading = true } }
        }
    }

    /// Messages: what needs an answer, what is new, then everything already dealt with.
    @ViewBuilder var messageRows: some View {
        let need = talks.filter(\.waiting), new = talks.filter { !$0.waiting && $0.unread }, old = talks.filter { !$0.waiting && !$0.unread }, open = message?.id
        if need.isEmpty, new.isEmpty, query.isEmpty, store.checked != nil {
            Label("You\u{2019}re all caught up", systemImage: "checkmark.circle.fill").font(.system(size: pt(13), weight: .medium)).foregroundStyle(Theme.green).padding(.horizontal, 12).padding(.bottom, 12)
        }
        ForEach([("Needs a reply", need), ("New", new), ("Earlier", old)], id: \.0) { name, group in
            if !group.isEmpty {
                heading(name, top: group.first?.id == (need + new + old).first?.id ? 0 : 24)
                ForEach(group) { t in TalkRow(t: t, on: t.id == open).tag(t.id).press { picked = t.id; reading = true } }
            }
        }
        if !fixes.isEmpty {
            heading("Fixed after we reported it", top: talks.isEmpty ? 0 : 24)
            ForEach(fixes) { d in ReportRow(d: d, on: d.id == picked).tag(d.id).press { picked = d.id; reading = true } }
        }
    }

    /// Reports where the registry has corrected at least one of the results we wrote about.
    var fixes: [Discovery] {
        reports.filter { d in store.statuses(d).contains { if case let .wrong(n, of) = $0 { return n < of } else { return $0 == .fixed } } }
    }
    var message: Talk? { fixes.contains { $0.id == picked } ? nil : talks.first { $0.id == picked } ?? talks.first }

    var talks: [Talk] {
        store.talks.filter { t in query.isEmpty || ([t.title, t.seq] + t.notes.map { $0.user + " " + $0.text }).contains { $0.localizedCaseInsensitiveContains(query) } }
    }

    var detailColumn: some View {
        Group {
            if scope == .lab {
                if let lab { LabDetail(lab: lab, gene: store.gene).id(lab.id) } else { Spacer() }
            } else if scope == .fields {
                if let field { FieldDetail(f: field).id(field.id) } else { Spacer() }
            } else if let p = proof {
                ProofDetail(p: p).id(p.id)
            } else if scope == .oeis, let s = sequence {
                SequenceDetail(s: s, finder: finder).id(s.id)
            } else if scope == .oeis, !query.isEmpty {
                Spacer()
            } else if scope == .oeis, picked == "oeis/more" {
                ToolsDetail()
            } else if scope == .oeis {
                ProfileDetail()
            } else if scope == .messages {
                if let t = message { TalkDetail(t: t).id(t.id) } else if let d = fixes.first(where: { $0.id == picked }) { ReportDetail(d: d).id(d.id) } else { Spacer() }
            } else if scope == .reported {
                if let d = reports.first(where: { $0.id == picked }) ?? reports.first { ReportDetail(d: d).id(d.id) } else { Spacer() }
            } else if let f = currentFinding {
                FindingDetail(f: f, sample: sample).id(f.id)
            } else {
                Spacer()
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    var currentFinding: Finding? { findings.first { $0.id == picked } ?? findings.first }
}

extension Scope {
    static let library: [Scope] = [.all, .messages, .reported, .oeis, .proved, .candidates, .lab, .fields]
    var icon: String {
        switch self {
        case .all: return "tray.full"
        case .reported: return "paperplane"
        case .messages: return "bubble.left.and.bubble.right"
        case .oeis: return "list.number"
        case .proved: return "checkmark.seal"
        case .candidates: return "sparkles"
        case .lab: return "slider.horizontal.3"
        case .fields: return "square.grid.3x3"
        case .you: return "person.crop.circle"
        case let .lane(l): return Theme.glyph(l)
        }
    }
    var isLane: Bool { if case .lane = self { return true } else { return false } }
}

struct ListHeader: View {
    let title: String
    let note: String
    let scope: Binding<Scope>?   // set when the sidebar is hidden: the title becomes the menu
    let newest: Binding<Bool>?   // nil where the order is fixed
    @Binding var query: String
    var prompt = "Search"
    var readAll = false          // offer to mark every message read
    @EnvironmentObject var store: Store
    @FocusState private var typing: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                if let scope, !Scroll<EmptyView>.flat {
                    Menu {
                        ForEach(Scope.library, id: \.self) { s in Button(s.title) { scope.wrappedValue = s } }
                        Divider()
                        ForEach(store.lanes, id: \.self) { l in Button(Theme.laneName(l)) { scope.wrappedValue = .lane(l) } }
                    } label: { Text(title).font(.system(size: pt(20), weight: .bold)).accessibilityAddTraits(.isHeader) }
                        #if os(macOS)
                        .menuStyle(.borderlessButton).padding(.leading, -2)  // the system insets it by 2
                        #endif
                        .fixedSize()
                } else {
                    Text(title).font(.system(size: pt(20), weight: .bold)).lineLimit(1).accessibilityAddTraits(.isHeader)
                    if scope != nil { Image(systemName: "chevron.down").font(.system(size: pt(11), weight: .semibold)).foregroundStyle(Theme.sub) }
                }
                Spacer(minLength: 0)
            }
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass").font(.system(size: pt(13))).foregroundStyle(Theme.sub)
                if Scroll<EmptyView>.flat {
                    Text(query.isEmpty ? prompt : query).font(.system(size: pt(14))).foregroundStyle(query.isEmpty ? Theme.sub : Theme.text)
                    Spacer()
                } else {
                    TextField(prompt, text: $query, prompt: Text(prompt).foregroundColor(Theme.sub)).textFieldStyle(.plain).font(.system(size: pt(14))).focused($typing)
                        .onAppear {  // a window gives its first text field the keyboard; leave it alone until someone asks
                            DispatchQueue.main.async { typing = false }
                        }
                        .background(Button("") { typing = true }.keyboardShortcut("f").opacity(0).accessibilityHidden(true))
                    if !query.isEmpty {
                        Button { query = "" } label: { Image(systemName: "xmark.circle.fill").foregroundStyle(Theme.sub).frame(minWidth: hit(0), minHeight: hit(0)).contentShape(Rectangle()) }
                            .buttonStyle(.plain).help("Clear the search").accessibilityLabel("Clear the search")
                    }
                }
            }
            .padding(.horizontal, 12).frame(minHeight: hit(32))
            .background(Theme.raised.opacity(0.6), in: RoundedRectangle(cornerRadius: 8))
            // Under the search, not beside the title: a long field name and a count never fit on one line in a small window.
            HStack(spacing: 8) {
                Text(note).font(.system(size: pt(12)).monospacedDigit()).foregroundStyle(Theme.sub)
                Spacer(minLength: 8)
                if let newest {
                    Button { newest.wrappedValue.toggle() } label: {
                        Label(newest.wrappedValue ? "Newest" : "Top", systemImage: "arrow.up.arrow.down").font(.system(size: pt(12), weight: .medium)).foregroundStyle(Theme.link).fixedSize().frame(minHeight: hit(20)).contentShape(Rectangle())
                    }
                    .buttonStyle(.plain).help(newest.wrappedValue ? "Newest first. Click for the strongest first." : "Strongest and newest evidence first. Click for newest first.")
                } else if readAll {
                    Button("Mark all read") { store.markAllRead() }
                        .buttonStyle(.plain).font(.system(size: pt(12), weight: .medium)).foregroundStyle(Theme.link).fixedSize().frame(minHeight: hit(20))
                }
            }
            .lineLimit(1).frame(minHeight: hit(20))
        }
        .padding(.horizontal, 24).padding(.bottom, 12)
        #if os(macOS)
        .padding(.top, 48)
        #else
        .padding(.top, 12)
        #endif
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct Sidebar: View {
    @EnvironmentObject var store: Store
    @Binding var scope: Scope
    @AppStorage("allFields") private var all = false

    /// The five busiest fields, plus the open one; the rest wait behind "All fields".
    var lanes: [String] {
        let top = Array(store.lanes.prefix(5))
        if all { return store.lanes }
        if case let .lane(l) = scope, !top.contains(l) { return top + [l] }
        return top
    }

    var body: some View {
        #if os(macOS)
        Scroll { items.padding(.horizontal, 12).padding(.top, 52).padding(.bottom, 24) }
        #else
        let current = $scope
        let selection = Binding<Scope?>(get: { current.wrappedValue }, set: { if let s = $0 { current.wrappedValue = s } })
        List(selection: selection) { items.listRowBackground(Theme.surface) }.listStyle(.sidebar).scrollContentBackground(.hidden).background(Theme.bg)
        #endif
    }

    var items: some View {
        VStack(alignment: .leading, spacing: 2) {
            ForEach(Scope.library, id: \.self) { s in
                item(s, s.title, s.icon, nil, new: s == .messages ? store.unread : 0)
            }
            Text("Fields").font(.system(size: pt(12), weight: .medium)).foregroundStyle(Theme.sub)
                .padding(.horizontal, 12).padding(.top, 24).padding(.bottom, 8)
            ForEach(lanes, id: \.self) { l in
                item(.lane(l), Theme.laneName(l), Theme.glyph(l), store.findings.filter { $0.lane == l }.count)
            }
            if store.lanes.count > 5 {
                Button { withAnimation(.easeInOut(duration: 0.2)) { all.toggle() } } label: {
                    Text(all ? "Show fewer" : "All fields").font(.system(size: pt(13))).foregroundStyle(Theme.sub)
                        .padding(.leading, pt(20) + 20).frame(maxWidth: .infinity, minHeight: hit(32), alignment: .leading).contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
    }

    func item(_ s: Scope, _ name: String, _ icon: String, _ n: Int?, new: Int = 0) -> some View {
        let on = scope == s
        return HStack(spacing: 8) {
            Image(systemName: icon).font(.system(size: pt(14))).frame(width: pt(20)).foregroundStyle(on ? Theme.link : Theme.sub).accessibilityHidden(true)
            Text(name).font(.system(size: pt(14), weight: on ? .semibold : .regular)).lineLimit(1)
            Spacer(minLength: 4)
            if let n { Text("\(n)").font(.system(size: pt(12)).monospacedDigit()).foregroundStyle(Theme.sub) }
            if new > 0 { Badge(n: new).accessibilityLabel("\(new) new") }
        }
        .padding(.horizontal, 12).frame(minHeight: hit(32))
        .background(on ? Theme.raised : .clear, in: RoundedRectangle(cornerRadius: 8))
        .contentShape(Rectangle())
        .press { scope = s }
        .accessibilityElement(children: .combine).accessibilityAddTraits(on ? [.isButton, .isSelected] : .isButton)
        .tag(s)
    }
}

/// The bar along the bottom: the results, what editors said, and your sign-ins.
struct TabBar: View {
    @Binding var scope: Scope
    @EnvironmentObject var store: Store

    var body: some View {
        HStack(spacing: 0) {
            tab(.all, "Results", "tray.full", on: scope != .messages && scope != .you)
            tab(.messages, "Messages", "bubble.left.and.bubble.right", on: scope == .messages, new: store.unread)
            tab(.you, "You", "person.crop.circle", on: scope == .you)
        }
        .frame(maxWidth: 420).frame(maxWidth: .infinity)
        .background(Theme.surface)
    }

    private func tab(_ s: Scope, _ name: String, _ icon: String, on: Bool, new: Int = 0) -> some View {
        Button { scope = s } label: {
            VStack(spacing: 2) {
                Image(systemName: icon).font(.system(size: pt(18))).frame(height: pt(22))
                    .overlay(alignment: .topTrailing) { if new > 0 { Badge(n: new).offset(x: 14, y: -4) } }
                Text(name).font(.system(size: pt(11), weight: .medium))
            }
            .foregroundStyle(on ? Theme.link : Theme.sub)
            .frame(maxWidth: .infinity, minHeight: hit(48)).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(new > 0 ? "\(name), \(new) new" : name == "Results" ? "Results tab" : name + " tab")
        .accessibilityAddTraits(on ? .isSelected : [])
    }
}

/// The two sign-ins and who you are on OEIS. Both are optional: reading needs neither.
struct YouPage: View {
    @EnvironmentObject var account: Account
    @State private var signing = false

    var body: some View {
        VStack(spacing: 0) {
            ProfileDetail()
            Theme.line.frame(height: 1)
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Ergot account").font(.system(size: pt(14), weight: .semibold))
                    Text(account.email ?? "Keeps what you\u{2019}ve read in step across devices.").font(.system(size: pt(13))).foregroundStyle(Theme.sub)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
                SoftButton(title: account.signedIn ? "Manage" : "Sign in to sync", icon: "arrow.triangle.2.circlepath") { signing = true }
            }
            .frame(maxWidth: 620).padding(24)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.bg)
        .sheet(isPresented: $signing) { AccountSheet() }
    }
}

/// How many messages are waiting.
struct Badge: View {
    let n: Int
    var body: some View {
        Text("\(n)").font(.system(size: pt(12), weight: .semibold).monospacedDigit()).foregroundStyle(.white)
            .padding(.horizontal, 4).frame(minWidth: pt(20), minHeight: pt(20)).background(Theme.accent, in: Capsule()).fixedSize()
    }
}

struct Pill: View {
    let text: String
    let color: Color
    var body: some View {
        Text(text).font(.system(.subheadline, weight: .semibold))
            .foregroundStyle(color)
            .padding(.horizontal, 8).frame(minHeight: 22)
            .background(color.opacity(0.14), in: Capsule())
    }
}

/// Short dates, "Nov 24, 2026", from the ledger's ISO days.
func day(_ iso: String) -> String {
    Days.iso.date(from: iso).map { $0.formatted(.dateTime.month(.abbreviated).day().year()) } ?? iso
}

extension View {
    /// A whole row you can press. On the Mac it is a real button, so VoiceOver and the keyboard can press it too;
    /// on iOS the List around it already does that, and a button would take the tap from its selection.
    @ViewBuilder func press(_ act: @escaping () -> Void) -> some View {
        #if os(macOS)
        Button(action: act) { self }.buttonStyle(.plain)
        #else
        onTapGesture(perform: act)
        #endif
    }
}

/// A row is one title and one quiet line; the dot carries the evidence colour.
struct Row: View {
    let title: String, note: String, color: Color, on: Bool
    #if os(iOS)
    @Environment(\.dynamicTypeSize) private var textSize
    private var big: Bool { textSize.isAccessibilitySize }  // large text wraps instead of being cut off
    #else
    private let big = false
    #endif
    @Environment(\.narrow) private var narrow
    private var lit: Bool { on && !narrow }  // a phone never shows the list beside the page, so no row is "open"

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.system(size: pt(14), weight: .medium)).lineSpacing(1).lineLimit(big ? nil : 3).fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 8) {
                Circle().fill(color).frame(width: 6, height: 6)
                Text(note).font(.system(size: pt(12))).foregroundStyle(Theme.sub).lineLimit(big ? nil : 1)
            }
        }
        .padding(.horizontal, 12).padding(.vertical, 8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(lit ? Theme.raised : .clear, in: RoundedRectangle(cornerRadius: 8))
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine).accessibilityAddTraits(lit ? [.isButton, .isSelected] : .isButton)
    }
}

struct FindingRow: View {
    let f: Finding
    let lead: String?
    let on: Bool
    var body: some View {
        let (name, color) = Theme.kind(f.kind)
        Row(title: f.title, note: [lead.map(Theme.laneName), name].compactMap { $0 }.joined(separator: " \u{00B7} "), color: color, on: on)
    }
}

struct ReportRow: View {
    @EnvironmentObject var store: Store
    let d: Discovery
    let on: Bool
    var body: some View {
        let s = store.summary(d)
        Row(title: d.title, note: s?.label ?? "Not reported yet", color: s.map(Theme.color) ?? Theme.sub, on: on)
    }
}

/// A section that stays folded until asked for, and remembers the choice.
struct Fold<Content: View>: View {
    let title: String
    @AppStorage private var open: Bool
    let content: Content
    init(_ title: String, key: String, @ViewBuilder content: () -> Content) {
        self.title = title
        _open = AppStorage(wrappedValue: false, "fold." + key)
        self.content = content()
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Theme.line.frame(height: 1)
            Button { withAnimation(.easeInOut(duration: 0.2)) { open.toggle() } } label: {
                HStack {
                    Text(title).font(.system(size: pt(15), weight: .semibold))
                    Spacer()
                    Image(systemName: "chevron.right").font(.system(size: pt(12), weight: .semibold)).foregroundStyle(Theme.sub).rotationEffect(.degrees(open ? 90 : 0))
                }
                .frame(height: 48).contentShape(Rectangle())
            }
            .buttonStyle(.plain).accessibilityValue(open ? "Open" : "Closed")
            if open { content.padding(.bottom, 24) }
        }
    }
}

/// Ledger text with its `code` spans set in a monospaced face instead of showing the backticks.
func rich(_ s: String) -> Text {
    let s = s.last.map { $0.isLetter || $0.isNumber || $0 == ")" || $0 == "`" } == true ? s + "." : s  // ledger cells drop the last full stop
    // and start in lower case, as a table does; a sentence on its own does not
    return (s.prefix(1).uppercased() + s.dropFirst()).components(separatedBy: "`").enumerated().reduce(Text("")) { out, p in
        out + (p.offset % 2 == 1 ? Text(p.element).font(.system(size: pt(14), design: .monospaced)) : Text(p.element))
    }
}

/// A titled card of rows split by hairlines.
struct Card<Content: View>: View {
    let title: String
    @ViewBuilder let content: Content
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.system(.body, weight: .semibold)).foregroundStyle(Theme.sub)
            VStack(alignment: .leading, spacing: 0) { content }
                .background(Theme.surface, in: RoundedRectangle(cornerRadius: 12))
                .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(Theme.line))
        }
    }
}

struct Hairline: View { var body: some View { Theme.line.frame(height: 1).padding(.leading, 16) } }

/// Copy an identifier, then open its page; both are one click.
struct RefRow: View {
    @Environment(\.openURL) var open
    let id: String
    let name: String
    let url: URL
    @State var copied = false

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(id).font(.system(size: pt(14), weight: .semibold, design: .monospaced)).textSelection(.enabled)
                Text(name).font(.callout).foregroundStyle(Theme.sub)
            }
            Spacer(minLength: 12)
            Button {
                copy(id)
                copied = true
                Task { try? await Task.sleep(nanoseconds: 1_400_000_000); copied = false }
            } label: {
                Image(systemName: copied ? "checkmark" : "doc.on.doc").font(.body)
                    .foregroundStyle(copied ? Theme.green : Theme.sub).frame(minWidth: hit(28), minHeight: hit(28)).contentShape(Rectangle())
            }
            .buttonStyle(.plain).help("Copy \(id)").accessibilityLabel("Copy \(id)")
            Button { open(url) } label: {
                Image(systemName: "arrow.up.right.square").font(.system(size: pt(14))).foregroundStyle(Theme.sub)
                    .frame(minWidth: hit(28), minHeight: hit(28)).contentShape(Rectangle())
            }
            .buttonStyle(.plain).help("Open on \(name)").accessibilityLabel("Open \(id) on \(name)")
        }
        .padding(.horizontal, 16).frame(minHeight: 52)
    }
}

struct DetailFrame<Content: View>: View {
    @Environment(\.narrow) private var narrow
    #if os(iOS)
    private var side: CGFloat { narrow ? 20 : 40 }
    private let top: CGFloat = 12  // the navigation bar already makes room
    #else
    private var side: CGFloat { narrow ? 24 : 40 }
    private var top: CGFloat { narrow ? 88 : 56 }
    #endif
    @ViewBuilder let content: Content
    var body: some View {
        Scroll {
            VStack(alignment: .leading, spacing: 24) { content }
                .frame(maxWidth: 620, alignment: .leading)
                .padding(.horizontal, side).padding(.top, top).padding(.bottom, 48)
                .frame(maxWidth: .infinity)
        }
    }
}

/// The top of a page: where and when, the title, then how strong the evidence is.
struct PageHead: View {
    let lane: String, date: String, title: String, kind: String
    var body: some View {
        let (name, color) = Theme.kind(kind)
        VStack(alignment: .leading, spacing: 8) {
            Text("\(Theme.laneName(lane)) \u{00B7} \(day(date))").font(.system(size: pt(13))).foregroundStyle(Theme.sub)
            Text(title).font(.system(size: pt(26), weight: .bold)).tracking(-0.4).lineSpacing(2).fixedSize(horizontal: false, vertical: true).textSelection(.enabled).accessibilityAddTraits(.isHeader)
            HStack(spacing: 8) {
                Circle().fill(color).frame(width: 8, height: 8)
                Text(name).font(.system(size: pt(13), weight: .semibold)).foregroundStyle(color)
            }
        }
    }
}

/// The result in plain English for a reader of any age, written by the site's explain service when asked.
struct Explain: View {
    let f: Finding
    @AppStorage("age") private var age = 12.0
    @State private var open = false
    @State private var text: String?
    @State private var problem: String?
    @State private var job: Task<Void, Never>?

    init(f: Finding, sample: String? = nil) {
        self.f = f
        _open = State(initialValue: sample != nil)
        _text = State(initialValue: sample)
    }

    private let by = "Written by AI from the exact claim below, which is the record."

    var body: some View {
        if open {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 12) {
                    Text("For age \(Int(age))").font(.system(size: pt(14), weight: .semibold).monospacedDigit()).frame(minWidth: 84, alignment: .leading)
                    if Scroll<EmptyView>.flat {  // pictures can't draw a real slider
                        GeometryReader { g in
                            let x = g.size.width * (age - 5) / 75
                            ZStack(alignment: .leading) {
                                Capsule().fill(Theme.line).frame(height: 4)
                                Capsule().fill(Theme.link).frame(width: x, height: 4)
                                Circle().fill(.white).shadow(radius: 1).frame(width: 18, height: 18).offset(x: x - 9)
                            }.frame(maxHeight: .infinity)
                        }.frame(height: 20)
                    } else {
                        Slider(value: $age, in: 5...80, onEditingChanged: { if !$0 { load() } }).accessibilityLabel("Reader\u{2019}s age").accessibilityValue("\(Int(age))")
                    }
                    Button { open = false; job?.cancel() } label: { Image(systemName: "xmark").font(.system(size: pt(12), weight: .semibold)).foregroundStyle(Theme.sub).frame(minWidth: hit(28), minHeight: hit(28)).contentShape(Rectangle()) }
                        .buttonStyle(.plain).help("Close").accessibilityLabel("Close the explanation")
                }
                if let text {
                    Text(text).font(.system(size: pt(16))).lineSpacing(6).fixedSize(horizontal: false, vertical: true).textSelection(.enabled)
                    Text(by).font(.system(size: pt(12))).foregroundStyle(Theme.sub)
                } else if let problem {
                    HStack(spacing: 12) {
                        Text(problem).font(.system(size: pt(14))).foregroundStyle(Theme.sub)
                        Button("Try again") { load() }
                    }
                } else {
                    HStack(spacing: 8) { ProgressView().controlSize(.small); Text("Writing it, then checking it. This can take a minute.").font(.system(size: pt(14))).foregroundStyle(Theme.sub) }
                }
            }
            .padding(16)
            .background(Theme.surface, in: RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(Theme.line))
        } else {
            if let plain = f.plain {
                VStack(alignment: .leading, spacing: 8) {
                    Text(plain).font(.system(size: pt(17))).lineSpacing(7).fixedSize(horizontal: false, vertical: true).textSelection(.enabled)
                    Text(by).font(.system(size: pt(12))).foregroundStyle(Theme.sub)
                }
            }
            Button { open = true; load() } label: {
                Label(f.plain == nil ? "Explain it simply" : "Change reading age", systemImage: f.plain == nil ? "text.bubble" : "slider.horizontal.3").font(.system(size: pt(14), weight: .semibold)).foregroundStyle(Theme.link)
                    .padding(.horizontal, 16).frame(minHeight: hit(36)).background(Theme.raised, in: Capsule()).contentShape(Capsule())
            }
            .buttonStyle(.plain).help("Read this rewritten for any age, from 5 to 80")
        }
    }

    func load() {
        job?.cancel()
        text = nil; problem = nil
        let years = Int(age)
        if years <= 14, let plain = f.plain { text = plain; return }  // already written, so nobody waits
        job = Task {
            do {
                let s = try await Store.explain(f, age: years)
                if !Task.isCancelled { text = s }
            } catch {
                if !Task.isCancelled { problem = (error as? Store.Refusal)?.message ?? "That didn\u{2019}t load." }
            }
        }
    }
}

struct FindingDetail: View {
    @Environment(\.openURL) var open
    let f: Finding
    var sample: String?

    /// The lab's own wording, for someone who knows the field.
    func claim(_ size: CGFloat) -> some View {
        rich(f.claim).font(.system(size: pt(size))).lineSpacing(size == 16 ? 7 : 5).fixedSize(horizontal: false, vertical: true).textSelection(.enabled)
    }

    var body: some View {
        DetailFrame {
            PageHead(lane: f.lane, date: f.date, title: f.title, kind: f.kind)
            Explain(f: f, sample: sample)
            if f.plain == nil { claim(16) }

            let steps = [("How strong it is", f.level), ("The second method", f.check), ("What the literature says", f.literature), ("Where it stands", f.status)].filter { !$0.1.isEmpty }
            VStack(alignment: .leading, spacing: 0) {
                if f.plain != nil { Fold("The exact claim", key: "claim") { claim(15) } }
                Fold("How it was checked", key: "checked") {
                    // Numbered steps on one rail, in the order the lab works: a result, a second method
                    // that shares no code with the first, the papers, then what is next.
                    VStack(alignment: .leading, spacing: 0) {
                        ForEach(Array(steps.enumerated()), id: \.offset) { i, s in
                            HStack(alignment: .top, spacing: 12) {
                                VStack(spacing: 0) {
                                    Text("\(i + 1)").font(.system(size: pt(12), weight: .semibold).monospacedDigit()).foregroundStyle(Theme.link)
                                        .frame(width: 24, height: 24).overlay(Circle().strokeBorder(Theme.link, lineWidth: 1.5))
                                    if i < steps.count - 1 { Rectangle().fill(Theme.line).frame(width: 1.5).frame(maxHeight: .infinity) }
                                }
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(s.0).font(.system(size: pt(13), weight: .semibold)).foregroundStyle(Theme.sub)
                                    rich(s.1).font(.system(size: pt(15))).lineSpacing(4).fixedSize(horizontal: false, vertical: true).textSelection(.enabled)
                                }
                                .padding(.top, 4).padding(.bottom, i < steps.count - 1 ? 16 : 0)
                            }
                            .accessibilityElement(children: .combine)   // reads "1, What the first method shows, ..."
                        }
                    }
                }
                if !f.ids.isEmpty {
                    Fold(f.ids.count == 1 ? "1 source" : "\(f.ids.count) sources", key: "sources") {
                        VStack(alignment: .leading, spacing: 0) {
                            ForEach(Array(f.ids.enumerated()), id: \.offset) { _, r in if let page = r.page { RefRow(id: r.id, name: r.name, url: page).padding(.horizontal, -16) } }
                        }
                    }
                }
                Theme.line.frame(height: 1)
            }
            Button { open(f.source) } label: {
                Label("Open in the ledger", systemImage: "arrow.up.right").font(.system(size: pt(14), weight: .medium)).foregroundStyle(Theme.link)
                    .frame(minHeight: hit(0)).contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
    }
}

/// One Fieldbook field: its question, what it is checked against, and whether a lane has started it.
struct FieldDetail: View {
    let f: Field
    var body: some View {
        DetailFrame {
            VStack(alignment: .leading, spacing: 8) {
                Text("\(f.domain) \u{00B7} \(f.name)").font(.system(size: pt(13))).foregroundStyle(Theme.sub)
                Text(f.question).font(.system(size: pt(26), weight: .bold)).tracking(-0.4).lineSpacing(2).fixedSize(horizontal: false, vertical: true).textSelection(.enabled).accessibilityAddTraits(.isHeader)
            }
            Card(title: "Checked against") {
                Text(f.source).font(.body).padding(16).frame(maxWidth: .infinity, alignment: .leading).textSelection(.enabled)
            }
            Prose(f.lane.map { "The first result is in \(Theme.laneName($0))." } ?? "The question is set. The study has not started.", quiet: true)
        }
    }
}

struct ReportDetail: View {
    @EnvironmentObject var store: Store
    @Environment(\.openURL) var open
    let d: Discovery

    var body: some View {
        DetailFrame {
            PageHead(lane: d.lane, date: d.date, title: d.title, kind: d.level)
            Text(d.plain).font(.system(size: pt(16))).lineSpacing(7).fixedSize(horizontal: false, vertical: true).textSelection(.enabled)

            if d.watch.isEmpty {
                Card(title: "Not reported yet") {
                    Text("This one lives in the lab for now. Nothing outside has been asked to change.")
                        .font(.body).foregroundStyle(Theme.sub).padding(16)
                }
            }
            ForEach(["oeis", "ctgov"], id: \.self) { kind in
                let rows = d.watch.enumerated().filter { $0.element.kind == kind }
                if !rows.isEmpty {
                    Card(title: kind == "oeis" ? "Sent to OEIS" : "Reported to ClinicalTrials.gov, \(rows.count) \(rows.count == 1 ? "trial" : "trials")") {
                        ForEach(Array(rows.enumerated()), id: \.offset) { j, row in
                            if j > 0 { Hairline() }
                            watchRow(row.element, store.status["\(d.id)/\(row.offset)"] ?? .checking)
                        }
                    }
                }
            }

            Button { open(Link.repo(d.source)) } label: {
                Label("Read the work", systemImage: "arrow.up.right")
                    .font(.system(size: pt(14), weight: .semibold)).foregroundStyle(Theme.link)
                    .frame(minHeight: hit(0)).contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
    }

    func watchRow(_ w: Watch, _ s: Status) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 8) {
                RefRow(id: w.kind == "oeis" ? w.seq ?? "" : w.nct ?? "", name: w.what, url: w.page)
            }
            HStack { Pill(text: s.label, color: Theme.color(s)) }.padding(.leading, 16).padding(.bottom, 12)
        }
    }
}
