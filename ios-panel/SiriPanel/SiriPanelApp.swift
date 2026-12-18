import SwiftUI

@main
struct SiriPanelApp: App {
    @StateObject private var store = PanelStore()

    var body: some Scene {
        WindowGroup {
            ContentView(store: store)
        }
    }
}
