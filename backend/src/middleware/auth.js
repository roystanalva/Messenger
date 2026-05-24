const jwt = require('jsonwebtoken');
const rateLimit = require('express-rate-limit');
const { redis } = require('../config/database');

const JWT_SECRET = process.env.JWT_SECRET || 'dev-secret-change-in-production';

function authenticate(req, res, next) {
  const authHeader = req.headers.authorization;
  if (!authHeader || !authHeader.startsWith('Bearer ')) {
    return res.status(401).json({ error: { code: 'NO_TOKEN', message: 'Missing authorization token', status: 401 } });
  }

  const token = authHeader.split(' ')[1];
  try {
    const decoded = jwt.verify(token, JWT_SECRET);
    req.userId = decoded.user_id;
    req.sessionId = decoded.session_id;
    next();
  } catch (err) {
    if (err.name === 'TokenExpiredError') {
      return res.status(401).json({ error: { code: 'TOKEN_EXPIRED', message: 'Token has expired', status: 401 } });
    }
    return res.status(401).json({ error: { code: 'INVALID_TOKEN', message: 'Invalid token', status: 401 } });
  }
}

function generateToken(userId, sessionId) {
  return jwt.sign(
    { user_id: userId, session_id: sessionId },
    JWT_SECRET,
    { expiresIn: '15m' }
  );
}

function generateRefreshToken() {
  const crypto = require('crypto');
  return crypto.randomUUID();
}

const apiLimiter = rateLimit({
  windowMs: parseInt(process.env.RATE_LIMIT_WINDOW_MS) || 60000,
  max: parseInt(process.env.RATE_LIMIT_MAX) || 100,
  message: { error: { code: 'RATE_LIMITED', message: 'Too many requests', status: 429 } },
  standardHeaders: true,
  legacyHeaders: false,
});

const otpLimiter = rateLimit({
  windowMs: 3600000,
  max: 5,
  message: { error: { code: 'RATE_LIMITED', message: 'Too many OTP requests', status: 429 } },
});

function errorHandler(err, req, res, next) {
  console.error('Unhandled error:', err);
  res.status(500).json({
    error: { code: 'INTERNAL_ERROR', message: 'An unexpected error occurred', status: 500 }
  });
}

module.exports = { authenticate, generateToken, generateRefreshToken, apiLimiter, otpLimiter, errorHandler };
