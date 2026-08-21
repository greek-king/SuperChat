import SwiftUI

struct ScanView: View {
    @EnvironmentObject var store: SecureStore
    @State private var justAdded: Contact?

    var body: some View {
        ZStack {
            QRScannerView { payload in
                let contact = Contact(
                    displayName: payload.displayName,
                    identityKeyBase64: payload.identityKeyBase64,
                    deviceId: payload.deviceId,
                    lanServiceName: payload.lanServiceName,
                    lastKnownEndpoint: payload.preferredEndpoint
                )
                store.addContact(contact)
                justAdded = contact
            }
            .ignoresSafeArea()

            VStack {
                Spacer()
                RoundedRectangle(cornerRadius: 20)
                    .stroke(Theme.accent, lineWidth: 2)
                    .frame(width: 240, height: 240)
                    .shadow(color: Theme.accent.opacity(0.6), radius: 12)
                Spacer()
                Text("ALIGN_QR_IN_FRAME")
                    .font(Theme.mono(12, weight: .bold))
                    .foregroundColor(Theme.accent)
                    .padding(.bottom, 40)
            }

            if let contact = justAdded {
                VStack {
                    Spacer()
                    VStack(spacing: 8) {
                        Image(systemName: "checkmark.shield.fill").foregroundColor(Theme.accent).font(.system(size: 30))
                        Text("PEER ADDED: \(contact.displayName)")
                            .font(Theme.mono(13, weight: .bold))
                            .foregroundColor(Theme.textPrimary)
                    }
                    .padding()
                    .cardStyle()
                    .padding(.bottom, 60)
                }
                .transition(.move(edge: .bottom))
            }
        }
        .background(Theme.background)
    }
}
