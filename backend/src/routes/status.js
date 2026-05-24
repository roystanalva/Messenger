const express = require('express');
const { pgPool } = require('../config/database');
const { authenticate, apiLimiter } = require('../middleware/auth');

const router = express.Router();

router.use(authenticate);
router.use(apiLimiter);

router.post('/', async (req, res, next) => {
  try {
    const { media_ref, caption, type, expires_in } = req.body;

    const expiry = new Date(Date.now() + (expires_in || 86400) * 1000);
    const result = await pgPool.query(
      `INSERT INTO messages (sender_id, ciphertext, message_type, media_ref, disappearing_timer)
       VALUES ($1, $2, $3, $4, $5)
       RETURNING id, created_at`,
      [req.userId, caption || '', type || 'text', media_ref, expires_in || 86400]
    );

    res.status(201).json({
      status_id: result.rows[0].id,
      expires_at: expiry.toISOString(),
    });
  } catch (err) {
    next(err);
  }
});

router.get('/', async (req, res, next) => {
  try {
    const result = await pgPool.query(
      `SELECT m.id as status_id, m.sender_id as user_id, m.ciphertext as caption,
              m.media_ref, m.message_type as type, m.created_at, m.disappearing_timer
       FROM messages m
       JOIN contacts c ON m.sender_id = c.contact_user_id AND c.user_id = $1
       WHERE m.message_type IN ('image', 'video', 'text')
         AND m.created_at > NOW() - INTERVAL '24 hours'
         AND m.sender_id != $1
       ORDER BY m.created_at DESC`,
      [req.userId]
    );

    res.json(result.rows);
  } catch (err) {
    next(err);
  }
});

module.exports = router;
