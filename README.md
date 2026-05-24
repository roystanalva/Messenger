# SecureChat — End-to-End Encrypted Messenger

> **Company**: Klixa  
> **Status**: MVP — Phase 1 complete  
> **Platforms**: Android, iOS, Windows (desktop server)

SecureChat is a privacy-first messaging application that provides end-to-end encrypted text, media, and file sharing. Built with a Signal Protocol-style double ratchet, it ensures forward secrecy and future secrecy for all communications.

---

## Architecture Overview

```
┌─────────────────────┐       ┌──────────────────────────────────────────────┐
│   Mobile Client     │       │                 Server                        │
│  (Android / iOS)    │       │                                              │
│                     │       │  ┌──────────┐  ┌──────────┐  ┌───────────┐  │
│  Signal Protocol    │ HTTPS  │  │  REST     │  │WebSocket │  │ Media     │  │
│  (libsodium /       │◄──────┼─►│  API      │  │ Server   │  │ Service   │  │
│   CryptoKit)        │  WS    │  │ (Express) │  │ (ws)     │  │  (S3)     │  │
│                     │       │  └─────┬─────┘  └─────┬────┘  └─────┬─────┘  │
│  Platform Keystore  │       │        │              │              │        │
│  (Secure Enclave /  │       │  ┌─────┴──────────────┴──────────────┴─────┐  │
│   Android Keystore) │       │  │           Redis Pub/Sub                 │  │
│                     │       │  └───────────────────┬─────────────────────┘  │
└─────────────────────┘       │                      │                        │
                              │  ┌───────────────────┴─────────────────────┐  │
                              │  │          PostgreSQL                     │  │
                              │  │ (Users, sessions, message metadata)    │  │
                              │  └─────────────────────────────────────────┘  │
                              └──────────────────────────────────────────────┘
```

### Key Security Properties

| Property | Implementation |
|---|---|
| **Forward Secrecy** | Double Ratchet: each message derives a new key; compromised current key cannot decrypt past messages |
| **Future Secrecy** | DH ratchet step with each message; compromised keys cannot decrypt future messages |
| **Identity Binding** | Long-term identity keys signed with Ed25519; verified via QR code / 60-digit comparison |
| **Message Encryption** | AES-256-GCM per message with unique nonce |
| **Media Encryption** | Per-file AES-256-GCM key, encrypted with session key, file chunked in 1MB blocks |
| **Key Storage** | Android Keystore / iOS Secure Enclave — keys never leave hardware |
| **Contact Privacy** | Private set intersection protocol; server stores only salted SHA-256 of phone numbers |

---

## Tech Stack

| Layer | Technology |
|---|---|
| **Backend** | Node.js + Express, WebSocket (ws), PostgreSQL, Redis |
| **Android** | Kotlin, Jetpack (Fragments, RecyclerView, Material 3), Android Keystore |
| **iOS** | Swift, SwiftUI, CryptoKit, URLSession WebSocket, Keychain Services |
| **Encryption** | Curve25519 (ECDH), AES-256-GCM, HMAC-SHA256, HKDF |
| **Media Storage** | S3-compatible object storage (MinIO for dev) |
| **Auth** | Phone-based OTP (SMS), short-lived JWT (15min) + refresh tokens |

---

## Project Structure

```
securechat/
├── backend/                         # Node.js server
│   └── src/
│       ├── server.js                # Express + WebSocket entry point
│       ├── config/database.js       # PostgreSQL schema + Redis connection
│       ├── middleware/auth.js       # JWT auth, rate limiting
│       ├── routes/                  # REST API endpoints
│       │   ├── auth.js              # /register, /login, /refresh
│       │   ├── messages.js          # /send, /ack, /react, /search
│       │   ├── media.js             # /upload, /download
│       │   ├── contacts.js          # /sync, /block, /report
│       │   ├── groups.js            # Group CRUD, member management
│       │   └── status.js            # Story-like status posts
│       └── services/
│           ├── encryption.js        # Double Ratchet primitives
│           └── websocket.js         # Real-time messaging bridge
├── mobile/
│   ├── android/                     # Kotlin + Jetpack
│   │   └── app/src/main/java/com/securechat/android/
│   │       ├── crypto/              # Signal protocol port
│   │       ├── data/model/          # User, Message, Chat models
│   │       ├── data/repository/     # REST API client
│   │       ├── service/             # WebSocket service
│   │       └── ui/                  # Auth, Chats, Settings, Media screens
│   └── ios/                         # Swift + SwiftUI
│       └── SecureChat/
│           ├── Crypto/              # CryptoKit-based Signal protocol
│           ├── Models/              # Codable models
│           ├── Services/            # APIClient, WebSocketService
│           ├── ViewModels/          # MVVM view models
│           └── Views/               # SwiftUI screens
├── docs/
│   ├── features/prd.md              # Product requirements & user stories
│   ├── decisions/architecture-decisions.md  # ADR log
│   ├── architecture.md              # System architecture detail
│   ├── encryption-flow.md           # Full encryption protocol spec
│   ├── api-endpoints.md             # Complete API reference
│   └── metrics/success-metrics.md   # KPIs and measurement
├── designs/
│   └── ui-wireframes.md             # UI screen descriptions
├── build/
│   ├── build.bat                    # Windows build script
│   └── build.sh                     # Linux/macOS build script
└── README.md
```

---

## Build Instructions

### Prerequisites

- **Node.js** v20+ and npm
- **PostgreSQL** 15+ and **Redis** 7+
- **Android Studio** (for Android builds)
- **Xcode 15+** (for iOS builds)
- **pkg** (for Windows desktop .exe builds): `npm install -g pkg`

### Backend

```bash
cd backend
npm install
cp .env.example .env        # Edit with your credentials
npm run migrate              # Create database tables
npm start                    # Starts on port 3000
```

### Windows Desktop (.exe)

```bash
cd backend
npm install
npm install -g pkg
pkg src/server.js --targets node18-win-x64 --output ../build/SecureChat-Server.exe
```

The standalone `.exe` includes the Node.js runtime and all dependencies. Run it directly on any Windows machine:

```bash
SecureChat-Server.exe
```

### Android APK

Open `mobile/android/` in Android Studio:

```bash
cd mobile/android
./gradlew assembleDebug       # Debug APK at app/build/outputs/apk/debug/
./gradlew assembleRelease     # Release APK with signing
```

### iOS IPA

Open `mobile/ios/SecChat.xcodeproj` in Xcode:

```bash
cd mobile/ios
xcodebuild -scheme SecureChat -sdk iphoneos -configuration Release build
```

---

## API Quick Reference

| Endpoint | Method | Description |
|---|---|---|
| `/api/v1/auth/request-otp` | POST | Request SMS OTP |
| `/api/v1/auth/verify-otp` | POST | Verify OTP & register |
| `/api/v1/auth/refresh` | POST | Refresh JWT token |
| `/api/v1/messages/send` | POST | Send encrypted message |
| `/api/v1/messages/:chat_id` | GET | Get chat messages |
| `/api/v1/messages/ack` | POST | Acknowledge delivery/read |
| `/api/v1/media/upload` | POST | Upload encrypted media |
| `/api/v1/contacts/sync` | POST | Sync phone contacts |
| `/api/v1/groups` | POST | Create group |
| `/api/v1/status` | POST | Post status update |

Full details in [`docs/api-endpoints.md`](docs/api-endpoints.md).

---

## Security & Privacy

- **End-to-end encryption**: All messages, media, and files encrypted client-side; server stores only ciphertext
- **No plaintext access**: Server operators cannot read message content
- **Minimal metadata**: Phone numbers stored as salted hashes; contact discovery uses private set intersection
- **Disappearing messages**: Timers of 24h, 7d, or 90d; deletion enforced client-side with server garbage collection
- **App lock**: Optional PIN/biometric lock with configurable auto-lock timer
- **Privacy controls**: Granular settings for last seen, profile photo, and online status
- **GDPR compliant**: Data retention policies, export tools, and account deletion

---

## License

© 2026 Klixa. All rights reserved.

---

*Built with ❤️ by the Klixa team. Prioritizing your privacy, one message at a time.*
