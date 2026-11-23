import SwiftUI
import UIKit
import WebKit
import UserNotifications

struct WebView: UIViewRepresentable {
    let appearance: Appearance

    func makeCoordinator() -> Coordinator { Coordinator(appearance: appearance) }

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .default()          // persists settings + running HOT clock
        config.userContentController.add(context.coordinator, name: "hot")

        let webView = WKWebView(frame: .zero, configuration: config)
        webView.navigationDelegate = context.coordinator
        webView.uiDelegate = context.coordinator
        webView.isOpaque = false
        webView.backgroundColor = UIColor(named: "LaunchBackground")
        webView.scrollView.backgroundColor = webView.backgroundColor
        // let the page handle safe areas itself (viewport-fit=cover + env(safe-area-inset-*))
        webView.scrollView.contentInsetAdjustmentBehavior = .never
        webView.allowsBackForwardNavigationGestures = false
        #if DEBUG
        if #available(iOS 16.4, *) { webView.isInspectable = true }
        #endif

        guard let index = Bundle.main.url(forResource: "index", withExtension: "html", subdirectory: "app") else {
            fatalError("Web app (app/index.html) is missing from the bundle")
        }
        webView.loadFileURL(index, allowingReadAccessTo: index.deletingLastPathComponent())
        return webView
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {}

    final class Coordinator: NSObject, WKNavigationDelegate, WKUIDelegate, WKScriptMessageHandler {
        private let appearance: Appearance
        private let alertIDs = ["hot.min", "hot.warn", "hot.max"]

        init(appearance: Appearance) { self.appearance = appearance }

        // MARK: links: keep the bundled app in the web view, open everything else in Safari
        func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction,
                     decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
            if let url = action.request.url, url.scheme != "file", url.scheme != "about" {
                UIApplication.shared.open(url)
                decisionHandler(.cancel)
                return
            }
            decisionHandler(.allow)
        }

        func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration,
                     for action: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
            if let url = action.request.url { UIApplication.shared.open(url) }   // target="_blank"
            return nil
        }

        // MARK: messages from app.js
        func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
            guard let body = message.body as? [String: Any], let action = body["action"] as? String else { return }
            switch action {
            case "theme":
                let light = (body["value"] as? String) == "light"
                DispatchQueue.main.async { self.appearance.scheme = light ? .light : .dark }
            case "timerStart":
                scheduleAlerts(body)
            case "timerClear":
                UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: alertIDs)
            default:
                break
            }
        }

        /// Local notifications at minimum HOT, 5 min before maximum, and maximum HOT.
        private func scheduleAlerts(_ body: [String: Any]) {
            let center = UNUserNotificationCenter.current()
            center.removePendingNotificationRequests(withIdentifiers: alertIDs)
            guard let startMs = (body["start"] as? NSNumber)?.doubleValue,
                  let minMin = (body["min"] as? NSNumber)?.doubleValue,
                  let maxMin = (body["max"] as? NSNumber)?.doubleValue else { return }
            let label = body["label"] as? String ?? ""
            let allowance = body["allowance"] as? Bool ?? false
            let start = Date(timeIntervalSince1970: startMs / 1000)
            let kind = allowance ? "Allowance time" : "HOT"

            var alerts: [(String, Date, String)] = []
            if maxMin > minMin {
                alerts.append(("hot.min", start.addingTimeInterval(minMin * 60), "Minimum \(kind) reached (\(fmt(minMin)))"))
            }
            if maxMin >= 10 {
                alerts.append(("hot.warn", start.addingTimeInterval((maxMin - 5) * 60), "\(kind) ends in 5 minutes (\(fmt(maxMin)))"))
            }
            alerts.append(("hot.max", start.addingTimeInterval(maxMin * 60), "\(allowance ? "Allowance time" : "Maximum HOT") \(fmt(maxMin)) expired"))

            center.requestAuthorization(options: [.alert, .sound]) { granted, _ in
                guard granted else { return }
                for (id, date, title) in alerts {
                    let interval = date.timeIntervalSinceNow
                    guard interval > 1 else { continue }
                    let content = UNMutableNotificationContent()
                    content.title = title
                    content.body = label
                    content.sound = .default
                    let trigger = UNTimeIntervalNotificationTrigger(timeInterval: interval, repeats: false)
                    center.add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
                }
            }
        }

        private func fmt(_ minutes: Double) -> String {
            let m = Int(minutes.rounded())
            return String(format: "%d:%02d", m / 60, m % 60)
        }
    }
}
