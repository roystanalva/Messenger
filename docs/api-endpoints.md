# SecureChat — API Endpoints

**Base URL**: `https://api.securechat.io/v1`
**Auth**: Bearer JWT in `Authorization` header (except auth endpoints)
**Rate Limit**: 100 req/min per user; 5 OTP requests/hour per phone

---

## Authentication

### `POST /auth/request-otp`
Request OTP for registration or login.

```json
{
  "phone_hash": "sha256$salt$hash",
  "region": "US"
}
```

**Response** `200`:
```json
{
  "otp_id": "uuid",
  "expires_in": 60,
  "retry_after": 30
}
```

### `POST /auth/verify-otp`
Verify OTP and complete registration/login.

```json
{
  "otp_id": "uuid",
  "otp_code": "123456",
  "identity_key": "base64_encoded_public_key",
  "signed_pre_key": { "key": "base64", "signature": "base64" },
  "one_time_pre_keys": [{ "id": 1, "key": "base64" }]
}
```

**Response** `200`:
```json
{
  "token": "jwt_token",
  "user_id": "uuid",
  "refresh_token": "uuid"
}
```

### `POST /auth/refresh`
Refresh expired JWT.

```json
{ "refresh_token": "uuid" }
```

**Response** `200`:
```json
{ "token": "new_jwt_token" }
```

---

## User Profile

### `GET /profile`
Get own profile.

**Response** `200`:
```json
{
  "user_id": "uuid",
  "phone_hash": "string",
  "name": "encrypted_base64",
  "status": "encrypted_base64",
  "profile_picture": "media_id_or_null",
  "privacy_settings": {
    "last_seen": "everyone|contacts|nobody",
    "profile_photo": "everyone|contacts|nobody",
    "status": "everyone|contacts|nobody"
  },
  "created_at": "iso_timestamp"
}
```

### `PATCH /profile`
Update profile.

```json
{
  "name": "encrypted_base64",
  "status": "encrypted_base64",
  "privacy_settings": { "last_seen": "contacts" }
}
```

**Response** `200`: `{ "updated": true }`

### `GET /users/:id`
Get another user's public info (mutual contact required for some fields).

**Response** `200`:
```json
{
  "user_id": "uuid",
  "name": "encrypted_base64",
  "profile_picture": "media_id_or_null",
  "last_seen": "iso_timestamp_or_null"
}
```

---

## Keys

### `GET /keys/:user_id`
Get a user's key bundle for session establishment.

```json
{
  "identity_key": "base64",
  "signed_pre_key": { "key_id": 1, "key": "base64", "signature": "base64" },
  "one_time_pre_key": { "key_id": 5, "key": "base64" }
}
```

### `POST /keys/upload`
Upload new pre-key bundles (replenishment).

```json
{
  "signed_pre_key": { "key": "base64", "signature": "base64" },
  "one_time_pre_keys": [{ "id": 101, "key": "base64" }]
}
```

**Response** `200`: `{ "uploaded": true }`

---

## Chats

### `GET /chats`
List user's chats.

**Response** `200`:
```json
[
  {
    "chat_id": "uuid",
    "type": "direct|group",
    "name": "encrypted_or_null",
    "last_message": {
      "preview": "encrypted_truncated",
      "sender_id": "uuid",
      "timestamp": "iso_timestamp",
      "status": "sent|delivered|read"
    },
    "unread_count": 3,
    "updated_at": "iso_timestamp"
  }
]
```

### `POST /chats`
Create a new chat.

```json
{
  "type": "direct",
  "participant_ids": ["uuid"]
}
```

**Response** `201`:
```json
{ "chat_id": "uuid", "created_at": "iso_timestamp" }
```

### `DELETE /chats/:id`
Delete a chat (local for sender, metadata removed server-side).

**Response** `200`: `{ "deleted": true }`

---

## Messages

### `POST /messages/send`
Send an encrypted message.

```json
{
  "chat_id": "uuid",
  "ciphertext": "base64_encrypted_body",
  "message_type": "text|image|video|voice|file|link",
  "ratchet_key": "base64_or_null",
  "media_ref": "media_id_or_null",
  "encrypted_file_key": "base64_or_null",
  "reply_to_id": "uuid_or_null",
  "disappearing_timer": 86400
}
```

**Response** `201`:
```json
{
  "message_id": "uuid",
  "server_timestamp": "iso_timestamp"
}
```

### `GET /messages/:chat_id`
Get messages for a chat (paginated).

| Param | Type | Default |
|---|---|---|
| limit | int | 50 |
| before | iso_timestamp | now |

**Response** `200`:
```json
{
  "messages": [
    {
      "message_id": "uuid",
      "sender_id": "uuid",
      "ciphertext": "base64",
      "message_type": "text",
      "ratchet_key": "base64_or_null",
      "media_ref": "media_id_or_null",
      "encrypted_file_key": "base64_or_null",
      "reply_to_id": "uuid_or_null",
      "reactions": { "👍": ["user_id"] },
      "forwarded_from": "uuid_or_null",
      "status": "sent|delivered|read",
      "disappearing_timer": 86400,
      "created_at": "iso_timestamp"
    }
  ],
  "has_more": false
}
```

### `POST /messages/ack`
Acknowledge message delivery or read.

```json
{
  "message_id": "uuid",
  "status": "delivered|read"
}
```

**Response** `200`: `{ "acknowledged": true }`

### `GET /messages/:chat_id/search?q=encrypted_query`
Search messages within a chat. Query is hashed server-side; client matches locally after decryption.

**Response** `200`:
```json
{
  "results": ["message_id", "message_id"],
  "total": 2
}
```

---

## Media

### `POST /media/upload`
Upload encrypted media file.

**Headers**: `Content-Type: multipart/form-data`

**Body**: `file` (binary, encrypted ciphertext)

**Response** `201`:
```json
{
  "media_id": "uuid",
  "url": "https://cdn.securechat.io/media/uuid.enc",
  "size": 1048576,
  "mime_type": "image/jpeg"
}
```

### `GET /media/:id`
Download encrypted media.

**Response** `200`: Binary ciphertext stream (Content-Type: `application/octet-stream`)

---

## Groups

### `POST /groups`
Create a group chat.

```json
{
  "name": "encrypted_base64",
  "participant_ids": ["uuid", "uuid"],
  "icon": "media_id_or_null"
}
```

**Response** `201`:
```json
{ "group_id": "uuid", "created_at": "iso_timestamp" }
```

### `POST /groups/:id/members`
Add members (admin only).

```json
{ "participant_ids": ["uuid"] }
```

**Response** `200`: `{ "added": ["uuid"] }`

### `DELETE /groups/:id/members/:user_id`
Remove member (admin only).

**Response** `200`: `{ "removed": true }`

### `PATCH /groups/:id`
Update group info (admin only).

```json
{
  "name": "encrypted_base64",
  "icon": "media_id_or_null"
}
```

**Response** `200`: `{ "updated": true }`

### `POST /groups/:id/leave`
Leave a group.

**Response** `200`: `{ "left": true }`

---

## Contacts

### `POST /contacts/sync`
Sync contact hashes for discovery.

```json
{
  "contact_hashes": ["sha256_hash1", "sha256_hash2"]
}
```

**Response** `200`:
```json
{
  "registered_contacts": [
    { "user_id": "uuid", "phone_hash_partial": "first_4_chars" }
  ]
}
```

### `POST /contacts/block`
Block a user.

```json
{ "user_id": "uuid" }
```

**Response** `200`: `{ "blocked": true }`

### `DELETE /contacts/block/:user_id`
Unblock a user.

**Response** `200`: `{ "unblocked": true }`

### `POST /contacts/report`
Report a user.

```json
{ "user_id": "uuid", "reason": "spam|abuse|other" }
```

**Response** `200`: `{ "reported": true }`

---

## Status / Stories

### `POST /status`
Post a status update.

```json
{
  "media_ref": "media_id",
  "caption": "encrypted_base64_or_null",
  "type": "image|video|text",
  "expires_in": 86400
}
```

**Response** `201`:
```json
{ "status_id": "uuid", "expires_at": "iso_timestamp" }
```

### `GET /status`
Get contacts' status updates.

**Response** `200`:
```json
[
  {
    "user_id": "uuid",
    "statuses": [
      {
        "status_id": "uuid",
        "media_ref": "media_id",
        "caption": "encrypted_base64",
        "type": "image",
        "created_at": "iso_timestamp",
        "expires_at": "iso_timestamp",
        "viewed": false
      }
    ]
  }
]
```

---

## WebSocket Events

**Connect**: `wss://ws.securechat.io/v1?token=jwt`

| Event | Direction | Payload |
|---|---|---|
| `message.new` | Server→Client | `{ message_id, chat_id, sender_id, ciphertext, ... }` |
| `message.ack` | Server→Client | `{ message_id, user_id, status }` |
| `message.reaction` | Bidirectional | `{ message_id, user_id, emoji, action: "add"\|"remove" }` |
| `typing.start` | Bidirectional | `{ chat_id, user_id }` |
| `typing.stop` | Bidirectional | `{ chat_id, user_id }` |
| `presence.online` | Server→Client | `{ user_id }` |
| `presence.offline` | Server→Client | `{ user_id, last_seen }` |
| `notification` | Server→Client | `{ type, title, body, data }` |

---

## Error Responses

All errors follow this format:

```json
{
  "error": {
    "code": "OTP_EXPIRED",
    "message": "The OTP has expired. Request a new one.",
    "status": 401
  }
}
```

| HTTP Status | Code | Meaning |
|---|---|---|
| 400 | `INVALID_INPUT` | Validation failure |
| 401 | `OTP_EXPIRED` | OTP timed out |
| 401 | `INVALID_OTP` | Wrong OTP |
| 401 | `TOKEN_EXPIRED` | JWT expired |
| 403 | `BLOCKED` | Sender blocked by recipient |
| 404 | `NOT_FOUND` | Resource not found |
| 409 | `KEY_CONSUMED` | One-time pre-key already used |
| 429 | `RATE_LIMITED` | Too many requests |
| 500 | `INTERNAL_ERROR` | Server error |
