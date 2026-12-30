import SwiftUI

/// The site's hands-on experiments, worked out on this machine. Pure functions first, so the tests can check them.
enum Lab: String, CaseIterable, Identifiable {
    case collatz, goldbach, sat, gene
    var id: String { "try/" + rawValue }
    var title: String {
        switch self {
        case .collatz: return "The long way home"
        case .goldbach: return "Two primes, one even number"
        case .sat: return "Simple rules, no way out"
        case .gene: return "One letter, a different protein"
        }
    }
    var note: String {
        switch self {
        case .collatz: return "Collatz, an open problem"
        case .goldbach: return "Goldbach, an open problem"
        case .sat: return "True or false"
        case .gene: return "The HBB gene"
        }
    }
    var open: Bool { self == .collatz || self == .goldbach }

    static let cap = 1000

    /// Halve even numbers, triple odd ones and add one, until 1, the step cap, or a value too big to hold.
    static func orbit(_ start: Int) -> [Int] {
        guard start > 0 else { return [] }
        var out = [start], n = start
        while n != 1, out.count <= cap {
            if n % 2 == 0 { n /= 2 } else {
                let (m, over) = n.multipliedReportingOverflow(by: 3)
                guard !over, m < Int.max else { break }
                n = m + 1
            }
            out.append(n)
        }
        return out
    }

    /// Every way to write an even number as two primes, each pair once, smaller prime first.
    static func pairs(_ n: Int) -> [(Int, Int)] {
        guard n >= 4, n % 2 == 0 else { return [] }
        var prime = [Bool](repeating: true, count: n + 1)
        prime[0] = false; prime[1] = false
        var d = 2
        while d * d <= n { if prime[d] { for k in stride(from: d * d, through: n, by: d) { prime[k] = false } }; d += 1 }
        return (2...n / 2).filter { prime[$0] && prime[n - $0] }.map { ($0, n - $0) }
    }

    static func rules(_ x: Bool, _ y: Bool) -> [(String, Bool)] {
        [("x or y", x || y), ("x or not y", x || !y), ("not x or y", !x || y), ("not x or not y", !x || !y)]
    }

    /// A whole number typed with or without separators, if it is in range.
    static func number(_ s: String, in range: ClosedRange<Int>) -> Int? {
        Int(s.filter { $0 != "," && $0 != " " }).flatMap { range.contains($0) ? $0 : nil }
    }
}

/// One single-letter change to HBB, as the lab's Biopython run recorded it (biology/landing/results.json and study.json).
struct Variant: Decodable, Identifiable {
    let variant, accession, reference_codon, mutant_codon, reference_amino_acid, mutant_amino_acid, consequence: String
    let cds_bases, protein_residues, codon_position: Int
    let gc_percent: Double
    var id: String { variant }

    static func name(_ aa: String) -> String { ["E": "Glutamate", "V": "Valine", "G": "Glycine"][aa] ?? aa }
}
struct GeneStudy: Decodable {
    struct Change: Decodable { let variant: String; let mass_delta_da, charge_delta_pH7: Double }
    let variants: [Change]
}
struct Gene {
    let variants: [Variant], study: GeneStudy
    init?(_ results: Data?, _ study: Data?) {
        guard let results, let study, let v = try? JSONDecoder().decode([Variant].self, from: results), !v.isEmpty,
              let s = try? JSONDecoder().decode(GeneStudy.self, from: study) else { return nil }
        variants = v; self.study = s
    }
    static func read(_ name: String) -> Data? { Bundle.main.url(forResource: name, withExtension: "json").flatMap { try? Data(contentsOf: $0) } }
    static let bundled = Gene(read("results"), read("study"))
}

struct LabDetail: View {
    let lab: Lab
    var gene: Gene? = Gene.bundled
    var body: some View {
        DetailFrame {
            VStack(alignment: .leading, spacing: 8) {
                Text(lab.note).font(.system(size: pt(13))).foregroundStyle(Theme.sub)
                Text(lab.title).font(.system(size: pt(26), weight: .bold)).tracking(-0.4).fixedSize(horizontal: false, vertical: true).accessibilityAddTraits(.isHeader)
            }
            switch lab {
            case .collatz: CollatzLab()
            case .goldbach: GoldbachLab()
            case .sat: SatLab()
            case .gene: if let gene { GeneLab(gene: gene) } else { Prose("The gene data didn\u{2019}t load.") }
            }
        }
    }
}

struct Prose: View {
    let s: String, quiet: Bool
    init(_ s: String, quiet: Bool = false) { self.s = s; self.quiet = quiet }
    var body: some View {
        Text(s).font(.system(size: quiet ? 14 : 16)).lineSpacing(quiet ? 4 : 6).foregroundStyle(quiet ? Theme.sub : Theme.text)
            .fixedSize(horizontal: false, vertical: true).textSelection(.enabled)
    }
}

/// Big figures with a small label under each.
struct Figures: View {
    let items: [(String, String)]
    var body: some View {
        HStack(alignment: .top, spacing: 24) {
            ForEach(items, id: \.1) { v, label in
                VStack(alignment: .leading, spacing: 2) {
                    Text(v).font(.system(size: pt(22), weight: .bold).monospacedDigit()).lineLimit(1).minimumScaleFactor(0.5)
                    Text(label).font(.system(size: pt(12))).foregroundStyle(Theme.sub)
                }
                .accessibilityElement(children: .combine)
            }
        }
    }
}

/// Buttons in a row, one of them on.
struct Choices: View {
    let names: [String], on: Int?
    let pick: (Int) -> Void
    var body: some View {
        HStack(spacing: 8) {
            ForEach(names.indices, id: \.self) { i in
                Button { pick(i) } label: {
                    Text(names[i]).font(.system(size: pt(13), weight: .medium).monospacedDigit()).foregroundStyle(i == on ? Color.white : Theme.link).lineLimit(1)
                        .padding(.horizontal, 12).frame(minWidth: hit(0), minHeight: hit(32)).background(i == on ? Theme.accent : Theme.raised, in: Capsule()).contentShape(Capsule())
                }
                .buttonStyle(.plain).accessibilityAddTraits(i == on ? .isSelected : [])
            }
        }
    }
}

struct NumberField: View {
    let label: String
    @Binding var text: String
    var body: some View {
        HStack(spacing: 12) {
            Text(label).font(.system(size: pt(14))).foregroundStyle(Theme.sub)
            Group {
                if Scroll<EmptyView>.flat { Text(text).frame(maxWidth: .infinity, alignment: .leading) } else {
                    TextField(label, text: $text).textFieldStyle(.plain)
                        #if os(iOS)
                        .keyboardType(.numberPad)
                        #endif
                }
            }
            .font(.system(size: pt(16), weight: .semibold).monospacedDigit())
        }
        .padding(.horizontal, 16).frame(height: 40).background(Theme.surface, in: RoundedRectangle(cornerRadius: 8))
        .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(Theme.line))
    }
}

struct CollatzLab: View {
    @State private var text = "27"
    static let range = 1...1_000_000_000

    var body: some View {
        Prose("Pick a whole number. If it\u{2019}s even, halve it. If it\u{2019}s odd, triple it and add 1. Repeat. Will you always reach 1?")
        NumberField(label: "Start at", text: $text)
        Choices(names: ["7", "27", "6,171", "837,799"], on: nil) { text = ["7", "27", "6171", "837799"][$0] }
        if let n = Lab.number(text, in: Self.range) {
            let path = Lab.orbit(n), home = path.last == 1
            LogChart(values: path).frame(height: 220)
            Figures(items: [((path.count - 1).formatted(), home ? "steps to reach 1" : "steps before we stopped"), ((path.max() ?? n).formatted(), "highest value")])
            Text(path.prefix(12).map { $0.formatted() }.joined(separator: " \u{2192} ") + (path.count > 12 ? " \u{2192} \u{2026} \u{2192} \(path.last!.formatted())" : ""))
                .font(.system(size: pt(13), design: .monospaced)).lineSpacing(4).foregroundStyle(Theme.sub).fixedSize(horizontal: false, vertical: true).textSelection(.enabled)
            Prose(home ? "This number found its way home. Proving that every positive number does is the unsolved part." : "Not home yet when we stopped. That proves nothing either way.", quiet: true)
        } else { Prose("Type a whole number from 1 to 1,000,000,000.", quiet: true) }
    }
}

/// Values against steps on a log scale.
struct LogChart: View {
    let values: [Int]
    var body: some View {
        let top = max(1, log10(Double(values.max() ?? 1)))
        let ticks = stride(from: 0, through: Int(top), by: max(1, Int(top) / 4)).map { $0 }
        GeometryReader { g in
            let w = g.size.width - 68, h = g.size.height - 8
            let at = { (i: Int) in CGPoint(x: 64 + w * CGFloat(i) / CGFloat(max(1, values.count - 1)), y: 4 + h * (1 - CGFloat(log10(Double(values[i])) / top))) }
            ForEach(ticks, id: \.self) { t in
                let y = 4 + h * (1 - CGFloat(Double(t) / top))
                Path { $0.move(to: CGPoint(x: 64, y: y)); $0.addLine(to: CGPoint(x: 64 + w, y: y)) }.stroke(Theme.line, lineWidth: 1)
                Text(Double(pow(10, Double(t))).formatted(.number.notation(.compactName))).font(.system(size: pt(11)).monospacedDigit()).foregroundStyle(Theme.sub).frame(width: 52, alignment: .trailing).position(x: 28, y: y)
            }
            Path { p in for i in values.indices { i == 0 ? p.move(to: at(i)) : p.addLine(to: at(i)) } }.stroke(Theme.accent, style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
            if !values.isEmpty { Circle().fill(Theme.accent).frame(width: 8, height: 8).position(at(values.count - 1)) }
        }
        .accessibilityElement().accessibilityLabel("Path from \(values.first ?? 0), \(values.count - 1) steps, highest \(values.max() ?? 0), on a log scale")
    }
}

struct GoldbachLab: View {
    @State private var text = "42"
    @State private var found = Lab.pairs(42)
    static let range = 4...1_000_000
    var even: Int? { Lab.number(text, in: Self.range).flatMap { $0 % 2 == 0 ? $0 : nil } }

    var body: some View {
        Prose("A prime can only be divided by itself and 1. Can every even number above 2 be made by adding two primes?")
        NumberField(label: "Even number", text: $text).onChange(of: text) { _ in found = even.map(Lab.pairs) ?? [] }
        Choices(names: ["28", "100", "10,000"], on: nil) { text = ["28", "100", "10000"][$0] }
        if let n = even, let p = found.first, p.0 + p.1 == n {
            Text("\(n.formatted()) = \(p.0.formatted()) + \(p.1.formatted())").font(.system(size: pt(28), weight: .bold).monospacedDigit()).lineLimit(1).minimumScaleFactor(0.5).textSelection(.enabled)
            Text("\(found.count.formatted()) prime \(found.count == 1 ? "pair" : "pairs")").font(.system(size: pt(14), weight: .semibold)).foregroundStyle(Theme.link)
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 130), alignment: .leading)], alignment: .leading, spacing: 8) {
                ForEach(found.prefix(60), id: \.0) { a, b in Text("\(a.formatted()) + \(b.formatted())").font(.system(size: pt(13)).monospacedDigit()).foregroundStyle(Theme.sub) }
            }
            if found.count > 60 { Prose("The first 60 are shown.", quiet: true) }
            Prose("Finding a pair settles this number. It doesn\u{2019}t settle the infinitely many still ahead.", quiet: true)
        } else { Prose("Type an even number from 4 to 1,000,000.", quiet: true) }
    }
}

struct SatLab: View {
    @State private var x = false
    @State private var y = false
    var body: some View {
        Prose("Set x and y to true or false. Can you make all four rules true at once?")
        ForEach([("x", $x), ("y", $y)], id: \.0) { name, v in
            HStack(spacing: 16) {
                Text(name).font(.system(size: pt(16), weight: .semibold, design: .monospaced)).frame(width: 16)
                Choices(names: ["True", "False"], on: v.wrappedValue ? 0 : 1) { v.wrappedValue = $0 == 0 }
            }
        }
        let rules = Lab.rules(x, y)
        Card(title: "\(rules.filter(\.1).count) of 4 rules hold") {
            ForEach(rules.indices, id: \.self) { i in
                if i > 0 { Hairline() }
                HStack {
                    Text(rules[i].0).font(.system(size: pt(14), design: .monospaced))
                    Spacer()
                    Text(rules[i].1 ? "True" : "False").font(.system(size: pt(14), weight: .semibold)).foregroundStyle(rules[i].1 ? Theme.green : Theme.orange)
                }
                .padding(.horizontal, 16).frame(height: 44)
            }
        }
        Prose("Every choice breaks exactly one rule. There are only four choices, so trying them all proves it can\u{2019}t be done.", quiet: true)
    }
}

struct GeneLab: View {
    let gene: Gene
    @State private var pick = 0
    var body: some View {
        let v = gene.variants[min(pick, gene.variants.count - 1)], same = v.reference_amino_acid == v.mutant_amino_acid
        Prose("HBB holds the recipe for beta-globin, part of the protein that carries oxygen in blood. Change one letter of its DNA and see what the cell would read.")
        Choices(names: gene.variants.map(\.variant), on: pick) { pick = $0 }
        HStack(spacing: 16) {
            codon("Reference", v.reference_codon, v.reference_amino_acid)
            Image(systemName: "arrow.right").foregroundStyle(Theme.sub).accessibilityHidden(true)
            codon("Changed", v.mutant_codon, v.mutant_amino_acid)
        }
        Prose(same ? "Different letters, same amino acid. That doesn\u{2019}t prove the change has no effect at all."
                   : "The amino acid changes from \(Variant.name(v.reference_amino_acid).lowercased()) to \(Variant.name(v.mutant_amino_acid).lowercased()). On its own, this doesn\u{2019}t measure what the protein does.")
        if let c = gene.study.variants.first(where: { $0.variant == v.variant }) {
            Figures(items: [(signed(c.mass_delta_da) + " Da", "change in mass"), (signed(c.charge_delta_pH7), "change in charge, pH 7")])
        }
        Figures(items: [(v.cds_bases.formatted(), "DNA letters"), (v.protein_residues.formatted(), "amino acids"), (v.gc_percent.formatted() + "%", "G and C")])
        Prose("Codon \(v.codon_position), counting the first methionine. Worked out with Biopython from NCBI record \(v.accession). Estimates, not lab measurements.", quiet: true)
    }

    func signed(_ d: Double) -> String { d.formatted(.number.precision(.fractionLength(d == 0 ? 0 : 3)).sign(strategy: .always(includingZero: false))) }

    func codon(_ label: String, _ letters: String, _ aa: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label).font(.system(size: pt(12))).foregroundStyle(Theme.sub)
            Text(letters).font(.system(size: pt(28), weight: .bold, design: .monospaced))
            Text(Variant.name(aa)).font(.system(size: pt(14))).foregroundStyle(Theme.link)
        }
        .padding(16).frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 12)).overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(Theme.line))
        .accessibilityElement(children: .combine)
    }
}

/// One of the site's plain-language proofs, read out of landing/proofs/index.html by scripts/ledger-json.py.
struct Proof: Decodable, Hashable, Identifiable {
    struct Source: Decodable, Hashable { let name, url: String }
    let group, level, title, text: String
    let links: [Source]
    var id: String { "proof/" + title }
    var color: Color { level.contains("roof") ? Theme.green : Theme.sky }
}

struct ProofDetail: View {
    @Environment(\.openURL) private var open
    let p: Proof
    var body: some View {
        DetailFrame {
            VStack(alignment: .leading, spacing: 8) {
                Text(p.group).font(.system(size: pt(13))).foregroundStyle(Theme.sub)
                Text(p.title).font(.system(size: pt(26), weight: .bold)).tracking(-0.4).fixedSize(horizontal: false, vertical: true).textSelection(.enabled).accessibilityAddTraits(.isHeader)
                HStack(spacing: 8) {
                    Circle().fill(p.color).frame(width: 8, height: 8)
                    Text(p.level).font(.system(size: pt(13), weight: .semibold)).foregroundStyle(p.color)
                }
            }
            Prose(p.text)
            HStack(spacing: 12) { ForEach(p.links, id: \.url) { l in if let u = Link.safe(l.url) { SoftButton(title: l.name, icon: "arrow.up.right") { open(u) } } } }
            Prose("A proof covers every case. A check only covers the cases we ran.", quiet: true)
        }
    }
}
