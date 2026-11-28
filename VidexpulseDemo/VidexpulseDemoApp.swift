import SwiftUI

@main
struct VidexpulseDemoApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        WindowGroup {
            ContentView()
                .onOpenURL { url in
                    DemoStore.shared.log("Opened via URL: \(url.absoluteString)")
                    DemoStore.shared.setStatus("Opened via Deep Link: \(url.absoluteString)")
                }
                .onContinueUserActivity(NSUserActivityTypeBrowsingWeb) { activity in
                    if let url = activity.webpageURL {
                        DemoStore.shared.log("Opened via Universal Link: \(url.absoluteString)")
                        DemoStore.shared.setStatus("Opened via Deep Link: \(url.absoluteString)")
                    }
                }
        }
    }
}
