import SwiftUI

struct ContentView: View {
    @ObservedObject private var store = DemoStore.shared

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text("Videxpulse iOS Push Demo")
                    .font(.title2.bold())

                Text(store.statusText)
                    .font(.footnote)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(14)
                    .background(Color(UIColor.secondarySystemBackground))
                    .cornerRadius(10)

                VStack(alignment: .leading, spacing: 6) {
                    Text("Click URL (Deep Link)")
                        .font(.caption.bold())
                    TextField("https://www.videxpulse.cloud", text: $store.clickUrl)
                        .textFieldStyle(.roundedBorder)
                        .keyboardType(.URL)
                        .autocapitalization(.none)
                        .disableAutocorrection(true)
                }

                Button(action: {
                    (UIApplication.shared.delegate as? AppDelegate)?.requestPermissionAndSubscribe()
                }) {
                    Text("Subscribe for Push Notification")
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                }
                .buttonStyle(.borderedProminent)

                Button(action: {
                    store.sendTestNotification()
                }) {
                    Text("Send Test Notification")
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                }
                .buttonStyle(.bordered)

                VStack(alignment: .leading, spacing: 6) {
                    Text("Logs:")
                        .font(.caption.bold())
                        .foregroundColor(.white.opacity(0.8))
                    ForEach(Array(store.logs.enumerated()), id: \.offset) { _, line in
                        Text(line)
                            .font(.system(size: 12, design: .monospaced))
                            .foregroundColor(Color(red: 0.89, green: 0.91, blue: 0.94))
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(14)
                .background(Color(red: 0.06, green: 0.09, blue: 0.16))
                .cornerRadius(10)
            }
            .padding(20)
        }
    }
}
