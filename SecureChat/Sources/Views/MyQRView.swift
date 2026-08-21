import SwiftUI

struct MyQRView: View {
    @AppStorage("deviceId") private var deviceId: String = UUID().uuidString
    @AppStorage("displayName") private var displayName: String = "Anon"
    @AppStorage("manualEndpoint") private var manualEndpoint: String = ""
    @State private var qrImage: UIImage?

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()
            VStack(spacing: 24) {
                Text("YOUR_IDENTITY.QR")
                    .font(Theme.mono(16, weight: .bold))
                    .foregroundColor(Theme.accent)
                    .padding(.top, 30)

                if let qrImage {
                    Image(uiImage: qrImage)
                        .interpolation(.none)
                        .resizable()
                        .frame(width: 240, height: 240)
                        .padding(16)
                        .background(Color.white)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                        .glowBorder()
                }

                VStack(spacing: 10) {
                    fieldRow(label: "NAME", binding: $displayName)
                    fieldRow(label: "PUBLIC ADDR (optional)", binding: $manualEndpoint, placeholder: "ip:port")
                }
                .padding(.horizontal)

                Text("Anyone who scans this can start an end-to-end encrypted chat with you. No account, no server — just this key pair.")
                    .font(Theme.mono(11))
                    .foregroundColor(Theme.textSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 30)

                Spacer()
            }
        }
        .onAppear(perform: regenerate)
        .onChange(of: displayName) { _ in regenerate() }
        .onChange(of: manualEndpoint) { _ in regenerate() }
    }

    private func fieldRow(label: String, binding: Binding<String>, placeholder: String = "") -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label).font(Theme.mono(10)).foregroundColor(Theme.textSecondary)
            TextField(placeholder, text: binding)
                .font(Theme.mono(13))
                .foregroundColor(Theme.textPrimary)
                .padding(10)
                .background(Theme.surfaceElevated)
                .clipShape(RoundedRectangle(cornerRadius: 8))
                .autocorrectionDisabled()
        }
    }

    private func regenerate() {
        let payload = IdentityPayload(
            displayName: displayName,
            identityKeyBase64: CryptoManager.shared.identityPublicKeyBase64,
            deviceId: deviceId,
            lanServiceName: deviceId,
            preferredEndpoint: manualEndpoint.isEmpty ? nil : manualEndpoint
        )
        qrImage = QRCodeGenerator.image(for: payload)
    }
}
