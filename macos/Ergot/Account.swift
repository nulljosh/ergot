import Security
import SwiftUI

/// The shared jaybulb account (api.jaybulb.com), by email and password. Signing in is optional: it only carries which
/// messages you have read to your other devices, kept under one key of the account's own profile.
@MainActor
final class Account: ObservableObject {
    struct User: Codable {
        let email: String?
        var user_metadata: Meta?
    }
    struct Meta: Codable { var ergot_marks: [String: Double]? }
    struct Session: Codable { var access_token, refresh_token: String; var user: User }
    struct Problem: LocalizedError { let status: Int; let errorDescription: String? }
    private struct Empty: Decodable { init(from _: Decoder) {} }

    nonisolated static let page = "https://ergot.jaybulb.com/account/"

    @Published private(set) var email: String?
    @Published private(set) var busy = false
    @Published var message: String?
    @Published private(set) var failed = false   // `message` is a problem, not news

    private let api: URL
    private let vault: Vault
    private var session: Session? {
        didSet {
            email = session?.user.email
            vault.write(session.flatMap { try? JSONEncoder().encode($0) })
        }
    }
    private var renewing: Task<Session, Error>?

    init(api: URL = URL(string: "https://api.jaybulb.com")!, vault: Vault = Vault()) {
        self.api = api
        self.vault = vault
        session = vault.read().flatMap { try? JSONDecoder().decode(Session.self, from: $0) }
        email = session?.user.email
    }

    var signedIn: Bool { session != nil }

    /// What is wrong with the form, or nil when it can be sent.
    nonisolated static func fault(email: String, password: String, new: Bool) -> String? {
        if email.range(of: #"^[^@\s]+@[^@\s]+\.[^@\s]+$"#, options: .regularExpression) == nil { return "Enter your email address." }
        if password.isEmpty { return "Enter your password." }
        if new, password.count < 8 { return "Use at least 8 characters for the password." }
        return nil
    }

    /// The server's short errors as something a person can act on.
    nonisolated static func say(_ status: Int, _ error: String?) -> String {
        switch error ?? "" {
        case "Invalid login credentials": return "That email and password don\u{2019}t match."
        case "Email not confirmed": return "Open the link we emailed you first, then sign in."
        case "slow down": return "Too many tries. Wait a minute, then try again."
        case "valid email required": return "Enter your email address."
        default: return status == 429 ? "Too many tries. Wait a minute, then try again." : "That didn\u{2019}t work. Try again in a minute."
        }
    }

    func signIn(_ email: String, _ password: String) async {
        await run {
            self.session = try await self.call("POST", "/auth/token?grant_type=password", ["email": email, "password": password], signed: false) as Session
            return nil
        }
    }

    func signUp(_ email: String, _ password: String) async {
        await run {
            let _: Empty = try await self.call("POST", "/auth/signup", ["email": email, "password": password, "redirect_to": Self.page + "?confirmed=1"], signed: false)
            return "Check your email and open the link. Then sign in here."
        }
    }

    func forgot(_ email: String) async {
        await run {
            let _: Empty = try await self.call("POST", "/auth/recover", ["email": email, "redirect_to": Self.page], signed: false)
            return "If that email has an account, a link to set a new password is on its way."
        }
    }

    func signOut() async {
        await run {
            let _: Empty? = try? await self.call("POST", "/auth/logout", [String: String](), signed: true)  // offline still signs out here
            self.session = nil
            return nil
        }
    }

    func deleteAccount() async {
        await run {
            let _: Empty = try await self.call("DELETE", "/auth/user", nil as [String: String]?, signed: true)
            self.session = nil
            return "Your account is deleted."
        }
    }

    /// The read marks saved with the account; nil when it holds none yet.
    func marks() async throws -> [String: Double]? {
        (try await call("GET", "/auth/user", nil as [String: String]?, signed: true) as User).user_metadata?.ergot_marks
    }
    func save(marks: [String: Double]) async throws {
        let _: User = try await call("PUT", "/auth/user", ["data": Meta(ergot_marks: marks)], signed: true)
    }

    private func run(_ work: @escaping () async throws -> String?) async {
        guard !busy else { return }
        busy = true; message = nil; failed = false
        defer { busy = false }
        do { message = try await work() } catch {
            failed = true
            message = (error as? Problem)?.errorDescription ?? "Can\u{2019}t reach the account service. Check your connection."
        }
    }

    private func call<B: Encodable, R: Decodable>(_ method: String, _ path: String, _ body: B?, signed: Bool, again: Bool = true) async throws -> R {
        var req = URLRequest(url: URL(string: path, relativeTo: api)!)
        req.httpMethod = method
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        let used = session?.access_token
        if signed, let used { req.setValue("Bearer " + used, forHTTPHeaderField: "Authorization") }
        if let body { req.httpBody = try JSONEncoder().encode(body) }
        let (data, response) = try await Store.session.data(for: req)
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        if status == 401, signed, again, session != nil {
            if session?.access_token == used { try await renew() }  // someone else may have renewed it while this was out
            return try await call(method, path, body, signed: true, again: false)
        }
        guard (200..<300).contains(status) else {
            throw Problem(status: status, errorDescription: Self.say(status, (try? JSONDecoder().decode([String: String].self, from: data))?["error"]))
        }
        return try JSONDecoder().decode(R.self, from: data.isEmpty ? Data("{}".utf8) : data)
    }

    /// Access tokens last an hour. A refresh token works once, so every caller waits on the same renewal.
    private func renew() async throws {
        if renewing == nil {
            let old = session?.refresh_token ?? ""
            renewing = Task { try await self.call("POST", "/auth/token?grant_type=refresh_token", ["refresh_token": old], signed: false) }
        }
        let job = renewing!
        defer { renewing = nil }
        do {
            let new = try await job.value
            if session != nil { session = new }
        } catch {
            if (error as? Problem)?.status == 401 {
                session = nil
                throw Problem(status: 401, errorDescription: "You were signed out. Sign in again.")
            }
            throw error
        }
    }
}

/// One item in the Keychain. Tests hand in their own, so they never touch the reader's.
struct Vault {
    var read: () -> Data? = {
        var out: AnyObject?
        let ask = item.merging([kSecReturnData as String: true]) { $1 }
        return SecItemCopyMatching(ask as CFDictionary, &out) == errSecSuccess ? out as? Data : nil
    }
    var write: (Data?) -> Void = { data in
        SecItemDelete(item as CFDictionary)
        guard let data else { return }
        SecItemAdd(item.merging([kSecValueData as String: data, kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly]) { $1 } as CFDictionary, nil)
    }
    private static let item: [String: Any] = [kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: "com.heyitsmejosh.ergot", kSecAttrAccount as String: "session"]
}

struct AccountSheet: View {
    @EnvironmentObject var account: Account
    @Environment(\.dismiss) private var dismiss
    @State var new = false
    @State private var email = ""
    @State private var password = ""
    @State private var tried = false
    @State private var sure = false
    @FocusState private var focus: Box?
    private enum Box { case email, password }

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            HStack(alignment: .firstTextBaseline) {
                Text(account.signedIn ? "Your account" : new ? "Create an account" : "Sign in").font(.system(size: pt(22), weight: .bold)).accessibilityAddTraits(.isHeader)
                Spacer()
                quiet("Close") { dismiss() }.keyboardShortcut(.cancelAction)
            }
            if account.signedIn { signedIn } else { form }
        }
        .padding(24)
        .foregroundStyle(Theme.text)
        #if os(macOS)
        .frame(width: 400)
        #else
        .frame(maxWidth: 480, maxHeight: .infinity, alignment: .top)
        .presentationDetents([.medium, .large])
        #endif
        .background(Theme.bg)
        .onDisappear { account.message = nil }
    }

    @ViewBuilder private var form: some View {
        let fault = Account.fault(email: email, password: password, new: new)
        Text("You don\u{2019}t need an account to read. With one, the messages you have read stay read on your other devices.")
            .font(.system(size: pt(14))).lineSpacing(3).foregroundStyle(Theme.sub).fixedSize(horizontal: false, vertical: true)
        VStack(alignment: .leading, spacing: 12) {
            field("Email") {
                TextField("Email", text: $email, prompt: Text(verbatim: "name@example.com").foregroundColor(Theme.sub)).focused($focus, equals: .email)
                    .textContentType(.username).autocorrectionDisabled()
                    #if os(iOS)
                    .keyboardType(.emailAddress).textInputAutocapitalization(.never)
                    #endif
                    .submitLabel(.next).onSubmit { focus = .password }
            }
            field("Password") {
                SecureField("Password", text: $password, prompt: Text(new ? "At least 8 characters" : "").foregroundColor(Theme.sub)).focused($focus, equals: .password)
                    #if os(iOS)
                    .textContentType(new ? .newPassword : .password)
                    #else
                    .textContentType(.password)
                    #endif
                    .submitLabel(.go).onSubmit(send)
            }
        }
        note(tried ? fault : nil)
        Button(action: send) {
            ZStack {
                Text(new ? "Create account" : "Sign in").opacity(account.busy ? 0 : 1)
                if account.busy { ProgressView().controlSize(.small) }
            }
            .font(.system(size: pt(15), weight: .semibold)).foregroundStyle(.white)
            .frame(maxWidth: .infinity, minHeight: hit(40)).background(Theme.accent, in: RoundedRectangle(cornerRadius: 8)).contentShape(Rectangle())
        }
        .buttonStyle(.plain).disabled(account.busy).accessibilityLabel(new ? "Create account" : "Sign in")
        HStack {
            quiet(new ? "I have an account" : "Create an account") { new.toggle(); tried = false; account.message = nil }
            Spacer()
            if !new {
                quiet("Forgot password?") {
                    tried = true
                    if Account.fault(email: email, password: "-", new: false) == nil { tried = false; Task { await account.forgot(email) } } else { focus = .email }
                }
            }
        }
    }

    @ViewBuilder private var signedIn: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(account.email ?? "Signed in").font(.system(size: pt(16), weight: .semibold)).textSelection(.enabled)
            Text("The messages you have read stay read on your other devices.").font(.system(size: pt(14))).foregroundStyle(Theme.sub).fixedSize(horizontal: false, vertical: true)
        }
        note(nil)
        HStack {
            SoftButton(title: "Sign out", icon: "rectangle.portrait.and.arrow.right") { Task { await account.signOut() } }
            Spacer()
            Button("Delete account") { sure = true }.buttonStyle(.plain).font(.system(size: pt(13), weight: .medium)).foregroundStyle(Theme.red).frame(minHeight: hit(0)).contentShape(Rectangle())
        }
        .disabled(account.busy)
        .confirmationDialog("Delete your account?", isPresented: $sure, titleVisibility: .visible) {
            Button("Delete account", role: .destructive) { Task { await account.deleteAccount() } }
        } message: {
            Text("This is one account for every app from jaybulb.com. Deleting it signs you out of all of them and erases what they saved. It can\u{2019}t be undone.")
        }
    }

    private func send() {
        tried = true
        guard Account.fault(email: email, password: password, new: new) == nil else { return }
        tried = false
        Task {
            if new { await account.signUp(email, password); if !account.failed { new = false; password = "" } }
            else { await account.signIn(email, password); if account.signedIn { password = "" } }
        }
    }

    private func field(_ name: String, @ViewBuilder _ box: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(name).font(.system(size: pt(13), weight: .medium)).foregroundStyle(Theme.sub).accessibilityHidden(true)
            box().textFieldStyle(.plain).labelsHidden().font(.system(size: pt(15))).padding(.horizontal, 12).frame(minHeight: hit(38))
                .background(Theme.surface, in: RoundedRectangle(cornerRadius: 8))
                .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(Theme.line))
        }
    }

    /// What is wrong with the form, or what the server said.
    @ViewBuilder private func note(_ fault: String?) -> some View {
        if let text = fault ?? account.message {
            let bad = fault != nil || account.failed
            Label(text, systemImage: bad ? "exclamationmark.circle" : "checkmark.circle").font(.system(size: pt(14))).foregroundStyle(bad ? Theme.red : Theme.green)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func quiet(_ title: String, _ act: @escaping () -> Void) -> some View {
        Button(title, action: act).buttonStyle(.plain).font(.system(size: pt(13), weight: .medium)).foregroundStyle(Theme.link).frame(minHeight: hit(0)).contentShape(Rectangle())
    }
}
