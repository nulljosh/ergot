import SwiftUI

@main
struct ErgotApp: App {
    @StateObject private var store = Store()
    @StateObject private var account = Account()
    @AppStorage("welcomed") private var welcomed = false

    var body: some Scene {
        WindowGroup("Ergot") {
            Entrance { ContentView() }
                .environmentObject(store)
                .environmentObject(account)
                .task(id: "\(account.email ?? "") \(store.changed)") {  // on launch, on signing in, and shortly after a mark changes
                    try? await Task.sleep(nanoseconds: 800_000_000)
                    if !Task.isCancelled { await store.sync(account) }
                }
                .task {
                    while !Task.isCancelled {  // on launch, then every half hour while the app is open
                        let through = await store.refresh()
                        await store.sync(account)  // and again in a minute if the network was down
                        try? await Task.sleep(nanoseconds: through ? 1_800_000_000_000 : 60_000_000_000)
                    }
                }
                #if os(macOS)
                .frame(minWidth: 420, minHeight: 560)
                #endif
        }
        #if os(macOS)
        .windowStyle(.hiddenTitleBar)
        .defaultSize(width: 1120, height: 740)
        .commands {
            CommandGroup(after: .newItem) {
                Button("Check Now") { Task { await store.refresh() } }.keyboardShortcut("r")
            }
            CommandGroup(replacing: .help) { Button("Show Welcome") { welcomed = false } }
        }
        #endif
    }
}
