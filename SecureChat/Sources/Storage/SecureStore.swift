import Foundation
import CryptoKit

/// Everything persisted on disk (contacts, message history) is encrypted
/// with a key that lives only in the Keychain. There is no server, no
/// iCloud sync, no analytics — this is the entire persistence layer.
final class SecureStore: ObservableObject {
    static let shared = SecureStore()

    @Published private(set) var contacts: [Contact] = []
    @Published private(set) var messages: [ChatMessage] = []

    private let storageKeyService = "com.securechat.storagekey"
    private let fileURL: URL
    private var storageKey: SymmetricKey

    private init() {
        let docs = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        try? FileManager.default.createDirectory(at: docs, withIntermediateDirectories: true)
        fileURL = docs.appendingPathComponent("securechat.store")

        if let keyData = KeychainHelper.load(service: storageKeyService, account: "key") {
            storageKey = SymmetricKey(data: keyData)
        } else {
            let key = SymmetricKey(size: .bits256)
            KeychainHelper.save(key.withUnsafeBytes { Data($0) }, service: storageKeyService, account: "key")
            storageKey = key
        }
        load()
    }

    private struct Payload: Codable {
        var contacts: [Contact]
        var messages: [ChatMessage]
    }

    private func load() {
        guard let encrypted = try? Data(contentsOf: fileURL) else { return }
        guard let box = try? AES.GCM.SealedBox(combined: encrypted),
              let plain = try? AES.GCM.open(box, using: storageKey),
              let payload = try? JSONDecoder().decode(Payload.self, from: plain) else { return }
        contacts = payload.contacts
        messages = payload.messages
    }

    private func persist() {
        let payload = Payload(contacts: contacts, messages: messages)
        guard let plain = try? JSONEncoder().encode(payload),
              let sealed = try? AES.GCM.seal(plain, using: storageKey),
              let combined = sealed.combined else { return }
        try? combined.write(to: fileURL, options: .completeFileProtection)
    }

    func addContact(_ contact: Contact) {
        guard !contacts.contains(where: { $0.deviceId == contact.deviceId }) else { return }
        contacts.append(contact)
        persist()
    }

    func updateEndpoint(for deviceId: String, endpoint: String) {
        guard let idx = contacts.firstIndex(where: { $0.deviceId == deviceId }) else { return }
        contacts[idx].lastKnownEndpoint = endpoint
        persist()
    }

    func append(_ message: ChatMessage) {
        messages.append(message)
        persist()
    }

    func messages(for contactId: String) -> [ChatMessage] {
        messages.filter { $0.contactId == contactId }.sorted { $0.timestamp < $1.timestamp }
    }

    /// PANIC WIPE. Called by the panic button. Irreversible.
    /// Deletes: encrypted store file, the storage key, all identity keys,
    /// and everything in memory. After this call the app behaves like a
    /// fresh install — old contacts can no longer decrypt anything sent
    /// to this device even if they had a copy of the ciphertext.
    func panicWipe() {
        contacts = []
        messages = []
        try? FileManager.default.removeItem(at: fileURL)
        KeychainHelper.wipeAll(service: storageKeyService)
        CryptoManager.shared.panicRegenerateIdentity()
        // Regenerate a fresh storage key too.
        let key = SymmetricKey(size: .bits256)
        KeychainHelper.save(key.withUnsafeBytes { Data($0) }, service: storageKeyService, account: "key")
        storageKey = key
        // Best-effort: clear any URL/app caches too.
        URLCache.shared.removeAllCachedResponses()
        if let bundleId = Bundle.main.bundleIdentifier {
            UserDefaults.standard.removePersistentDomain(forName: bundleId)
        }
    }
}
