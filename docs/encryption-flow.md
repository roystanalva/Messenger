# SecureChat — Encryption Flow

## Protocol: Modified Signal Double Ratchet

### Key Exchange

#### Initial Key Exchange (Registration)
```
Client generates:
  IK    = Identity Key     (Curve25519 keypair, long-term)
  SPK   = Signed Pre-Key   (Curve25519 keypair, medium-term)
  OPKs  = One-Time Pre-Keys (Curve25519 keypairs x100, disposable)

Client signs SPK.pub with IK.priv:
  signature = Ed25519.sign(SPK.pub, IK.priv)

Client uploads to server:
  { IK.pub, SPK.pub, signature, OPKs[*].pub }
```

#### Session Establishment (First Message to New Contact)
```
Alice wants to send first message to Bob:

1. Alice fetches Bob's key bundle from server:
   { IK_Bob.pub, SPK_Bob.pub, signature, OPK_Bob.pub (if available) }

2. Alice verifies SPK signature:
   Ed25519.verify(SPK_Bob.pub, signature, IK_Bob.pub)

3. Alice generates ephemeral key:
   EK = Ephemeral Key (Curve25519 keypair)

4. Alice computes shared secrets:
   DH1 = X25519(IK_Alice.priv, SPK_Bob.pub)
   DH2 = X25519(EK.priv, IK_Bob.pub)
   DH3 = X25519(EK.priv, SPK_Bob.pub)
   DH4 = X25519(EK.priv, OPK_Bob.pub)   // if OPK consumed

5. Master Secret = HKDF(DH1 || DH2 || DH3 || [DH4])
   Salt = 32 bytes of zeros
   SK = HKDF(salt, master_secret, "SecureChat-Derived-Secret", 32)

6. Root Key (RK) = SK_0..31
   Chain Key (CK) = SK_32..63

7. Alice sends first message with:
   { IK_Alice.pub, EK.pub, OPK_Bob.pub (used), ciphertext }
```

### Message Encryption

#### Sending a Message (Ratchet Step)
```
Given current state: { RK, CK_send, DH_ratchet_keypair }

1. Generate message key:
   MK = HMAC-SHA256(CK_send, 0x01)
   next_CK_send = HMAC-SHA256(CK_send, 0x02)

2. Encrypt with AES-256-GCM:
   nonce = 12 random bytes
   associated_data = "SecureChat" || sender_id || recipient_id || message_counter
   ciphertext, auth_tag = AES-256-GCM.encrypt(plaintext, MK, nonce, associated_data)

3. Send:
   { ciphertext, nonce, associated_data, message_counter,
     DH_ratchet.pub (if ratchet advanced) }
```

#### Receiving a Message (Ratchet Step)
```
Given current state: { RK, CK_recv, DH_ratchet_keypair }

1. If received new DH_ratchet.pub:
   // Perform DH ratchet step
   shared_secret = X25519(DH_ratchet_priv, new_DH_pub)
   RK = HKDF(RK, shared_secret, "SecureChat-Ratchet", 32)
   CK_recv = HKDF(RK, 0x00, "SecureChat-Chain", 32)
   DH_ratchet_keypair = generate_new_keypair()

2. If we initiated the ratchet step:
   // Also update sending chain
   CK_send = HKDF(RK, 0x00, "SecureChat-Chain", 32)

3. Derive message key:
   MK = HMAC-SHA256(CK_recv, 0x01)
   next_CK_recv = HMAC-SHA256(CK_recv, 0x02)

4. Decrypt:
   plaintext = AES-256-GCM.decrypt(ciphertext, MK, nonce, associated_data)
```

### Media Encryption

#### File Encryption
```
1. Generate random file_key (256 bits) and file_nonce (96 bits)
2. Split file into 1MB chunks:
   For each chunk i:
     chunk_key = HKDF(file_key, i, "SecureChat-File-Chunk", 32)
     encrypted_chunk = AES-256-GCM.encrypt(chunk, chunk_key, file_nonce)
3. Compute file hash:
   file_hash = SHA-256(encrypted_chunks || file_key)
4. Encrypt file_key with current message key:
   encrypted_file_key = AES-256-GCM.encrypt(file_key, message_key)
5. Send:
   { encrypted_chunks, file_nonce, encrypted_file_key, file_hash,
     file_size, mime_type }
```

#### File Decryption
```
1. Decrypt file_key using message key:
   file_key = AES-256-GCM.decrypt(encrypted_file_key, message_key)
2. For each chunk i:
   chunk_key = HKDF(file_key, i, "SecureChat-File-Chunk", 32)
   chunk = AES-256-GCM.decrypt(encrypted_chunk, chunk_key, file_nonce)
3. Verify file_hash against reconstructed file
4. Assemble chunks and return plaintext
```

### Group Chat Encryption

```
1. Sender encrypts message with group session key (AES-256-GCM)
2. Group session key is encrypted individually for each group member
   using each member's current session key
3. All encrypted payloads sent to server
4. Server distributes to each member; each member decrypts only their copy
```

### Disappearing Messages

```
1. Sender includes disappearing_timer in message metadata
2. Recipient starts timer on read (client-side enforcement)
3. On timer expiry:
   - Client deletes decrypted message from local DB
   - Server deletes ciphertext after 48h garbage collection
4. Timers: 86400s (24h), 604800s (7d), 7776000s (90d)
```

### Identity Verification

```
Visual Verification (QR code):
  fingerprint = SHA-256(IK_Alice.pub || IK_Bob.pub)
  Display as QR code or 60-digit number
  User compares visually with contact in person
```

### Key Rotation

```
- DH ratchet: every message (or every sent message if sender-initiated)
- Signed pre-key: replaced weekly
- One-time pre-keys: replenished when count < 10
- Session resets entirely if ratchet desync detected (security number mismatch)
```
