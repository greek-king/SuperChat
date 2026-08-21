import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var store: SecureStore
    @EnvironmentObject var net: PeerNetworkManager
    @State private var showPanicConfirm = false
    @State private var wiped = false

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()
            VStack(spacing: 24) {
                VStack(spacing: 6) {
                    Text("SETTINGS://")
                        .font(Theme.mono(16, weight: .bold))
                        .foregroundColor(Theme.accent)
                    Text("No servers. No accounts. No cloud backup.\nEverything below lives only on this device.")
                        .font(Theme.mono(11))
                        .foregroundColor(Theme.textSecondary)
                        .multilineTextAlignment(.center)
                }
                .padding(.top, 30)

                infoRow(label: "CONTACTS STORED", value: "\(store.contacts.count)")
                infoRow(label: "MESSAGES STORED", value: "\(store.messages.count)")

                Spacer()

                Button(role: .destructive) {
                    showPanicConfirm = true
                } label: {
                    VStack(spacing: 6) {
                        Image(systemName: "flame.fill").font(.system(size: 28))
                        Text("PANIC — WIPE EVERYTHING")
                            .font(Theme.mono(15, weight: .bold))
                    }
                    .foregroundColor(.black)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 18)
                    .background(Theme.danger)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                    .shadow(color: Theme.danger.opacity(0.6), radius: 10)
                }
                .padding(.horizontal)

                Text("Instantly deletes all chats, contacts, encryption keys, and logs. Cannot be undone.")
                    .font(Theme.mono(10))
                    .foregroundColor(Theme.textSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 30)
                    .padding(.bottom, 30)
            }
        }
        .alert("Confirm Panic Wipe", isPresented: $showPanicConfirm) {
            Button("Cancel", role: .cancel) {}
            Button("WIPE NOW", role: .destructive) { panic() }
        } message: {
            Text("This permanently destroys all local data and encryption keys on this device. This cannot be undone.")
        }
        .fullScreenCover(isPresented: $wiped) {
            WipedConfirmationView(isPresented: $wiped)
        }
    }

    private func infoRow(label: String, value: String) -> some View {
        HStack {
            Text(label).font(Theme.mono(12)).foregroundColor(Theme.textSecondary)
            Spacer()
            Text(value).font(Theme.mono(12, weight: .bold)).foregroundColor(Theme.textPrimary)
        }
        .padding()
        .background(Theme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 10))
        .padding(.horizontal)
    }

    private func panic() {
        net.panicTeardown()
        store.panicWipe()
        wiped = true
    }
}

private struct WipedConfirmationView: View {
    @Binding var isPresented: Bool
    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            VStack(spacing: 16) {
                Image(systemName: "checkmark.seal.fill").font(.system(size: 50)).foregroundColor(Theme.accent)
                Text("ALL DATA DESTROYED")
                    .font(Theme.mono(18, weight: .bold))
                    .foregroundColor(Theme.accent)
                Text("Fresh identity generated. No trace of previous contacts or messages remains on this device.")
                    .font(Theme.mono(12))
                    .foregroundColor(Theme.textSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 40)
                Button("OK") { isPresented = false }
                    .font(Theme.mono(13, weight: .bold))
                    .foregroundColor(.black)
                    .padding(.horizontal, 30).padding(.vertical, 10)
                    .background(Theme.accent)
                    .clipShape(Capsule())
                    .padding(.top, 10)
            }
        }
    }
}
