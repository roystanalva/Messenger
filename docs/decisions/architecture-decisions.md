# Architecture Decision Records

## ADR-001: End-to-End Encryption Protocol

**Status**: Accepted
**Date**: 2026-05-24

**Context**: Need a proven E2EE protocol that provides forward secrecy and future secrecy.

**Decision**: Implement the Signal Protocol double ratchet algorithm using Curve25519 for key exchange, AES-256-GCM for message encryption, and HMAC-SHA256 for authentication.

**Consequences**:
- Each chat session has a unique ratchet state
- Compromised keys do not expose past messages (forward secrecy)
- Compromised keys do not expose future messages if new ratchet step occurs (future secrecy)
- Increased CPU usage on mobile devices

---

## ADR-002: Server Architecture

**Status**: Accepted
**Date**: 2026-05-24

**Context**: Need to handle real-time messaging, media uploads, and user management.

**Decision**: Node.js + Express for REST APIs, WebSocket (via `ws` library) for real-time messaging, PostgreSQL for persistent storage, Redis for session cache and pub/sub.

**Consequences**:
- Horizontal scaling via Redis pub/sub across WebSocket servers
- Stateless REST allows easy load balancing
- Media stored in S3-compatible object storage

---

## ADR-003: Key Storage on Mobile

**Status**: Accepted
**Date**: 2026-05-24

**Context**: Private keys must never be extracted.

**Decision**:
- Android: Android Keystore (hardware-backed when available)
- iOS: Secure Enclave via Keychain Services (kSecAttrTokenID as kSecAttrTokenIDSecureEnclave)

**Consequences**:
- Keys cannot be exported; backups require encrypted key bundle
- Device migration requires secure key transfer mechanism

---

## ADR-004: Disappearing Messages Timer

**Status**: Accepted
**Date**: 2026-05-24

**Context**: Need reliable timer enforcement.

**Decision**: Timer starts on recipient's device when message is marked as read. Server stores the encrypted message body, but deletion is enforced client-side with server-side deletion within 48h of expiry.

**Consequences**:
- Cannot guarantee deletion if recipient modifies client
- Server-side deletion is best-effort garbage collection

---

## ADR-005: Phone Number as Identifier

**Status**: Accepted
**Date**: 2026-05-24

**Context**: Need simple user discovery while maintaining privacy.

**Decision**: Phone number is the primary identifier. Server stores only a salted hash of the phone number for lookups. Full number is never stored in plaintext. Contact discovery uses private set intersection (PSI) protocol.

**Consequences**:
- Users cannot have multiple accounts per number
- PSI reduces but doesn't eliminate metadata leakage
- Phone change requires account migration flow

---

## ADR-006: Media Encryption

**Status**: Accepted
**Date**: 2026-05-24

**Context**: Media files must be encrypted end-to-end but can be large.

**Decision**: Files encrypted with AES-256-GCM using a per-file random key. The key is encrypted with the chat's session key and sent alongside the message encrypted body. Files are chunked (1MB blocks) for streaming.

**Consequences**:
- Server stores only ciphertext
- Thumbnail generation must happen on the sending device
- Streaming requires client-side decryption of chunks
- Initial decryption latency: ~100ms per file
