import SwiftUI

/// The rye field behind the splash and the welcome, the same art as the site's hero (scripts/rye-art.py).
struct RyeField: View {
    var sway: Double = 0
    var body: some View {
        GeometryReader { g in
            let h = min(g.size.height * 0.96, g.size.width * 0.9)
            ZStack(alignment: .bottom) {
                LinearGradient(colors: [Color(hex: 0x9FDCF7), Color(hex: 0xFFF3C4)], startPoint: .top, endPoint: .init(x: 0.5, y: 0.82))
                HStack(alignment: .bottom) {
                    ear("RyeLeft", h, sway).offset(x: -h * 0.12)
                    Spacer(minLength: 0)
                    ear("RyeRight", h, -sway).offset(x: h * 0.1)
                }
                .frame(width: g.size.width)
                .opacity(g.size.width < 720 ? 0.25 : 1)  // the text covers the ears in a small window
            }
            .frame(width: g.size.width, height: g.size.height, alignment: .bottom)
            .clipped()
        }
        .accessibilityHidden(true)
    }

    func ear(_ name: String, _ h: CGFloat, _ turn: Double) -> some View {
        Image(name, bundle: Bundle(for: Store.self)).resizable().scaledToFit().frame(height: h).rotationEffect(.degrees(turn), anchor: .bottom)
    }
}

struct MarkView: View {
    var size: CGFloat, name = "MarkDark"
    var body: some View {
        Image(name, bundle: Bundle(for: Store.self)).resizable().scaledToFit().frame(width: size, height: size).accessibilityHidden(true)
    }
}

/// Splash on every launch, then the welcome on the first one, then the ledger.
@MainActor
struct Entrance<Content: View>: View {
    @AppStorage("welcomed") private var welcomed = false
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var splash = true
    @ViewBuilder let content: Content

    var body: some View {
        ZStack {
            // Not there at all until the welcome is done: on iOS a split view stays readable to VoiceOver even when hidden.
            if welcomed { content.accessibilityHidden(splash).transition(.identity) }
            if !welcomed { Welcome { withAnimation(.easeInOut(duration: still ? 0 : 0.5)) { welcomed = true } }.transition(.opacity).accessibilityHidden(splash) }
            if splash { Splash().transition(.opacity).onTapGesture { splash = false } }
        }
        .task {
            try? await Task.sleep(nanoseconds: still ? 600_000_000 : UInt64((Double(Splash.flashes.count) * Splash.beat + 0.9) * 1e9))
            withAnimation(.easeOut(duration: still ? 0 : 0.4)) { splash = false }
        }
    }
}

/// Hard cuts between dithered objects from the lab's fields (scripts/splash-art.py), then the mark.
struct Splash: View {
    static let flashes = ["FlashPlanet", "FlashHelix", "FlashKnot", "FlashMolecule", "FlashRye"]
    static let beat = 0.45
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var step: Int

    init(step: Int = 0) { _step = State(initialValue: step) }

    var body: some View {
        ZStack {
            Theme.accent
            if step < Self.flashes.count && !still {
                Image(Self.flashes[step], bundle: Bundle(for: Store.self)).renderingMode(.template).interpolation(.none).resizable()
                    .frame(width: 288, height: 288).foregroundStyle(step % 2 == 0 ? Color.white : Color(hex: 0xFFD75E))
            } else {
                VStack(spacing: 16) {
                    MarkView(size: 96)
                    Text("Ergot").font(.system(size: pt(44), weight: .bold)).tracking(-1.4).foregroundStyle(.white)
                }
            }
        }
        .ignoresSafeArea()
        .task {
            while step < Self.flashes.count {
                try? await Task.sleep(nanoseconds: UInt64(Self.beat * 1e9))
                if Task.isCancelled { return }
                step += 1
            }
        }
        .accessibilityElement(children: .ignore).accessibilityLabel("Ergot")
    }
}

@MainActor
struct Welcome: View {
    @State var page = 0
    let done: () -> Void
    @Environment(\.accessibilityReduceMotion) private var still
    private let last = 2
    private let ink = Color(hex: 0x1D1D1F), soft = Color(hex: 0x3A3A3C)  // the field is daylight in both schemes

    init(page: Int = 0, done: @escaping () -> Void) {
        _page = State(initialValue: page)
        self.done = done
    }

    var body: some View {
        ZStack {
            RyeField(sway: Double(page) * 1.4)
            RadialGradient(colors: [Color(hex: 0xFFFCEE).opacity(0.92), .clear], center: .center, startRadius: 160, endRadius: 560)
            VStack(spacing: 0) {
                Spacer(minLength: 24)
                Group {
                    switch page {
                    case 0: intro
                    case 1: evidence
                    default: reports
                    }
                }
                .id(page).transition(.opacity)
                Spacer(minLength: 24)
                HStack(spacing: 8) {
                    ForEach(0...last, id: \.self) { i in Capsule().fill(i == page ? Theme.accent : ink.opacity(0.25)).frame(width: i == page ? 20 : 8, height: 8) }
                }
                .accessibilityElement(children: .ignore).accessibilityLabel("Page \(page + 1) of \(last + 1)")
                .padding(.bottom, 24)
                Button { if page == last { done() } else { withAnimation(.easeInOut(duration: still ? 0 : 0.35)) { page += 1 } } } label: {
                    Text(page == last ? "Open the ledger" : "Continue").font(.system(size: pt(17), weight: .semibold)).foregroundStyle(.white)
                        .frame(width: 280).frame(minHeight: 48).background(Capsule().fill(Theme.accent)).contentShape(Capsule())
                }
                .buttonStyle(.plain).keyboardShortcut(.defaultAction)
                Button(action: done) { Text("Skip").font(.system(size: pt(15))).foregroundStyle(soft).frame(minWidth: 88, minHeight: 44).contentShape(Rectangle()) }.buttonStyle(.plain)
                    .opacity(page == last ? 0 : 1).disabled(page == last).keyboardShortcut(.cancelAction)
            }
            .padding(.horizontal, 24).padding(.bottom, 24)
        }
        .ignoresSafeArea()
    }

    var intro: some View {
        VStack(spacing: 24) {
            MarkView(size: 80, name: "MarkLight")
            (Text("Every claim, ").foregroundColor(ink) + Text("checked.").foregroundColor(Theme.accent)).font(.system(size: pt(44), weight: .bold)).tracking(-1.2)
            copy("Ergot is a lab that asks exact questions in twelve fields. This app is its ledger: every result, and how it was checked.")
        }
        .multilineTextAlignment(.center)
    }

    var evidence: some View {
        VStack(spacing: 24) {
            heading("See how sure we are")
            VStack(alignment: .leading, spacing: 16) {
                kind("Proved", Color(hex: 0x177A2A), "It covers every case. A computer checked it, or it is written out in full.")
                kind("May be new", Color(hex: 0xAD4E00), "We found no match in print. Nobody outside the lab has confirmed it yet.")
                kind("Matches known work", Color(hex: 0x8E0AA1), "Someone published it first, and we got the same answer.")
                kind("Seen in our checks", Color(hex: 0x0B6E99), "It held in the cases we ran, and only those.")
            }
            .frame(maxWidth: 440)
        }
    }

    var reports: some View {
        VStack(spacing: 24) {
            Image(systemName: "checkmark.seal").font(.system(size: pt(56), weight: .light)).foregroundStyle(Theme.accent).accessibilityHidden(true)
            heading("Follow what we report")
            copy("When we find an error in a public record, we report it. The app checks whether it has been fixed each time you open it.")
            copy("It only reads public pages. You need no account to read any of it.")
        }
        .multilineTextAlignment(.center)
    }

    func heading(_ s: String) -> some View { Text(s).font(.system(size: pt(36), weight: .bold)).tracking(-1).foregroundStyle(ink).multilineTextAlignment(.center) }
    func copy(_ s: String) -> some View { Text(s).font(.system(size: pt(17))).lineSpacing(4).foregroundStyle(soft).frame(maxWidth: 440).fixedSize(horizontal: false, vertical: true) }
    func kind(_ name: String, _ c: Color, _ s: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Circle().fill(c).frame(width: 10, height: 10)
            VStack(alignment: .leading, spacing: 2) {
                Text(name).font(.system(size: pt(17), weight: .semibold)).foregroundStyle(ink)
                Text(s).font(.system(size: pt(15))).foregroundStyle(soft).fixedSize(horizontal: false, vertical: true)
            }
        }
        .accessibilityElement(children: .combine)
    }
}
