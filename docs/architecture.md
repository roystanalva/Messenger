# SecureChat — System Architecture

## High-Level Architecture

```
┌─────────────────────┐      ┌──────────────────────────────────────────────┐
│   Mobile Client     │      │                 Server                        │
│  (Android / iOS)    │      │                                              │
│                     │      │  ┌──────────┐  ┌──────────┐  ┌───────────┐  │
│  ┌───────────────┐  │      │  │  REST     │  │WebSocket │  │ Media     │  │
│  │ UI Layer      │  │HTTPS │  │  API      │  │ Server   │  │ Service   │  │
│  │ (Jetpack/     │◄─┼──────┼─►│ (Express) │  │ (ws)     │  │ (Multer+  │  │
│  │  SwiftUI)     │  │WS    │  │           │  │          │  │  S3)      │  │
│  └───────┬───────┘  │      │  └─────┬─────┘  └─────┬────┘  └─────┬─────┘  │
│          │          │      │        │              │              │        │
│  ┌───────┴───────┐  │      │  ┌─────┴──────────────┴──────────────┴─────┐  │
│  │ Signal Proto  │  │      │  │           Redis Pub/Sub                 │  │
│  │ (libsodium)   │  │      │  └───────────────────┬─────────────────────┘  │
│  └───────┬───────┘  │      │                      │                        │
│          │          │      │  ┌───────────────────┴─────────────────────┐  │
│  ┌───────┴───────┐  │      │  │          PostgreSQL                     │  │
│  │ Keystore      │  │      │  │ (Users, sessions, message metadata)    │  │
│  │ (Secure      │  │      │  └─────────────────────────────────────────┘  │
│  │  Enclave /   │  │      │                                              │
│  │  KeyStore)   │  │      │                                              │
│  └───────────────┘  │      └──────────────────────────────────────────────┘
└─────────────────────┘
```

## Key Flows

### Registration Flow
```
1. Client → POST /api/auth/request-otp { phoneHash }
2. Server → SMS gateway → OTP sent to phone
3. Client → POST /api/auth/verify-otp { phoneHash, otp, signedPreKey, identityKey }
4. Server stores: identity_key, signed_pre_key, one_time_pre_keys
5. Server returns: auth_token, user_id
6. Client stores identity keys in platform keystore
```

### Message Send Flow (E2EE)
```
1. Client encrypts plaintext with session key using Double Ratchet
2. Client → POST /api/messages/send { ciphertext, sender_id, recipient_id, message_id, ratchet_public_key }
3. Server stores encrypted message blob (no plaintext access)
4. Server pushes notification via WebSocket to recipient
5. Recipient receives ciphertext, decrypts locally
6. Recipient → POST /api/messages/ack { message_id, status: "delivered"|"read" }
```

### Media Upload Flow
```
1. Client generates random 256-bit file_key and 96-bit nonce
2. Client encrypts file with AES-256-GCM using file_key
3. Client sends encrypted file to /api/media/upload (multipart upload)
4. Server stores ciphertext in S3, returns media_id
5. Client encrypts file_key using chat session key
6. Client → POST /api/messages/send { type: "media", encrypted_file_key, media_id, ... }
7. Recipient decrypts file_key using session key, downloads ciphertext, decrypts locally
```

## Database Schema (Simplified)

### Users
| Column | Type | Notes |
|---|---|---|
| id | UUID | Primary key |
| phone_hash | TEXT | SHA-256(salt + phone) — single iteration |
| identity_key | TEXT | Curve25519 public key |
| signed_pre_key | TEXT | Signed pre-key bundle |
| one_time_pre_keys | JSONB | Array of pre-key bundles |
| profile_name | TEXT | Encrypted client-side |
| profile_picture | TEXT | Encrypted media reference |
| created_at | TIMESTAMP | |

### Messages
| Column | Type | Notes |
|---|---|---|
| id | UUID | Primary key |
| chat_id | UUID | FK to chats |
| sender_id | UUID | FK to users |
| ciphertext | TEXT | Encrypted message body |
| message_type | ENUM | text, image, video, voice, file, link |
| media_ref | TEXT | S3 key if media |
| ratchet_key | TEXT | Current ratchet public key |
| status | ENUM | sent, delivered, read |
| disappearing_timer | INT | Seconds; NULL = never |
| created_at | TIMESTAMP | |

### Chats
| Column | Type | Notes |
|---|---|---|
| id | UUID | Primary key |
| type | ENUM | direct, group |
| name | TEXT | Null for direct chats |
| encrypted_session | TEXT | Serialized ratchet state |
| created_at | TIMESTAMP | |

## Security Boundaries
- **Plaintext never touches the server**
- Media metadata (size, type) visible server-side; content is not
- Contact discovery uses salted hashes, not plain numbers
- WebSocket connections authenticated via JWT (short-lived, rotated every 15min)
- Rate limiting on OTP, message send, and media upload endpoints
