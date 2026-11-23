# HOT 26-27: iOS app

A native iPad/iPhone app (Swift + WebKit) that bundles the web app in `../app`. All tables are inside the app, so
it works fully offline. The live METAR feature needs a network connection.

What the native app adds over the website:
- **HOT / allowance clock notifications** at the minimum HOT, 5 minutes before the maximum, and at the maximum, even
  when the app is closed or the iPad is locked. iOS asks for notification permission the first time a clock is started.
- The status bar follows the app's light/dark theme, and external links open in Safari.

```
ios/
  HOT2627.xcodeproj           Xcode project (shared scheme "HOT2627")
  HOT2627/HOT2627App.swift    app entry, theme, notification presentation
  HOT2627/WebView.swift       WKWebView loading app/index.html, JS ↔ native bridge, notifications
  HOT2627/Info.plist
  HOT2627/Assets.xcassets     app icon (1024 px) and launch colour
  ExportOptions.plist         used by the TestFlight workflow
```
The project references `../app` as a folder, so any change to the web app is included in the next build automatically.

## Requirements
- A Mac with **Xcode 16** or newer.
- An **Apple Developer Program** membership, preferably your company's organization account. A free Apple ID can run
  the app on your own device for testing, but that install expires after 7 days.

## Run it on an iPad (testing)
1. Open `ios/HOT2627.xcodeproj` in Xcode.
2. Select the **HOT2627** target → **Signing & Capabilities** → choose your **Team**, and change the **Bundle Identifier**
   from `com.yourcompany.hot2627` to your own (e.g. `com.acmeair.hot2627`).
3. Connect the iPad by USB (or pick it on the same Wi-Fi), select it as the run destination, and press **Run** (⌘R).
   The first time, enable **Developer Mode** on the iPad (Settings → Privacy & Security) and trust the developer profile.

## Deploying to company iPads
Pick one with your IT department. Most companies manage iPads with an MDM (Jamf, Intune, Kandji, Workspace ONE…).

| Option | Best for | Notes |
|---|---|---|
| **TestFlight** | Pilot / evaluation | Up to 100 internal testers in your App Store Connect team, or 10,000 external testers after a light review. Each build expires after 90 days. |
| **Custom App (Apple Business Manager)** | **Recommended for a company fleet** | Private App Store distribution to your organization only. Goes through App Review, then IT assigns it to managed iPads through ABM + MDM. Updates install automatically. |
| **In-house (Apple Developer Enterprise Program)** | Companies that already have an Enterprise account | Signed with the enterprise certificate and pushed by MDM. No App Review. |
| **Ad Hoc** | A handful of devices | Each iPad's UDID must be registered. Up to 100 devices per device type per year. |

The **public App Store** is not recommended. Apple may reject apps that are mainly a wrapped website (guideline 4.2), and an
operational deicing tool belongs in your company's own distribution channel.

### Archive and upload from Xcode (any of the above)
1. Set the run destination to **Any iOS Device (arm64)**.
2. **Product → Archive**.
3. In the Organizer, **Distribute App**, then choose **App Store Connect** (TestFlight / Custom App), **Enterprise**, or **Ad Hoc**.

For a Custom App, create the app in App Store Connect, then under **Pricing and Availability** choose
**Private availability → Apple Business Manager** and enter your organization ID.

### Or upload from GitHub Actions (no Mac needed)
`.github/workflows/ios-testflight.yml` (manual run) archives, signs and uploads to App Store Connect / TestFlight.
Set it up once:
1. App Store Connect → Users and Access → Integrations → **App Store Connect API** → create a key with the **Admin** role.
2. Repository **Settings → Secrets and variables → Actions**:
   - secrets: `APPLE_TEAM_ID`, `ASC_KEY_ID`, `ASC_ISSUER_ID`, `ASC_KEY_P8` (the full text of the downloaded `.p8` file)
   - variable: `BUNDLE_ID`
3. Create the app record in App Store Connect with that bundle ID.
4. **Actions → iOS upload to TestFlight → Run workflow**.

This workflow hasn't been run yet because it needs your Apple account. The separate **iOS build check** workflow compiles
the app on every push, so build problems show up early.

## Before operational use
This is a reference tool, not an FAA product. Have it accepted under your company's FAA-approved ground deicing/anti-icing
program and your EFB/iPad app approval process before crews rely on it.

## Updating the data
When the FAA issues a revision or a new season's tables: regenerate the data (see the top-level README), bump
**MARKETING_VERSION** (target → General → Version), archive and distribute again.
