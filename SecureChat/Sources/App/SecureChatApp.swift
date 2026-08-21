import SwiftUI

@main
struct SecureChatApp: App {
    @StateObject private var store = SecureStore.shared
    @StateObject private var net = PeerNetworkManager.shared
    @AppStorage("deviceId") private var deviceId: String = UUID().uuidString
    @AppStorage("displayName") private var displayName: String = "Anon-\(Int.random(in: 1000...9999))"

    init() {
        // Wire incoming network bytes -> decrypt -> store.
        PeerNetworkManager.shared.onMessageReceived = { fromDeviceId, raw in
            guard let contact = SecureStore.shared.contacts.first(where: { $0.deviceId == fromDeviceId }) else { return }
            guard let key = try? CryptoManager.shared.sharedKey(withPeerIdentityBase64: contact.identityKeyBase64) else { return }
            guard let text = try? CryptoManager.shared.decrypt(raw, with: key) else { return }
            let msg = ChatMessage(contactId: fromDeviceId, direction: .received, text: text)
            DispatchQueue.main.async { SecureStore.shared.append(msg) }
        }
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
                .environmentObject(net)
                .preferredColorScheme(.dark)
                .onAppear {
                    net.startListening(deviceId: deviceId)
                    net.startBrowsing()
                }
        }
    }
}
