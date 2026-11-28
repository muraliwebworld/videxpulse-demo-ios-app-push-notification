# Videxpulse Demo iOS App (Push Notifications)

Demo iOS application demonstrating **Videxpulse iOS SDK** ([`videxpulse-push-notification-ios-sdk`](https://github.com/muraliwebworld/videxpulse-push-notification-ios-sdk)) with automatic permission prompt, APNs / Firebase iOS push delivery, foreground banners, background notifications, click tracking, and Universal Link (`https://www.videxpulse.cloud`) deep linking.

---

## 1. Setup

1. **Videxpulse Dashboard:**
   - Open [https://videxpulse.cloud](https://videxpulse.cloud) → **App Settings**:
     - **Direct APNs (recommended for quick iOS testing):** Open **iOS Notifications (APNs)**, enable **Use Direct APNs for iOS (without Firebase)**, and enter your Apple **Team ID**, **Key ID**, **Bundle ID**, and **`.p8` Private Key**.
     - **OR Firebase iOS:** Enable **Firebase Push** in **Firebase (FCM / n8n)**, upload your Service Account JSON, and configure APNs inside Firebase Console.
   - Open **Quickstart & API** and copy your **App ID**, **API Key**, and **Secret Key**.
2. **Create `Config.xcconfig` (git-ignored):**
   ```bash
   cp Config.example.xcconfig Config.xcconfig
   ```
   Fill in your `VIDEXPULSE_APP_ID`, `VIDEXPULSE_API_KEY`, and `VIDEXPULSE_SECRET_KEY` (or `VIDEXPULSE_TOKEN_ENDPOINT` for production).
3. **Open in Xcode:**
   - Open `VidexpulseDemo.xcodeproj` in Xcode.
   - Select your Apple Developer **Team** and set a unique **Bundle Identifier** under **Signing & Capabilities**.
   - Ensure **Push Notifications**, **Background Modes → Remote notifications**, and **Associated Domains** (`applinks:www.videxpulse.cloud`) are enabled.
   - Run on a **physical iPhone** (iOS Simulator does not issue APNs device tokens).

---

## 2. Home Screen Flow

The app home screen stays minimal with:
- **Click URL** input (defaults to `https://www.videxpulse.cloud`)
- **Subscribe for Push Notification** button
- **Send Test Notification** button

### Automatic Launch & Subscription
1. On launch, the app prompts for iOS notification permission (`UNUserNotificationCenter`).
2. Once allowed, `UIApplication.shared.registerForRemoteNotifications()` obtains the APNs token and registers the iPhone with `https://videxpulse.cloud`.
3. The registered **Device ID** appears in the status card and logs.

### Testing Foreground & Background Notifications
- **Foreground:** Keep the app open and tap **Send Test Notification**. `willPresent` displays the banner at the top of the screen.
- **Background / Closed App:** Close the app on your iPhone and send a push from [https://videxpulse.cloud/compose](https://videxpulse.cloud/compose) (Broadcast or targeting your iOS device). Tap the notification to open the app and record the click in **Message Analytics**.
