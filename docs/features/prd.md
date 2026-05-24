# SecureChat — Product Requirements Document

## Problem Statement
Existing messaging apps store message content on servers, leaving users vulnerable to data breaches, government surveillance, and corporate data mining. Users need a private, secure messaging platform that provides end-to-end encryption while maintaining a seamless, modern chat experience.

## Success Metrics
- **Reach**: 100k MAU within 6 months of launch
- **Impact**: 99% of messages delivered within 500ms
- **Confidence**: High — proven Signal Protocol adoption in WhatsApp/Telegram
- **Effort**: 4 months to MVP (3 engineers, 1 designer)

## MVP Scope

### Phase 1 — Core Messaging
- Phone-number OTP registration
- 1:1 text messaging with E2EE
- Message status indicators (sent, delivered, read)
- Push notifications

### Phase 2 — Media & Groups
- Image/video/file sharing with E2EE
- Group chats (up to 256 members) with admin roles
- Voice messages

### Phase 3 — Discovery & Polish
- Contact sync and discovery
- Message reactions
- Disappearing messages
- Status/stories

## User Stories

### Authentication
| ID | Story | Acceptance Criteria |
|---|---|---|
| AUTH-1 | As a new user, I want to register with my phone number so I can create an account. | OTP sent via SMS; verified within 60s; profile creation optional. |
| AUTH-2 | As a returning user, I want to log in with my phone number to access my chats. | OTP re-verification; restore existing session from encrypted backup. |
| AUTH-3 | As a user, I want to set a profile name, photo, and status message. | Editable from Settings; photo compressed server-side; max 140 chars for status. |

### Messaging
| ID | Story | Acceptance Criteria |
|---|---|---|
| MSG-1 | As a user, I want to send a text message to another user and know when it's delivered and read. | Message encrypted client-side; server stores only ciphertext; double-check marks for delivered, blue for read. |
| MSG-2 | As a user, I want to send images with preview before sending. | Gallery picker; preview shown; compression applied; encrypted before upload. |
| MSG-3 | As a user, I want to send video files with compression options. | Videos compressed to 720p default; encrypted before upload; max 64MB per file. |
| MSG-4 | As a user, I want to record and send voice messages. | In-chat recorder; max 2 minutes; encrypted before upload; playback in chat. |
| MSG-5 | As a user, I want to send files (PDF, DOC, etc.). | Max 100MB; encrypted before upload; tap to download; preview for supported types. |
| MSG-6 | As a user, I want to send links and see a rich preview. | URL detection; server fetches OG metadata; preview shows title, description, image; no auto-open. |
| MSG-7 | As a user, I want messages to disappear after a set time. | Options: 24h, 7d, 90d; timer starts after message is read; both parties shown timer indicator. |

### Groups
| ID | Story | Acceptance Criteria |
|---|---|---|
| GRP-1 | As a user, I want to create a group chat with multiple participants. | Max 256 members; creator is admin; group name and icon required. |
| GRP-2 | As an admin, I want to add/remove members and promote other admins. | Only admins can modify group; member list shows roles. |
| GRP-3 | As a user, I want to leave a group I no longer wish to be in. | Group removed from chat list; other members notified. |

### Security
| ID | Story | Acceptance Criteria |
|---|---|---|
| SEC-1 | As a user, I want all my messages encrypted end-to-end so only the recipient can read them. | Signal Protocol Double Ratchet; Curve25519 key exchange; AES-256-GCM per message; keys stored in platform keystore. |
| SEC-2 | As a user, I want to verify my contact's identity. | QR code or 60-digit number comparison; visual security indicator. |
| SEC-3 | As a user, I want to lock the app with a passcode or biometric. | Optional PIN/biometric lock; configurable auto-lock timer. |

### Privacy
| ID | Story | Acceptance Criteria |
|---|---|---|
| PRIV-1 | As a user, I want to control who can see my "last seen" and profile photo. | Options: Everyone, My Contacts, Nobody. |
| PRIV-2 | As a user, I want to block another user. | Blocked users cannot send messages or see profile; optional report. |

## Future Iterations
- Voice/video calling (WebRTC + E2EE)
- Multi-device support
- Channels/broadcast lists
- Custom themes and stickers
- Payments integration
