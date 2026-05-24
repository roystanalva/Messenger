import Foundation
import CryptoKit
import Security

struct SignalProtocol {

    static func generateIdentityKeyPair() -> (privateKey: P256.KeyAgreement.PrivateKey, publicKey: P256.KeyAgreement.PublicKey) {
        let privateKey = P256.KeyAgreement.PrivateKey()
        return (privateKey, privateKey.publicKey)
    }

    static func computeSharedSecret(privateKey: P256.KeyAgreement.PrivateKey, publicKey: P256.KeyAgreement.PublicKey) -> SharedSecret {
        try! privateKey.sharedSecretFromKeyAgreement(with: publicKey)
    }

    static func deriveSymmetricKey(sharedSecret: SharedSecret, salt: Data, info: Data) -> SymmetricKey {
        sharedSecret.hkdfDerivedSymmetricKey(
            using: SHA256.self,
            salt: salt,
            sharedInfo: info,
            outputByteCount: 32
        )
    }

    static func deriveMessageKey(chainKey: SymmetricKey) -> (messageKey: SymmetricKey, nextChainKey: SymmetricKey) {
        let messageKeyData = Data(HMAC<SHA256>.authenticationCode(
            for: Data([0x00]),
            using: chainKey
        ))
        let nextChainKeyData = Data(HMAC<SHA256>.authenticationCode(
            for: Data([0x01]),
            using: chainKey
        ))
        return (SymmetricKey(data: messageKeyData), SymmetricKey(data: nextChainKeyData))
    }

    static func encryptAesGcm(plaintext: Data, key: SymmetricKey) throws -> (ciphertext: Data, nonce: Data) {
        let sealedBox = try AES.GCM.seal(plaintext, using: key)
        return (sealedBox.ciphertext + sealedBox.tag, sealedBox.nonce.data)
    }

    static func decryptAesGcm(ciphertext: Data, key: SymmetricKey, nonce: Data) throws -> Data {
        let tag = ciphertext.suffix(16)
        let encrypted = ciphertext.prefix(ciphertext.count - 16)
        let box = try AES.GCM.SealedBox(nonce: AES.GCM.Nonce(data: nonce), ciphertext: encrypted, tag: tag)
        return try AES.GCM.open(box, using: key)
    }

    static func generateFileKey() -> SymmetricKey {
        SymmetricKey(size: .bits256)
    }

    static func encryptFileChunk(chunk: Data, fileKey: SymmetricKey, chunkIndex: Int, nonce: Data) throws -> Data {
        let chunkKeyData = Data(HMAC<SHA256>.authenticationCode(
            for: withUnsafeBytes(of: chunkIndex) { Data($0) },
            using: fileKey
        ))
        let chunkKey = SymmetricKey(data: chunkKeyData)
        let box = try AES.GCM.seal(chunk, using: chunkKey, nonce: AES.GCM.Nonce(data: nonce))
        return box.ciphertext + box.tag
    }

    static func decryptFileChunk(encryptedChunk: Data, fileKey: SymmetricKey, chunkIndex: Int, nonce: Data) throws -> Data {
        let chunkKeyData = Data(HMAC<SHA256>.authenticationCode(
            for: withUnsafeBytes(of: chunkIndex) { Data($0) },
            using: fileKey
        ))
        let chunkKey = SymmetricKey(data: chunkKeyData)
        let tag = encryptedChunk.suffix(16)
        let encrypted = encryptedChunk.prefix(encryptedChunk.count - 16)
        let box = try AES.GCM.SealedBox(nonce: AES.GCM.Nonce(data: nonce), ciphertext: encrypted, tag: tag)
        return try AES.GCM.open(box, using: chunkKey)
    }

    static func storeKeyInSecureEnclave(key: P256.KeyAgreement.PrivateKey, tag: String) -> Bool {
        guard let access = SecAccessControlCreateWithFlags(
            nil,
            kSecAttrAccessibleWhenUnlockedThisDeviceOnly,
            .privateKeyUsage,
            nil
        ) else { return false }

        do {
            let rawKey = try key.rawRepresentation
            let query: [String: Any] = [
                kSecClass as String: kSecClassKey,
                kSecAttrKeyType as String: kSecAttrKeyTypeECSECPrimeRandom,
                kSecAttrKeyClass as String: kSecAttrKeyClassPrivate,
                kSecAttrApplicationTag as String: tag.data(using: .utf8)!,
                kSecValueData as String: rawKey,
                kSecAttrAccessControl as String: access,
            ]
            SecItemDelete(query as CFDictionary)
            let status = SecItemAdd(query as CFDictionary, nil)
            return status == errSecSuccess
        } catch {
            return false
        }
    }
}
