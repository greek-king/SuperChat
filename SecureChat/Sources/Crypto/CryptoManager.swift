import Foundation
import CryptoKit

/// All cryptography for the app lives here.
///
/// Identity:  Curve25519 signing keypair — this IS the user's identity,
///            its public key is what gets embedded in the QR code.
/// Handshake: X25519 key agreement per-contact -> HKDF -> per-conversation
///            symmetric key. Every message additionally uses a fresh nonce.
/// At rest:   the local message store is encrypted with a separate key that
///            never leaves the Keychain (see SecureStore).
final class CryptoManager {
    static let shared = CryptoManager()
    private let service = "com.securechat.identity"

    private(set) var signingPrivateKey: Curve25519.Signing.PrivateKey
    private(set) var agreementPrivateKey: Curve25519.KeyAgreement.PrivateKey

    private init() {
        if let signingData = KeychainHelper.load(service: service, account: "signing"),
           let agreementData = KeychainHelper.load(service: service, account: "agreement"),
           let sk = try? Curve25519.Signing.PrivateKey(rawRepresentation: signingData),
           let ak = try? Curve25519.KeyAgreement.PrivateKey(rawRepresentation: agreementData) {
            self.signingPrivateKey = sk
            self.agreementPrivateKey = ak
        } else {
            let sk = Curve25519.Signing.PrivateKey()
            let ak = Curve25519.KeyAgreement.PrivateKey()
            KeychainHelper.save(sk.rawRepresentation, service: service, account: "signing")
            KeychainHelper.save(ak.rawRepresentation, service: service, account: "agreement")
            self.signingPrivateKey = sk
            self.agreementPrivateKey = ak
        }
    }

    var identityPublicKeyBase64: String {
        // We ship both public keys concatenated: signing || agreement
        var combined = signingPrivateKey.publicKey.rawRepresentation
        combined.append(agreementPrivateKey.publicKey.rawRepresentation)
        return combined.base64EncodedString()
    }

    /// Derive a symmetric session key shared with a contact given their
    /// public identity blob (as decoded from their QR code).
    func sharedKey(withPeerIdentityBase64 base64: String) throws -> SymmetricKey {
        guard let data = Data(base64Encoded: base64), data.count == 64 else {
            throw CryptoError.invalidIdentity
        }
        let peerAgreementKeyData = data.suffix(32)
        let peerAgreementKey = try Curve25519.KeyAgreement.PublicKey(rawRepresentation: peerAgreementKeyData)
        let shared = try agreementPrivateKey.sharedSecretFromKeyAgreement(with: peerAgreementKey)
        return shared.hkdfDerivedSymmetricKey(
            using: SHA256.self,
            salt: "SecureChatV1".data(using: .utf8)!,
            sharedInfo: Data(),
            outputByteCount: 32
        )
    }

    func encrypt(_ plaintext: String, with key: SymmetricKey) throws -> Data {
        let sealed = try AES.GCM.seal(Data(plaintext.utf8), using: key)
        guard let combined = sealed.combined else { throw CryptoError.sealFailed }
        return combined
    }

    func decrypt(_ data: Data, with key: SymmetricKey) throws -> String {
        let box = try AES.GCM.SealedBox(combined: data)
        let plain = try AES.GCM.open(box, using: key)
        guard let str = String(data: plain, encoding: .utf8) else { throw CryptoError.decodeFailed }
        return str
    }

    /// Sign a payload so the recipient can verify it really came from this identity.
    func sign(_ data: Data) throws -> Data {
        try signingPrivateKey.signature(for: data)
    }

    func verify(signature: Data, for data: Data, peerIdentityBase64: String) -> Bool {
        guard let idData = Data(base64Encoded: peerIdentityBase64), idData.count == 64 else { return false }
        let signingKeyData = idData.prefix(32)
        guard let signingKey = try? Curve25519.Signing.PublicKey(rawRepresentation: signingKeyData) else { return false }
        return signingKey.isValidSignature(signature, for: data)
    }

    enum CryptoError: Error { case invalidIdentity, sealFailed, decodeFailed }

    /// PANIC: destroy the identity itself so old keys can never decrypt anything again,
    /// then regenerate a brand new throwaway identity.
    func panicRegenerateIdentity() {
        KeychainHelper.wipeAll(service: service)
        let sk = Curve25519.Signing.PrivateKey()
        let ak = Curve25519.KeyAgreement.PrivateKey()
        KeychainHelper.save(sk.rawRepresentation, service: service, account: "signing")
        KeychainHelper.save(ak.rawRepresentation, service: service, account: "agreement")
        signingPrivateKey = sk
        agreementPrivateKey = ak
    }
}
