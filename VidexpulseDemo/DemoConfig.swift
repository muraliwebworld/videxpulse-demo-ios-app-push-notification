import Foundation
import VidexpulseSDK

enum DemoConfig {
    static var baseUrl: String {
        let raw = (Bundle.main.object(forInfoDictionaryKey: "VIDEXPULSE_BASE_URL") as? String) ?? "https://videxpulse.cloud"
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty || trimmed.hasPrefix("$(") ? "https://videxpulse.cloud" : trimmed
    }

    static var appId: String {
        let raw = (Bundle.main.object(forInfoDictionaryKey: "VIDEXPULSE_APP_ID") as? String) ?? ""
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.hasPrefix("$(") ? "" : trimmed
    }

    static var apiKey: String {
        let raw = (Bundle.main.object(forInfoDictionaryKey: "VIDEXPULSE_API_KEY") as? String) ?? ""
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.hasPrefix("$(") ? "" : trimmed
    }

    static var secretKey: String {
        let raw = (Bundle.main.object(forInfoDictionaryKey: "VIDEXPULSE_SECRET_KEY") as? String) ?? ""
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.hasPrefix("$(") ? "" : trimmed
    }

    static var tokenEndpoint: String {
        let raw = (Bundle.main.object(forInfoDictionaryKey: "VIDEXPULSE_TOKEN_ENDPOINT") as? String) ?? ""
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.hasPrefix("$(") ? "" : trimmed
    }

    static var deliveryMode: VidexpulseDeliveryMode {
        let raw = ((Bundle.main.object(forInfoDictionaryKey: "VIDEXPULSE_DELIVERY_MODE") as? String) ?? "apns")
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
        return raw == "fcm" ? .fcm : .apns
    }
}

final class DemoStore: ObservableObject {
    static let shared = DemoStore()

    @Published var statusText: String = "Status: Checking notification permission..."
    @Published var logs: [String] = []
    @Published var clickUrl: String = "https://www.videxpulse.cloud"

    private var cachedPublishToken: String = ""

    private init() {}

    func log(_ message: String) {
        DispatchQueue.main.async {
            self.logs.append("• \(message)")
        }
    }

    func setStatus(_ text: String) {
        DispatchQueue.main.async {
            self.statusText = text
        }
    }

    func resolvePublishToken() async throws -> String {
        if !cachedPublishToken.isEmpty {
            return cachedPublishToken
        }

        if !DemoConfig.tokenEndpoint.isEmpty, let url = URL(string: DemoConfig.tokenEndpoint) {
            let (data, response) = try await URLSession.shared.data(from: url)
            if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
                throw NSError(domain: "VidexpulseDemo", code: http.statusCode, userInfo: [NSLocalizedDescriptionKey: "Token endpoint HTTP \(http.statusCode)"])
            }
            if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let tok = (json["publishToken"] as? String) ?? (json["token"] as? String),
               !tok.isEmpty {
                cachedPublishToken = tok
                return tok
            }
        }

        if !DemoConfig.appId.isEmpty && !DemoConfig.apiKey.isEmpty && !DemoConfig.secretKey.isEmpty {
            let cleanBase = DemoConfig.baseUrl.replacingOccurrences(of: "/+$", with: "", options: .regularExpression)
            guard let url = URL(string: "\(cleanBase)/api/apps/\(DemoConfig.appId)/sdk-token") else {
                throw NSError(domain: "VidexpulseDemo", code: -1, userInfo: [NSLocalizedDescriptionKey: "Invalid sdk-token URL"])
            }
            var req = URLRequest(url: url)
            req.httpMethod = "POST"
            req.setValue("application/json", forHTTPHeaderField: "Content-Type")
            req.setValue(DemoConfig.apiKey, forHTTPHeaderField: "x-videxpulse-api-key")
            req.setValue(DemoConfig.secretKey, forHTTPHeaderField: "x-videxpulse-secret-key")
            req.httpBody = try JSONSerialization.data(withJSONObject: ["platform": "ios"])

            let (data, response) = try await URLSession.shared.data(for: req)
            if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
                let text = String(data: data, encoding: .utf8) ?? ""
                throw NSError(domain: "VidexpulseDemo", code: http.statusCode, userInfo: [NSLocalizedDescriptionKey: "sdk-token HTTP \(http.statusCode): \(text)"])
            }
            if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let tok = json["publishToken"] as? String,
               !tok.isEmpty {
                cachedPublishToken = tok
                return tok
            }
        }

        throw NSError(
            domain: "VidexpulseDemo",
            code: -2,
            userInfo: [NSLocalizedDescriptionKey: "Configure Config.xcconfig with VIDEXPULSE_APP_ID and VIDEXPULSE_API_KEY + VIDEXPULSE_SECRET_KEY (or VIDEXPULSE_TOKEN_ENDPOINT)."]
        )
    }

    func sendTestNotification() {
        let deviceId = VidexpulseClient.shared.currentDeviceId()
        guard !deviceId.isEmpty else {
            log("Device is not subscribed yet. Tap 'Subscribe for Push Notification' first.")
            return
        }

        let targetClickUrl = clickUrl.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ? "https://www.videxpulse.cloud"
            : clickUrl.trimmingCharacters(in: .whitespacesAndNewlines)

        log("Sending test notification to deviceId=\(deviceId) (clickUrl=\(targetClickUrl))...")

        Task {
            do {
                let token = try await resolvePublishToken()
                let cleanBase = DemoConfig.baseUrl.replacingOccurrences(of: "/+$", with: "", options: .regularExpression)
                guard let url = URL(string: "\(cleanBase)/api/notifications") else { return }

                var req = URLRequest(url: url)
                req.httpMethod = "POST"
                req.setValue("application/json", forHTTPHeaderField: "Content-Type")
                req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
                let body: [String: Any] = [
                    "appId": DemoConfig.appId,
                    "title": "Videxpulse iOS Demo Push",
                    "body": "Foreground & deep-link test notification from iOS demo app",
                    "clickUrl": targetClickUrl,
                    "audienceType": "broadcast",
                    "deviceIds": [deviceId]
                ]
                req.httpBody = try JSONSerialization.data(withJSONObject: body)

                let (data, response) = try await URLSession.shared.data(for: req)
                if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
                    let text = String(data: data, encoding: .utf8) ?? ""
                    log("Send test notification error HTTP \(http.statusCode): \(text)")
                    return
                }
                let json = (try? JSONSerialization.jsonObject(with: data) as? [String: Any]) ?? [:]
                let notifId = (json["notification"] as? [String: Any])?["id"] as? String ?? ""
                log("Notification queued! notificationId=\(notifId)")
            } catch {
                log("Send test notification error: \(error.localizedDescription)")
            }
        }
    }
}
