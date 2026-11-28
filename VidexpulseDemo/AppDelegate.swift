import UIKit
import UserNotifications
import VidexpulseSDK
#if canImport(FirebaseCore)
import FirebaseCore
#endif
#if canImport(FirebaseMessaging)
import FirebaseMessaging
#endif

final class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {

    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        if DemoConfig.deliveryMode == .fcm {
            #if canImport(FirebaseCore)
            if Bundle.main.path(forResource: "GoogleService-Info", ofType: "plist") != nil {
                FirebaseApp.configure()
                DemoStore.shared.log("FirebaseApp configured from GoogleService-Info.plist")
            } else {
                DemoStore.shared.log("GoogleService-Info.plist missing! Add it to VidexpulseDemo target for Firebase iOS.")
            }
            #endif
            #if canImport(FirebaseMessaging)
            Messaging.messaging().delegate = self
            #endif
        }

        if DemoConfig.appId.isEmpty {
            DemoStore.shared.setStatus("Missing VIDEXPULSE_APP_ID in Config.xcconfig")
            DemoStore.shared.log("Copy Config.example.xcconfig to Config.xcconfig and set your Videxpulse credentials.")
        } else {
            VidexpulseClient.shared.configure(
                VidexpulseConfig(
                    baseUrl: DemoConfig.baseUrl,
                    appId: DemoConfig.appId,
                    mode: DemoConfig.deliveryMode,
                    publishTokenProvider: {
                        try await DemoStore.shared.resolvePublishToken()
                    }
                )
            )
            VidexpulseClient.shared.onNotificationClick = { clickUrl, _ in
                DemoStore.shared.log("Notification clicked! clickUrl=\(clickUrl)")
                if !clickUrl.isEmpty {
                    DemoStore.shared.setStatus("Opened from notification: \(clickUrl)")
                }
            }
        }

        UNUserNotificationCenter.current().delegate = self
        requestPermissionAndSubscribe()
        return true
    }

    func requestPermissionAndSubscribe() {
        guard !DemoConfig.appId.isEmpty else { return }
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .badge, .sound]) { granted, error in
            if let error {
                DemoStore.shared.log("Permission error: \(error.localizedDescription)")
                return
            }
            DemoStore.shared.log("Notification permission granted = \(granted)")
            if granted {
                DemoStore.shared.setStatus("Status: Registering push token...")
                DispatchQueue.main.async {
                    UIApplication.shared.registerForRemoteNotifications()
                }
            } else {
                DemoStore.shared.setStatus("Status: Notification permission denied")
            }
        }
    }

    func application(_ application: UIApplication, didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data) {
        let hex = deviceToken.map { String(format: "%02.2hhx", $0) }.joined()
        DemoStore.shared.log("APNs token received (\(hex.prefix(16))...)")

        if DemoConfig.deliveryMode == .fcm {
            #if canImport(FirebaseMessaging)
            Messaging.messaging().apnsToken = deviceToken
            Messaging.messaging().token { token, error in
                if let error {
                    DemoStore.shared.setStatus("Firebase FCM token error")
                    DemoStore.shared.log("Firebase Messaging token error: \(error.localizedDescription)")
                    return
                }
                if let fcmToken = token, !fcmToken.isEmpty {
                    self.registerFcmTokenWithVidexpulse(fcmToken)
                }
            }
            return
            #endif
        }

        VidexpulseClient.shared.registerApnsDeviceToken(deviceToken, deviceUserId: "ios_demo_user") { result in
            switch result {
            case .success(let device):
                DemoStore.shared.setStatus("Subscribed! Device ID: \(device.id)")
                DemoStore.shared.log("Registered APNs on Videxpulse: deviceId=\(device.id), provider=\(device.provider)")
            case .failure(let error):
                DemoStore.shared.setStatus("Registration failed")
                DemoStore.shared.log("Registration error: \(error.localizedDescription)")
            }
        }
    }

    private func registerFcmTokenWithVidexpulse(_ fcmToken: String) {
        DemoStore.shared.log("Firebase FCM token received (\(fcmToken.prefix(16))...)")
        VidexpulseClient.shared.registerFcmToken(fcmToken, deviceUserId: "ios_demo_user") { result in
            switch result {
            case .success(let device):
                DemoStore.shared.setStatus("Subscribed (FCM)! Device ID: \(device.id)")
                DemoStore.shared.log("Registered FCM on Videxpulse: deviceId=\(device.id), provider=\(device.provider)")
            case .failure(let error):
                DemoStore.shared.setStatus("Registration failed")
                DemoStore.shared.log("Registration error: \(error.localizedDescription)")
            }
        }
    }

    func application(_ application: UIApplication, didFailToRegisterForRemoteNotificationsWithError error: Error) {
        DemoStore.shared.setStatus("APNs registration failed")
        DemoStore.shared.log("APNs error (requires physical iPhone): \(error.localizedDescription)")
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        let title = notification.request.content.title
        DemoStore.shared.log("Foreground notification received: \(title)")
        completionHandler([.banner, .badge, .sound])
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        VidexpulseClient.shared.handleNotificationResponse(response)
        completionHandler()
    }
}

#if canImport(FirebaseMessaging)
extension AppDelegate: MessagingDelegate {
    func messaging(_ messaging: Messaging, didReceiveRegistrationToken fcmToken: String?) {
        guard DemoConfig.deliveryMode == .fcm, let token = fcmToken, !token.isEmpty else { return }
        registerFcmTokenWithVidexpulse(token)
    }
}
#endif
