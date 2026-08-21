import Foundation

/// What gets embedded in / read from a QR code.
struct IdentityPayload: Codable {
    let displayName: String
    let identityKeyBase64: String   // signing(32) + agreement(32) public keys
    let deviceId: String            // random UUID for this install
    let lanServiceName: String      // Bonjour name for same-network discovery
    let preferredEndpoint: String?  // "ip:port" if the user has a public/forwarded address
}

struct Contact: Identifiable, Codable, Equatable {
    var id: String { deviceId }
    let displayName: String
    let identityKeyBase64: String
    let deviceId: String
    let lanServiceName: String
    var lastKnownEndpoint: String?
    var addedAt: Date = Date()
}

enum MessageDirection: String, Codable { case sent, received }

struct ChatMessage: Identifiable, Codable, Equatable {
    let id: UUID
    let contactId: String
    let direction: MessageDirection
    let text: String
    let timestamp: Date

    init(id: UUID = UUID(), contactId: String, direction: MessageDirection, text: String, timestamp: Date = Date()) {
        self.id = id
        self.contactId = contactId
        self.direction = direction
        self.text = text
        self.timestamp = timestamp
    }
}
