package com.securechat.android.data.model

data class User(
    val id: String,
    val phoneHash: String,
    val identityKey: String,
    val signedPreKey: SignedPreKey,
    val oneTimePreKeys: List<OneTimePreKey>,
    val profileName: String?,
    val profilePicture: String?,
    val status: String?,
    val privacySettings: PrivacySettings,
    val lastSeen: String?,
    val createdAt: String
)

data class SignedPreKey(
    val keyId: Int,
    val key: String,
    val signature: String
)

data class OneTimePreKey(
    val id: Int,
    val key: String
)

data class PrivacySettings(
    val lastSeen: String = "everyone",
    val profilePhoto: String = "everyone",
    val status: String = "everyone"
)
