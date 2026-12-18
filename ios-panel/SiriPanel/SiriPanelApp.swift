import SwiftUI

@main
struct SiriPanelApp: App {
    var body: some Scene {
        WindowGroup {
            WebContainerView()
                .background(Color(.systemBackground).ignoresSafeArea())
        }
    }
}
