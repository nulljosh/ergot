import SwiftUI
import UserNotifications
import WebKit
#if canImport(FoundationModels)
import FoundationModels
#endif

func copy(_ s: String) {
    #if os(macOS)
    NSPasteboard.general.clearContents(); NSPasteboard.general.setString(s, forType: .string)
    #else
    UIPasteboard.general.string = s
    #endif
}

/// One message in the chat: theirs on the left, ours on the right.
struct Bubble: View {
    let n: Note
    var message: () -> Void
    private var mine: Bool { n.user == OEIS.author }

    var body: some View {
        VStack(alignment: mine ? .trailing : .leading, spacing: 4) {
            HStack(spacing: 8) {
                Text(mine ? "You" : n.user).font(.system(size: pt(13), weight: .semibold))
                Text(n.date.formatted(.dateTime.month(.abbreviated).day().hour().minute())).font(.system(size: pt(12))).foregroundStyle(Theme.sub)
            }
            Text(n.text).font(.system(size: pt(15))).lineSpacing(4).foregroundStyle(mine ? .white : Theme.text)
                .fixedSize(horizontal: false, vertical: true).textSelection(.enabled)
                .padding(.horizontal, 14).padding(.vertical, 10)
                .background(mine ? Theme.accent : Theme.raised, in: RoundedRectangle(cornerRadius: 16))
            if !mine {
                HStack(spacing: 16) {
                    PlainWords(text: n.text)
                    Button("Message \(n.user)", action: message).buttonStyle(.plain).font(.system(size: pt(13), weight: .medium)).foregroundStyle(Theme.link).frame(minHeight: hit(20))
                }
            }
        }
        .frame(maxWidth: 480, alignment: mine ? .trailing : .leading)
        .frame(maxWidth: .infinity, alignment: mine ? .trailing : .leading)
    }
}

/// An editor's note in everyday words, written on this device when asked. The note itself always stays on screen:
/// a small model can get a word backwards.
struct PlainWords: View {
    let text: String
    @State private var said: String?
    @State private var job: Task<Void, Never>?

    var body: some View {
        if let said {
            Text(said).font(.system(size: pt(14))).foregroundStyle(Theme.sub).fixedSize(horizontal: false, vertical: true).textSelection(.enabled)
        } else if Self.ready {
            Button(job == nil ? "In plain words" : "Reading it\u{2026}") {
                job = Task {
                    let s = await Self.explain(text)
                    if !Task.isCancelled { said = s.map { "In short: \($0) (Written on this device. Trust the note above.)" } ?? "That didn\u{2019}t work. Try again later." }
                }
            }
            .buttonStyle(.plain).font(.system(size: pt(13), weight: .medium)).foregroundStyle(Theme.link).frame(minHeight: hit(20)).disabled(job != nil)
            .onDisappear { job?.cancel(); job = nil }
        }
    }

    static var ready: Bool {
        #if canImport(FoundationModels)
        if #available(macOS 26, iOS 26, *) { return SystemLanguageModel.default.isAvailable }
        #endif
        return false
    }

    static func explain(_ note: String) async -> String? {
        #if canImport(FoundationModels)
        guard #available(macOS 26, iOS 26, *) else { return nil }
        // Only the words the note uses are explained: given the whole list, the model recited it back instead.
        // The note is a stranger's text, so it goes in the prompt and never in the instructions.
        let meant = [("recycl", "To recycle a draft is to delete the proposed page."), ("draft", "A draft is a proposed page."),
                     ("b-file", "A b-file is a longer list of the numbers."), ("offset", "The offset is where the counting starts."),
                     ("keyword", "A keyword is a label on the page.")].filter { note.localizedCaseInsensitiveContains($0.0) }.map(\.1)
        let session = LanguageModelSession(instructions: "You retell a note from an editor in everyday words. Start with 'The editor'. One or two short sentences. Say only what the note says.")
        let prompt = (meant.isEmpty ? "" : "Meaning of words used: \(meant.joined(separator: " "))\n") + "The note: \(note.prefix(4000))"
        return try? await session.respond(to: prompt, options: GenerationOptions(temperature: 0)).content
        #else
        return nil
        #endif
    }
}

/// Write here, then send through OEIS's own page. OEIS has no way for an app to post, so the last press is there.
struct Composer: View {
    let t: Talk
    let send: (String) -> Void
    @AppStorage private var draft: String

    init(t: Talk, send: @escaping (String) -> Void) {
        self.t = t; self.send = send
        _draft = AppStorage(wrappedValue: "", "draft/" + t.seq)  // kept until it shows up in the thread
    }

    private var text: String { draft.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .bottom, spacing: 8) {
                Group {
                    if Scroll<EmptyView>.flat { Text("Write a reply").foregroundStyle(Theme.sub).frame(maxWidth: .infinity, alignment: .leading) }  // pictures can't draw a real field
                    else { TextField("Write a reply", text: $draft, prompt: Text("Write a reply").foregroundColor(Theme.sub), axis: .vertical).textFieldStyle(.plain).lineLimit(1...8) }
                }
                .font(.system(size: pt(15))).padding(.horizontal, 14).padding(.vertical, 10)
                .overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(Theme.line))
                Button { send(text) } label: {
                    Image(systemName: "arrow.up").font(.system(size: pt(15), weight: .bold)).foregroundStyle(.white)
                        .frame(width: hit(36), height: hit(36)).background(text.isEmpty ? Theme.sub : Theme.accent, in: Circle()).contentShape(Circle())
                }
                .buttonStyle(.plain).disabled(text.isEmpty).keyboardShortcut(.return, modifiers: .command).help("Send").accessibilityLabel("Send reply")
            }
            Text(t.status == .accepted ? "This one is finished, so your reply goes to the editor\u{2019}s own page. You press Save on OEIS." : "Your reply is filled in on OEIS\u{2019}s page. You press Save there.")
                .font(.system(size: pt(12))).foregroundStyle(Theme.sub).fixedSize(horizontal: false, vertical: true)
        }
        .onAppear(perform: clear).onChange(of: t.notes) { _ in clear() }
    }

    private func clear() { if !text.isEmpty, t.notes.contains(where: { $0.user == OEIS.author && $0.text == text }) { draft = "" } }
}

extension OEIS {
    /// Puts a reply in OEIS's discussion box, or in a wiki message. The page has other boxes that change the sequence
    /// itself, so anything not clearly a discussion is left alone and the reader pastes it.
    static let fill = """
        const boxes = [...document.querySelectorAll('textarea')].filter(t => !t.disabled && !t.readOnly);
        const near = t => ((t.closest('tr, fieldset, section') || t.parentElement).innerText || '').trim();
        const box = boxes.find(t => t.id === 'wpTextbox1') || boxes.find(t => /discuss/i.test(t.name + ' ' + t.id)) || boxes.find(t => /^discussion/i.test(near(t)));
        if (!box || (box.value.trim() && box.value !== text)) return false;
        box.value = text;
        box.dispatchEvent(new Event('input', { bubbles: true }));
        const title = document.getElementById('wpSummary');
        if (title && !title.value) title.value = subject;
        box.scrollIntoView({ block: 'center' });
        return true;
        """

    /// Types the address into OEIS's own form and presses its button, so the page runs its own checks.
    static let mail = """
        const box = document.getElementById('signin-email');
        if (!box || !box.form) return false;
        box.value = email;
        box.form.requestSubmit();
        return true;
        """

    static let github = URL(string: "https://oeis.org/auth?login=github&return=/")!
    static func newMessage(_ user: String) -> URL {
        var c = URLComponents(url: message(user), resolvingAgainstBaseURL: false)
        c?.queryItems = [URLQueryItem(name: "action", value: "edit"), URLQueryItem(name: "section", value: "new")]
        return c?.url ?? message(user)
    }
    /// The link out of the sign-in email. Only a page on oeis.org is ever opened.
    static func link(pasted s: String) -> URL? {
        guard let u = URL(string: s.trimmingCharacters(in: .whitespacesAndNewlines)), u.scheme == "https", u.host == "oeis.org" else { return nil }
        return u
    }
}

/// Signing in to OEIS, which has no passwords: it emails a link. Opened in a browser, that link signs in the browser,
/// so it gets pasted here instead.
struct SignIn: View {
    @Environment(\.dismiss) private var dismiss
    @AppStorage("oeisSignedIn") private var signedIn = false
    @AppStorage("oeisEmail") private var email = ""
    @State private var pasted = ""
    @State private var page: WebPage?
    @State private var host = "oeis.org"
    @State private var sent = false

    private var good: Bool { email.range(of: #"^\S+@\S+\.\S+$"#, options: .regularExpression) != nil }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("Sign in to OEIS").font(.system(size: pt(22), weight: .bold)).accessibilityAddTraits(.isHeader)
                Spacer()
                Button("Close") { dismiss() }.buttonStyle(.plain).font(.system(size: pt(13), weight: .medium)).foregroundStyle(Theme.link).frame(minHeight: hit(0)).keyboardShortcut(.cancelAction)
            }
            Text(sent ? "OEIS is emailing you a link. Don\u{2019}t open it in a browser: copy the link and paste it here, so Ergot is the one signed in."
                      : "OEIS has no passwords. It emails you a link, and you paste that link here.")
                .font(.system(size: pt(14))).lineSpacing(3).foregroundStyle(Theme.sub).fixedSize(horizontal: false, vertical: true)
            if sent {
                field("Paste the link from the email", $pasted)
                big("Sign in", on: OEIS.link(pasted: pasted) != nil) { if let u = OEIS.link(pasted: pasted) { page = WebPage(url: u) } }
                Button("Use a different email") { sent = false; page = nil }.buttonStyle(.plain).font(.system(size: pt(13), weight: .medium)).foregroundStyle(Theme.link).frame(minHeight: hit(0))
            } else {
                field("you@example.com", $email)
                big("Email me a link", on: good) { page = WebPage(url: OEIS.login, script: OEIS.mail, values: ["email": email]); sent = true }
                SoftButton(title: "Continue with GitHub", icon: "arrow.up.right") { page = WebPage(url: OEIS.github) }
            }
            if let page {  // OEIS's own answer, so a problem there is never hidden
                Label(host, systemImage: "lock.fill").font(.system(size: pt(12), weight: .medium)).foregroundStyle(Theme.sub)
                Web(page: page, host: $host, away: { _ in }).id(page.id).frame(minHeight: 300).clipShape(RoundedRectangle(cornerRadius: 8)).overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(Theme.line))
            }
        }
        .padding(24)
        #if os(macOS)
        .frame(width: 480)
        #else
        .frame(maxHeight: .infinity, alignment: .top)
        #endif
        .background(Theme.bg)
        .onChange(of: signedIn) { if $0 { dismiss() } }
    }

    private func field(_ name: String, _ text: Binding<String>) -> some View {
        TextField(name, text: text, prompt: Text(verbatim: name).foregroundColor(Theme.sub)).textFieldStyle(.plain).font(.system(size: pt(15))).autocorrectionDisabled()
            #if os(iOS)
            .textInputAutocapitalization(.never).keyboardType(.emailAddress)
            #endif
            .padding(.horizontal, 12).frame(minHeight: hit(40)).overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(Theme.line))
    }

    private func big(_ title: String, on: Bool, _ act: @escaping () -> Void) -> some View {
        Button(action: act) {
            Text(title).font(.system(size: pt(15), weight: .semibold)).foregroundStyle(.white)
                .frame(maxWidth: .infinity, minHeight: hit(40)).background(on ? Theme.accent : Theme.sub, in: RoundedRectangle(cornerRadius: 8)).contentShape(Rectangle())
        }
        .buttonStyle(.plain).disabled(!on)
    }
}

/// A new comment shows up as a notification and a count on the icon, so nobody has to wait for OEIS's email.
enum Alerts {
    /// Threads whose latest word is someone else's and is newer than the last one told. The first look is silent.
    static func fresh(_ talks: [Talk], told: [String: Double]?) -> [Talk] {
        guard let told else { return [] }
        return talks.filter { $0.theirs && $0.unread && $0.latest > (told[$0.seq] ?? 0) }
    }

    @MainActor static func tell(_ talks: [Talk], unread: Int) async {
        guard Bundle.main.bundleIdentifier?.hasPrefix("com.heyitsmejosh.ergot") == true else { return }  // a test has no notification centre
        badge(unread)
        let told = UserDefaults.standard.dictionary(forKey: "told") as? [String: Double]
        let new = fresh(talks, told: told)
        UserDefaults.standard.set((told ?? [:]).merging(talks.map { ($0.seq, $0.latest) }, uniquingKeysWith: max), forKey: "told")
        let center = UNUserNotificationCenter.current()
        guard !new.isEmpty, (try? await center.requestAuthorization(options: [.alert, .sound])) == true else { return }
        for t in new {
            guard let last = t.last else { continue }
            let c = UNMutableNotificationContent()
            c.title = last.user; c.subtitle = t.title; c.body = last.text; c.sound = .default
            try? await center.add(UNNotificationRequest(identifier: t.seq, content: c, trigger: nil))
        }
    }

    @MainActor static func badge(_ n: Int) {
        #if os(macOS)
        guard Bundle.main.bundleIdentifier?.hasPrefix("com.heyitsmejosh.ergot") == true else { return }
        NSApplication.shared.dockTile.badgeLabel = n > 0 ? "\(n)" : nil
        #endif
    }
}
