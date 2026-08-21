import SwiftUI

struct ChatView: View {
    @EnvironmentObject var store: SecureStore
    @EnvironmentObject var net: PeerNetworkManager
    @AppStorage("deviceId") private var myDeviceId: String = ""
    let contact: Contact
    @State private var draft: String = ""

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()
            VStack(spacing: 0) {
                statusBar
                ScrollViewReader { proxy in
                    ScrollView {
                        VStack(alignment: .leading, spacing: 8) {
                            ForEach(store.messages(for: contact.deviceId)) { msg in
                                bubble(for: msg)
                            }
                        }
                        .padding()
                    }
                    .onChange(of: store.messages.count) { _ in
                        if let last = store.messages(for: contact.deviceId).last {
                            withAnimation { proxy.scrollTo(last.id, anchor: .bottom) }
                        }
                    }
                }
                inputBar
            }
        }
        .navigationTitle(contact.displayName)
        .onAppear {
            net.connect(deviceId: contact.deviceId, lanServiceName: contact.lanServiceName, fallbackHostPort: contact.lastKnownEndpoint)
        }
    }

    private var statusBar: some View {
        HStack {
            Circle().fill(net.connectionStatus[contact.deviceId] == "Connected" ? Theme.accent : Theme.danger).frame(width: 8, height: 8)
            Text(net.connectionStatus[contact.deviceId] ?? "connecting...")
                .font(Theme.mono(10))
                .foregroundColor(Theme.textSecondary)
            Spacer()
            Image(systemName: "lock.fill").foregroundColor(Theme.accent).font(.system(size: 11))
            Text("E2E ENCRYPTED").font(Theme.mono(10)).foregroundColor(Theme.accent)
        }
        .padding(.horizontal)
        .padding(.vertical, 6)
        .background(Theme.surface)
    }

    private func bubble(for msg: ChatMessage) -> some View {
        HStack {
            if msg.direction == .sent { Spacer() }
            Text(msg.text)
                .font(Theme.mono(13))
                .foregroundColor(msg.direction == .sent ? Color.black : Theme.textPrimary)
                .padding(10)
                .background(msg.direction == .sent ? Theme.accent : Theme.surfaceElevated)
                .clipShape(RoundedRectangle(cornerRadius: 10))
            if msg.direction == .received { Spacer() }
        }
        .id(msg.id)
    }

    private var inputBar: some View {
        HStack(spacing: 10) {
            TextField("", text: $draft, prompt: Text("type message...").foregroundColor(Theme.textSecondary))
                .font(Theme.mono(13))
                .foregroundColor(Theme.textPrimary)
                .padding(10)
                .background(Theme.surfaceElevated)
                .clipShape(RoundedRectangle(cornerRadius: 10))
            Button(action: send) {
                Image(systemName: "paperplane.fill")
                    .foregroundColor(Theme.background)
                    .padding(10)
                    .background(Theme.accent)
                    .clipShape(Circle())
            }
            .disabled(draft.trimmingCharacters(in: .whitespaces).isEmpty)
        }
        .padding()
        .background(Theme.surface)
    }

    private func send() {
        let text = draft.trimmingCharacters(in: .whitespaces)
        guard !text.isEmpty else { return }
        guard let key = try? CryptoManager.shared.sharedKey(withPeerIdentityBase64: contact.identityKeyBase64),
              let encrypted = try? CryptoManager.shared.encrypt(text, with: key) else { return }
        net.send(to: contact.deviceId, myDeviceId: myDeviceId, payload: encrypted)
        store.append(ChatMessage(contactId: contact.deviceId, direction: .sent, text: text))
        draft = ""
    }
}
