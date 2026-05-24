package com.securechat.android.crypto

import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import java.security.*
import java.security.spec.ECGenParameterSpec
import javax.crypto.Cipher
import javax.crypto.KeyAgreement
import javax.crypto.Mac
import javax.crypto.spec.GCMParameterSpec
import javax.crypto.spec.SecretKeySpec

object SignalProtocol {
    private const val ANDROID_KEYSTORE = "AndroidKeyStore"
    private const val KEY_SIZE = 256
    private const val GCM_TAG_LENGTH = 128
    private const val GCM_IV_LENGTH = 12

    fun generateIdentityKeyPair(userId: String): KeyPair {
        val spec = KeyGenParameterSpec.Builder(
            "${userId}_identity",
            KeyProperties.PURPOSE_SIGN or 4
        )
            .setAlgorithmParameterSpec(ECGenParameterSpec("secp256r1"))
            .setDigests(KeyProperties.DIGEST_SHA256)
            .setKeySize(KEY_SIZE)
            .build()

        val kg = KeyPairGenerator.getInstance(KeyProperties.KEY_ALGORITHM_EC, ANDROID_KEYSTORE)
        kg.initialize(spec)
        return kg.generateKeyPair()
    }

    fun computeSharedSecret(privateKey: PrivateKey, publicKey: PublicKey): ByteArray {
        val keyAgreement = KeyAgreement.getInstance("ECDH")
        keyAgreement.init(privateKey)
        keyAgreement.doPhase(publicKey, true)
        return keyAgreement.generateSecret()
    }

    fun deriveKey(sharedSecret: ByteArray, salt: ByteArray, info: String): ByteArray {
        val mac = Mac.getInstance("HmacSHA256")
        val prk = if (salt.isNotEmpty()) {
            mac.init(SecretKeySpec(salt, "HmacSHA256"))
        } else {
            mac.init(SecretKeySpec(ByteArray(32), "HmacSHA256"))
        }
        val pseudoRandomKey = mac.doFinal(sharedSecret)
        return hkdfExpand(pseudoRandomKey, info.toByteArray(), 32)
    }

    private fun hkdfExpand(prk: ByteArray, info: ByteArray, length: Int): ByteArray {
        val mac = Mac.getInstance("HmacSHA256")
        mac.init(SecretKeySpec(prk, "HmacSHA256"))
        var t = ByteArray(0)
        val result = mutableListOf<ByteArray>()
        for (i in 1..((length + 31) / 32)) {
            mac.update(t)
            mac.update(info)
            mac.update(i.toByte())
            t = mac.doFinal()
            result.add(t)
        }
        return result.flatMap { it.toList() }.take(length).toByteArray()
    }

    fun encryptAesGcm(plaintext: ByteArray, key: ByteArray): EncryptionResult {
        val cipher = Cipher.getInstance("AES/GCM/NoPadding")
        val iv = SecureRandom().let { r ->
            val b = ByteArray(GCM_IV_LENGTH)
            r.nextBytes(b); b
        }
        cipher.init(Cipher.ENCRYPT_MODE, SecretKeySpec(key, "AES"), GCMParameterSpec(GCM_TAG_LENGTH, iv))
        val ciphertext = cipher.doFinal(plaintext)
        return EncryptionResult(ciphertext, iv)
    }

    fun decryptAesGcm(ciphertext: ByteArray, key: ByteArray, iv: ByteArray): ByteArray {
        val cipher = Cipher.getInstance("AES/GCM/NoPadding")
        cipher.init(Cipher.DECRYPT_MODE, SecretKeySpec(key, "AES"), GCMParameterSpec(GCM_TAG_LENGTH, iv))
        return cipher.doFinal(ciphertext)
    }

    data class EncryptionResult(val ciphertext: ByteArray, val iv: ByteArray)
}
