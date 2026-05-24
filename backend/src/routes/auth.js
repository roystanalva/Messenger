const express = require('express');
const crypto = require('crypto');
const { pgPool, redis } = require('../config/database');
const { generateToken, generateRefreshToken, otpLimiter } = require('../middleware/auth');

const router = express.Router();

router.post('/request-otp', otpLimiter, async (req, res, next) => {
  try {
    const { phone_hash, region } = req.body;
    if (!phone_hash) {
      return res.status(400).json({ error: { code: 'INVALID_INPUT', message: 'Phone hash is required', status: 400 } });
    }

    const otp = String(Math.floor(100000 + Math.random() * 900000));
    const otpId = crypto.randomUUID();

    await redis.setex(`otp:${otpId}`, 60, JSON.stringify({ phone_hash, otp, region }));
    await redis.setex(`otp_rate:${phone_hash}`, 3600, 1);

    console.log(`[DEV] OTP for ${phone_hash}: ${otp}`);

    res.json({ otp_id: otpId, expires_in: 60, retry_after: 30 });
  } catch (err) {
    next(err);
  }
});

router.post('/verify-otp', async (req, res, next) => {
  try {
    const { otp_id, otp_code, identity_key, signed_pre_key, one_time_pre_keys } = req.body;

    if (!otp_id || !otp_code) {
      return res.status(400).json({ error: { code: 'INVALID_INPUT', message: 'OTP ID and code required', status: 400 } });
    }

    const stored = await redis.get(`otp:${otp_id}`);
    if (!stored) {
      return res.status(401).json({ error: { code: 'OTP_EXPIRED', message: 'OTP expired or not found', status: 401 } });
    }

    const { phone_hash, otp } = JSON.parse(stored);
    if (otp_code !== otp) {
      return res.status(401).json({ error: { code: 'INVALID_OTP', message: 'Incorrect OTP code', status: 401 } });
    }

    await redis.del(`otp:${otp_id}`);

    const result = await pgPool.query(
      `INSERT INTO users (phone_hash, identity_key, signed_pre_key, one_time_pre_keys)
       VALUES ($1, $2, $3, $4)
       ON CONFLICT (phone_hash)
       DO UPDATE SET identity_key = EXCLUDED.identity_key,
                     signed_pre_key = EXCLUDED.signed_pre_key,
                     one_time_pre_keys = EXCLUDED.one_time_pre_keys,
                     updated_at = NOW()
       RETURNING id`,
      [phone_hash, identity_key, JSON.stringify(signed_pre_key), JSON.stringify(one_time_pre_keys || [])]
    );

    const userId = result.rows[0].id;
    const sessionId = crypto.randomUUID();
    const token = generateToken(userId, sessionId);
    const refreshToken = generateRefreshToken();

    await redis.setex(`session:${userId}:${sessionId}`, 86400, refreshToken);
    await redis.setex(`refresh:${refreshToken}`, 2592000, userId);

    res.status(201).json({ token, user_id: userId, refresh_token: refreshToken });
  } catch (err) {
    next(err);
  }
});

router.post('/refresh', async (req, res, next) => {
  try {
    const { refresh_token } = req.body;
    if (!refresh_token) {
      return res.status(400).json({ error: { code: 'INVALID_INPUT', message: 'Refresh token required', status: 400 } });
    }

    const userId = await redis.get(`refresh:${refresh_token}`);
    if (!userId) {
      return res.status(401).json({ error: { code: 'INVALID_TOKEN', message: 'Invalid refresh token', status: 401 } });
    }

    await redis.del(`refresh:${refresh_token}`);
    const sessionId = crypto.randomUUID();
    const token = generateToken(userId, sessionId);
    const newRefreshToken = generateRefreshToken();

    await redis.setex(`session:${userId}:${sessionId}`, 86400, newRefreshToken);
    await redis.setex(`refresh:${newRefreshToken}`, 2592000, userId);

    res.json({ token, refresh_token: newRefreshToken });
  } catch (err) {
    next(err);
  }
});

module.exports = router;
