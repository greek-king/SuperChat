import SwiftUI

struct ChatListView: View {
    @EnvironmentObject var store: SecureStore

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.background.ignoresSafeArea()
                if store.contacts.isEmpty {
                    VStack(spacing: 14) {
                        Image(systemName: "person.crop.circle.badge.questionmark")
                            .font(.system(size: 48))
                            .foregroundColor(Theme.accentDim)
                        Text("NO_CONTACTS_FOUND")
                            .font(Theme.mono(16, weight: .bold))
                            .foregroundColor(Theme.textPrimary)
                        Text("Scan a QR code from the \"Add Peer\" tab to start an encrypted chat.")
                            .font(Theme.mono(12))
                            .foregroundColor(Theme.textSecondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 40)
                    }
                } else {
                    ScrollView {
                        VStack(spacing: 10) {
                            ForEach(store.contacts) { contact in
                                NavigationLink(destination: ChatView(contact: contact)) {
                                    ContactRow(contact: contact)
                                }
                            }
                        }
                        .padding()
                    }
                }
            }
            .navigationTitle("SECURECHAT://")
            .toolbarBackground(Theme.surface, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
        }
    }
}

private struct ContactRow: View {
    @EnvironmentObject var store: SecureStore
    let contact: Contact

    var lastMessage: ChatMessage? {
        store.messages(for: contact.deviceId).last
    }

    var body: some View {
        HStack {
            Circle()
                .fill(Theme.accentDim.opacity(0.3))
                .frame(width: 40, height: 40)
                .overlay(Text(String(contact.displayName.prefix(1))).font(Theme.mono(16, weight: .bold)).foregroundColor(Theme.accent))
            VStack(alignment: .leading, spacing: 3) {
                Text(contact.displayName)
                    .font(Theme.mono(14, weight: .bold))
                    .foregroundColor(Theme.textPrimary)
                Text(lastMessage?.text ?? "[ encrypted channel ready ]")
                    .font(Theme.mono(11))
                    .foregroundColor(Theme.textSecondary)
                    .lineLimit(1)
            }
            Spacer()
        }
        .padding(12)
        .background(Theme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 10))
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(Theme.border, lineWidth: 1))
    }
}
