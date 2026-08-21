# SecureChat (iOS) — serverless, E2E-encrypted, QR-based

A Signal-inspired messenger with **no backend of any kind**. Identity, contact
discovery, and message delivery are all peer-to-peer.

> ⚠️ This project was generated as a starting point / scaffold. It has **not**
> been compiled or run — you'll need Xcode on a Mac to build it, iron out any
> compile errors, and test it on a real device (Network.framework / Bonjour /
> camera don't work in the Simulator the same way as on-device). Treat this as
> a solid architectural skeleton, not a finished, audited security product.

## What's actually in here

| Feature | How it works |
|---|---|
| Identity | Curve25519 keypair generated on first launch, stored only in the iOS Keychain (`CryptoManager.swift`) |
| Adding a contact | Your public key + device id + LAN service name (+ optional public ip:port) are encoded into a QR code (`MyQRView.swift`). The other person scans it (`ScanView.swift`, `QRScannerView.swift`) |
| Transport (same Wi-Fi) | Bonjour service advertise/discover + direct TCP socket via `Network.framework` — genuinely zero-server (`PeerNetworkManager.swift`) |
| Transport (internet) | See "The NAT problem" below |
| Encryption | X25519 key agreement -> HKDF -> AES-256-GCM per message. Messages are encrypted before they ever touch the socket |
| Storage | All contacts/messages are encrypted at rest with a key that never leaves Keychain (`SecureStore.swift`) |
| Panic button | Wipes the encrypted store file, regenerates a brand-new identity (so old ciphertext becomes permanently undecryptable even to you), wipes Keychain, tears down all sockets (`SettingsView.swift` + `panicWipe()`) |
| UI | Dark, monospaced, neon-green "terminal" theme (`Theme.swift`) |

## The NAT problem — please read this

Two phones on different cellular/home networks almost never have a direct
route to each other; that's what NAT is. Every P2P app that reaches across
the open internet (Signal calls, FaceTime, WhatsApp, even BitTorrent) solves
this with *some* external help for the initial handshake — this is a fact of
how the internet is built, not a design shortcut.

This project does **not** run a server for you. Your real options, cleanest first:

1. **Same Wi-Fi** — works right now, zero setup, truly serverless.
2. **Public IP / port-forwarded peer** — put `ip:port` in the "Public Addr"
   field on the QR screen; the other side dials it directly. No third party
   involved at all.
3. **STUN-assisted hole punching for internet use** — add a call to a public,
   stateless STUN server (e.g. one of Google's `stun.l.google.com` endpoints)
   to learn each side's public-facing address, then attempt direct UDP hole
   punching. STUN servers never see your messages or keys, only routing
   info, so this doesn't reintroduce a message-passing backend. This isn't
   implemented yet in `PeerNetworkManager` — it's the natural next step if
   you want reliable across-network connections.

Don't build a message-relay server "just to make it work" — that quietly
turns this back into a normal client-server app and defeats the point.

## Building it

```bash
brew install xcodegen
cd SecureChat
xcodegen generate
open SecureChat.xcodeproj
```

Then in Xcode: pick your Team under Signing & Capabilities, plug in an iPhone
(camera + local networking need a real device), Build & Run.

To produce a distributable `.ipa`: Product → Archive → Distribute App.

## Building the .ipa via GitHub Actions (since you're pushing to GitHub)

Add `.github/workflows/build.yml` (included) — it runs `xcodegen generate`
and `xcodebuild archive` on a `macos-latest` runner. You'll still need to
provide your own signing certificate/provisioning profile as repo secrets
for a distributable build; unsigned builds can only run on Simulator.

## Honest limitations to fix before relying on this for anything real

- No forward secrecy / ratcheting (Signal's actual killer feature) — this
  does a single static X25519 agreement per contact pair. Adding a Double
  Ratchet (or using swift-crypto + a library like libsignal) is the natural
  upgrade.
- No verification UI for "safety numbers" (comparing key fingerprints
  out-of-band to detect a swapped QR/MITM).
- No message queuing — if a peer is offline, the send currently just fails;
  a real version needs local retry / an outbox.
- Not security-audited. Don't ship this as-is for anyone with real threat
  exposure.
