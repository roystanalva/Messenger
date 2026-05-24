const express = require('express');
const { pgPool, redis } = require('../config/database');
const { authenticate, apiLimiter } = require('../middleware/auth');

const router = express.Router();

router.use(authenticate);
router.use(apiLimiter);

router.post('/sync', async (req, res, next) => {
  try {
    const { contact_hashes } = req.body;
    if (!contact_hashes || !Array.isArray(contact_hashes)) {
      return res.status(400).json({ error: { code: 'INVALID_INPUT', message: 'Contact hashes array required', status: 400 } });
    }

    const result = await pgPool.query(
      'SELECT id, phone_hash FROM users WHERE phone_hash = ANY($1)',
      [contact_hashes]
    );

    const registered = result.rows.map(r => ({
      user_id: r.id,
      phone_hash_partial: r.phone_hash.substring(0, 4),
    }));

    for (const contact of registered) {
      await pgPool.query(
        'INSERT INTO contacts (user_id, contact_user_id) VALUES ($1, $2) ON CONFLICT DO NOTHING',
        [req.userId, contact.user_id]
      );
    }

    res.json({ registered_contacts: registered });
  } catch (err) {
    next(err);
  }
});

router.post('/block', async (req, res, next) => {
  try {
    const { user_id } = req.body;
    if (!user_id) {
      return res.status(400).json({ error: { code: 'INVALID_INPUT', message: 'User ID required', status: 400 } });
    }

    await pgPool.query(
      'INSERT INTO blocked_users (user_id, blocked_user_id) VALUES ($1, $2) ON CONFLICT DO NOTHING',
      [req.userId, user_id]
    );

    res.json({ blocked: true });
  } catch (err) {
    next(err);
  }
});

router.delete('/block/:user_id', async (req, res, next) => {
  try {
    const { user_id } = req.params;
    await pgPool.query(
      'DELETE FROM blocked_users WHERE user_id = $1 AND blocked_user_id = $2',
      [req.userId, user_id]
    );

    res.json({ unblocked: true });
  } catch (err) {
    next(err);
  }
});

router.post('/report', async (req, res, next) => {
  try {
    const { user_id, reason } = req.body;
    if (!user_id) {
      return res.status(400).json({ error: { code: 'INVALID_INPUT', message: 'User ID required', status: 400 } });
    }

    await redis.lpush('reports', JSON.stringify({
      reporter_id: req.userId,
      reported_id: user_id,
      reason: reason || 'other',
      timestamp: new Date().toISOString(),
    }));

    res.json({ reported: true });
  } catch (err) {
    next(err);
  }
});

module.exports = router;
