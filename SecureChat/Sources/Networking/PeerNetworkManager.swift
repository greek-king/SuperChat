import Foundation
import Network
import Combine

/// Handles all networking. There is no backend of ours anywhere in this file.
///
/// - On the same Wi-Fi/LAN: peers find each other automatically via Bonjour
///   (NWListener advertises a service, NWBrowser finds it). This is fully
///   serverless and works the moment two phones are on the same network.
///
/// - Across the internet: NAT usually means two phones can't reach each
///   other directly by IP. This app does NOT run a relay/signaling server
///   for you. Practical serverless options, in order of reliability:
///     1. Both users are reachable on a public IP/forwarded port -> enter
///        that ip:port manually (QR code can carry it, see IdentityPayload).
///     2. Use a public, stateless STUN server (e.g. Google's) purely for
///        NAT hole-punching. STUN servers never see your traffic or keys,
///        only help both phones learn their public IP/port, so this does
///        not reintroduce a "backend" for your app.
/// This class exposes `connect(to:)` which tries LAN discovery first, then
/// falls back to a direct endpoint if one was supplied.
final class PeerNetworkManager: ObservableObject {
    static let shared = PeerNetworkManager()

    private let serviceType = "_securechat._tcp"
    private var listener: NWListener?
    private var browser: NWBrowser?
    private var activeConnections: [String: NWConnection] = [:] // keyed by deviceId

    @Published var discoveredOnLAN: [String: NWEndpoint] = [:] // serviceName -> endpoint
    @Published var connectionStatus: [String: String] = [:]    // deviceId -> status text

    var onMessageReceived: ((_ fromDeviceId: String, _ rawData: Data) -> Void)?

    // MARK: Advertise this device on the LAN so others can find it.
    func startListening(deviceId: String) {
        guard listener == nil else { return }
        let params = NWParameters.tcp
        params.includePeerToPeer = true
        guard let l = try? NWListener(using: params) else { return }
        l.service = NWListener.Service(name: deviceId, type: serviceType)
        l.newConnectionHandler = { [weak self] conn in
            self?.accept(conn)
        }
        l.start(queue: .main)
        listener = l
    }

    private func accept(_ connection: NWConnection) {
        connection.stateUpdateHandler = { [weak self] state in
            if case .ready = state { self?.receiveLoop(on: connection, deviceId: nil) }
        }
        connection.start(queue: .main)
    }

    // MARK: Discover other SecureChat users currently on the same LAN.
    func startBrowsing() {
        guard browser == nil else { return }
        let params = NWParameters.tcp
        params.includePeerToPeer = true
        let b = NWBrowser(for: .bonjour(type: serviceType, domain: nil), using: params)
        b.browseResultsChangedHandler = { [weak self] results, _ in
            var found: [String: NWEndpoint] = [:]
            for r in results {
                if case let .service(name, _, _, _) = r.endpoint {
                    found[name] = r.endpoint
                }
            }
            DispatchQueue.main.async { self?.discoveredOnLAN = found }
        }
        b.start(queue: .main)
        browser = b
    }

    // MARK: Connect to a specific contact.
    /// Tries LAN discovery by service name first; if `fallbackHostPort`
    /// ("ip:port") is provided and LAN discovery fails, dials that directly.
    func connect(deviceId: String, lanServiceName: String, fallbackHostPort: String?) {
        if let endpoint = discoveredOnLAN[lanServiceName] {
            dial(endpoint: endpoint, deviceId: deviceId)
            return
        }
        guard let hostPort = fallbackHostPort else {
            connectionStatus[deviceId] = "Peer not found on LAN and no known address."
            return
        }
        let parts = hostPort.split(separator: ":")
        guard parts.count == 2, let port = UInt16(parts[1]) else {
            connectionStatus[deviceId] = "Invalid stored address."
            return
        }
        let endpoint = NWEndpoint.hostPort(host: .init(String(parts[0])), port: .init(integerLiteral: port))
        dial(endpoint: endpoint, deviceId: deviceId)
    }

    private func dial(endpoint: NWEndpoint, deviceId: String) {
        let params = NWParameters.tcp
        params.includePeerToPeer = true
        let conn = NWConnection(to: endpoint, using: params)
        conn.stateUpdateHandler = { [weak self] state in
            switch state {
            case .ready:
                self?.connectionStatus[deviceId] = "Connected"
                self?.activeConnections[deviceId] = conn
                self?.receiveLoop(on: conn, deviceId: deviceId)
            case .failed(let err):
                self?.connectionStatus[deviceId] = "Failed: \(err.localizedDescription)"
            case .waiting(let err):
                self?.connectionStatus[deviceId] = "Waiting: \(err.localizedDescription)"
            default: break
            }
        }
        conn.start(queue: .main)
    }

    private func receiveLoop(on connection: NWConnection, deviceId: String?) {
        connection.receiveMessage { [weak self] data, _, isComplete, error in
            if let data = data, !data.isEmpty {
                // First 36 bytes of the frame are the sender's deviceId (UUID string, padded).
                if data.count > 36 {
                    let idData = data.prefix(36)
                    let payload = data.suffix(from: 36)
                    if let senderId = String(data: idData, encoding: .utf8)?.trimmingCharacters(in: .whitespaces) {
                        self?.onMessageReceived?(senderId, Data(payload))
                    }
                }
            }
            if error == nil {
                self?.receiveLoop(on: connection, deviceId: deviceId)
            }
        }
    }

    /// Send already-encrypted bytes to a contact we're connected to.
    func send(to deviceId: String, myDeviceId: String, payload: Data) {
        guard let conn = activeConnections[deviceId] else {
            connectionStatus[deviceId] = "Not connected."
            return
        }
        var idBytes = Data((myDeviceId + String(repeating: " ", count: max(0, 36 - myDeviceId.count))).utf8.prefix(36))
        while idBytes.count < 36 { idBytes.append(0x20) }
        let frame = idBytes + payload
        conn.send(content: frame, completion: .contentProcessed { _ in })
    }

    /// PANIC: tear down all sockets immediately.
    func panicTeardown() {
        listener?.cancel(); listener = nil
        browser?.cancel(); browser = nil
        activeConnections.values.forEach { $0.cancel() }
        activeConnections.removeAll()
        discoveredOnLAN.removeAll()
        connectionStatus.removeAll()
    }
}
