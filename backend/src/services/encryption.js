const crypto = require('crypto');

const AES_KEY_LENGTH = 32;
const NONCE_LENGTH = 12;
const TAG_LENGTH = 16;
const HKDF_SALT = 'SecureChat-Derived-Secret';

function generateKeyPair() {
  const ecdh = crypto.createECDH('prime256v1');
  ecdh.generateKeys();
  return {
    publicKey: ecdh.getPublicKey('base64'),
    privateKey: ecdh.getPrivateKey('base64'),
  };
}

function computeSharedSecret(privateKey, publicKey) {
  const ecdh = crypto.createECDH('prime256v1');
  ecdh.setPrivateKey(Buffer.from(privateKey, 'base64'));
  return ecdh.computeSecret(Buffer.from(publicKey, 'base64'));
}

function hkdf(ikm, salt, info, length) {
  const prk = crypto.createHmac('sha256', salt).update(ikm).digest();
  let t = Buffer.alloc(0);
  let okm = Buffer.alloc(0);
  for (let i = 1; okm.length < length; i++) {
    t = crypto.createHmac('sha256', prk).update(Buffer.concat([t, Buffer.from(info), Buffer.from([i])])).digest();
    okm = Buffer.concat([okm, t]);
  }
  return okm.slice(0, length);
}

function deriveRootKey(sharedSecret, currentRootKey) {
  return hkdf(sharedSecret, currentRootKey || Buffer.alloc(32), HKDF_SALT, 32);
}

function deriveChainKey(currentChainKey) {
  return crypto.createHmac('sha256', currentChainKey).update(Buffer.from([0x01])).digest();
}

function deriveMessageKey(chainKey) {
  return {
    messageKey: crypto.createHmac('sha256', chainKey).update(Buffer.from([0x00])).digest(),
    nextChainKey: crypto.createHmac('sha256', chainKey).update(Buffer.from([0x01])).digest(),
  };
}

function encrypt(plaintext, messageKey) {
  const nonce = crypto.randomBytes(NONCE_LENGTH);
  const cipher = crypto.createCipheriv('aes-256-gcm', messageKey, nonce);
  const encrypted = Buffer.concat([cipher.update(plaintext, 'utf8'), cipher.final()]);
  const authTag = cipher.getAuthTag();
  return {
    ciphertext: Buffer.concat([encrypted, authTag]).toString('base64'),
    nonce: nonce.toString('base64'),
  };
}

function decrypt(ciphertextB64, messageKey, nonceB64) {
  const ciphertext = Buffer.from(ciphertextB64, 'base64');
  const nonce = Buffer.from(nonceB64, 'base64');
  const encrypted = ciphertext.slice(0, -TAG_LENGTH);
  const authTag = ciphertext.slice(-TAG_LENGTH);

  const decipher = crypto.createDecipheriv('aes-256-gcm', messageKey, nonce);
  decipher.setAuthTag(authTag);
  return decipher.update(encrypted) + decipher.final('utf8');
}

function generateFileKey() {
  return crypto.randomBytes(AES_KEY_LENGTH);
}

function encryptFileChunk(chunk, fileKey, chunkIndex, nonce) {
  const chunkKey = hkdf(fileKey, Buffer.from([chunkIndex]), 'SecureChat-File-Chunk', 32);
  const cipher = crypto.createCipheriv('aes-256-gcm', chunkKey, nonce);
  const encrypted = Buffer.concat([cipher.update(chunk), cipher.final()]);
  return Buffer.concat([encrypted, cipher.getAuthTag()]);
}

function decryptFileChunk(encryptedChunk, fileKey, chunkIndex, nonce) {
  const chunkKey = hkdf(fileKey, Buffer.from([chunkIndex]), 'SecureChat-File-Chunk', 32);
  const encrypted = encryptedChunk.slice(0, -TAG_LENGTH);
  const authTag = encryptedChunk.slice(-TAG_LENGTH);
  const decipher = crypto.createDecipheriv('aes-256-gcm', chunkKey, nonce);
  decipher.setAuthTag(authTag);
  return Buffer.concat([decipher.update(encrypted), decipher.final()]);
}

function hashFile(data) {
  return crypto.createHash('sha256').update(data).digest('hex');
}

module.exports = {
  generateKeyPair,
  computeSharedSecret,
  hkdf,
  deriveRootKey,
  deriveChainKey,
  deriveMessageKey,
  encrypt,
  decrypt,
  generateFileKey,
  encryptFileChunk,
  decryptFileChunk,
  hashFile,
};
