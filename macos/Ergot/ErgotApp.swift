import SwiftUI

@main
struct ErgotApp: App {
    @StateObject private var store = Store()
    @AppStorage("welcomed") private var welcomed = false

    var body: some Scene {
        WindowGroup("Ergot") {
            Entrance { ContentView() }
                .environmentObject(store)
                .task {
                    while !Task.isCancelled {  // on launch, then every half hour while the app is open
                        let through = await store.refresh()  // and again in a minute if the network was down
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
