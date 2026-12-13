import SwiftUI

@main
struct ErgotApp: App {
    @StateObject private var store = Store()

    var body: some Scene {
        WindowGroup("Ergot") {
            ContentView()
                .environmentObject(store)
                .task { await store.refresh() }
                #if os(macOS)
                .frame(minWidth: 960, minHeight: 600)
                #endif
        }
        #if os(macOS)
        .windowStyle(.hiddenTitleBar)
        .defaultSize(width: 1180, height: 760)
        .commands {
            CommandGroup(after: .newItem) {
                Button("Check Now") { Task { await store.refresh() } }.keyboardShortcut("r")
            }
        }
        #endif
    }
}
