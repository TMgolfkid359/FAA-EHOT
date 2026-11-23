import SwiftUI
import UserNotifications

/// Native shell for the HOT 26-27 web app (bundled from ../app, works fully offline).
@main
struct HOT2627App: App {
    @StateObject private var appearance = Appearance()
    private let notificationDelegate = ForegroundNotificationDelegate()

    init() {
        UNUserNotificationCenter.current().delegate = notificationDelegate
    }

    var body: some Scene {
        WindowGroup {
            WebView(appearance: appearance)
                .ignoresSafeArea()
                .background(Color("LaunchBackground"))
                .preferredColorScheme(appearance.scheme)
        }
    }
}

/// Mirrors the web app's light/dark theme so the status bar stays legible.
final class Appearance: ObservableObject {
    @Published var scheme: ColorScheme = .dark
}

/// Show HOT alerts as banners even while the app is open.
final class ForegroundNotificationDelegate: NSObject, UNUserNotificationCenterDelegate {
    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                willPresent notification: UNNotification,
                                withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        completionHandler([.banner, .list, .sound])
    }
}
