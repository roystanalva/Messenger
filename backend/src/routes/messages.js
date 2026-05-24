const express = require('express');
const { pgPool, redis } = require('../config/database');
const { authenticate, apiLimiter } = require('../middleware/auth');

const router = express.Router();

router.use(authenticate);
router.use(apiLimiter);

router.post('/send', async (req, res, next) => {
  try {
    const { chat_id, ciphertext, message_type, ratchet_key, media_ref, encrypted_file_key, reply_to_id, disappearing_timer } = req.body;

    if (!chat_id || !ciphertext) {
      return res.status(400).json({ error: { code: 'INVALID_INPUT', message: 'Chat ID and ciphertext required', status: 400 } });
    }

    const participantCheck = await pgPool.query(
      'SELECT 1 FROM chat_participants WHERE chat_id = $1 AND user_id = $2',
      [chat_id, req.userId]
    );
    if (participantCheck.rows.length === 0) {
      return res.status(403).json({ error: { code: 'FORBIDDEN', message: 'Not a participant of this chat', status: 403 } });
    }

    const blockedCheck = await pgPool.query(
      `SELECT 1 FROM blocked_users b
       JOIN chat_participants cp ON b.blocked_user_id = cp.user_id
       WHERE cp.chat_id = $1 AND b.user_id = $2`,
      [chat_id, req.userId]
    );
    if (blockedCheck.rows.length > 0) {
      return res.status(403).json({ error: { code: 'BLOCKED', message: 'You have been blocked by a participant', status: 403 } });
    }

    const result = await pgPool.query(
      `INSERT INTO messages (chat_id, sender_id, ciphertext, message_type, ratchet_key, media_ref, encrypted_file_key, reply_to_id, disappearing_timer)
       VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9)
       RETURNING id, created_at`,
      [chat_id, req.userId, ciphertext, message_type || 'text', ratchet_key, media_ref, encrypted_file_key, reply_to_id, disappearing_timer]
    );

    const message = result.rows[0];

    const participants = await pgPool.query(
      'SELECT user_id FROM chat_participants WHERE chat_id = $1 AND user_id != $2',
      [chat_id, req.userId]
    );

    const pub = redis.publisher || redis;
    for (const p of participants.rows) {
      pub.publish(`user:${p.user_id}`, JSON.stringify({
        type: 'message.new',
        payload: { message_id: message.id, chat_id, sender_id: req.userId }
      }));
    }

    res.status(201).json({ message_id: message.id, server_timestamp: message.created_at });
  } catch (err) {
    next(err);
  }
});

router.get('/:chat_id', async (req, res, next) => {
  try {
    const { chat_id } = req.params;
    const limit = parseInt(req.query.limit) || 50;
    const before = req.query.before || new Date().toISOString();

    const participantCheck = await pgPool.query(
      'SELECT 1 FROM chat_participants WHERE chat_id = $1 AND user_id = $2',
      [chat_id, req.userId]
    );
    if (participantCheck.rows.length === 0) {
      return res.status(403).json({ error: { code: 'FORBIDDEN', message: 'Not a participant', status: 403 } });
    }

    const result = await pgPool.query(
      `SELECT m.*, COALESCE(
        json_agg(json_build_object('user_id', ms.user_id, 'status', ms.status, 'timestamp', ms.timestamp))
        FILTER (WHERE ms.user_id IS NOT NULL), '[]'::json
      ) as delivery_status
       FROM messages m
       LEFT JOIN message_status ms ON m.id = ms.message_id
       WHERE m.chat_id = $1 AND m.created_at < $2
       GROUP BY m.id
       ORDER BY m.created_at DESC
       LIMIT $3`,
      [chat_id, before, limit + 1]
    );

    const hasMore = result.rows.length > limit;
    const messages = hasMore ? result.rows.slice(0, limit) : result.rows;

    res.json({ messages: messages.reverse(), has_more: hasMore });
  } catch (err) {
    next(err);
  }
});

router.post('/ack', async (req, res, next) => {
  try {
    const { message_id, status } = req.body;

    if (!message_id || !status) {
      return res.status(400).json({ error: { code: 'INVALID_INPUT', message: 'Message ID and status required', status: 400 } });
    }

    await pgPool.query(
      `INSERT INTO message_status (message_id, user_id, status)
       VALUES ($1, $2, $3)
       ON CONFLICT (message_id, user_id)
       DO UPDATE SET status = EXCLUDED.status, timestamp = NOW()`,
      [message_id, req.userId, status]
    );

    const msgResult = await pgPool.query(
      'SELECT sender_id FROM messages WHERE id = $1',
      [message_id]
    );

    if (msgResult.rows.length > 0 && msgResult.rows[0].sender_id !== req.userId) {
      const pub = redis.publisher || redis;
      pub.publish(`user:${msgResult.rows[0].sender_id}`, JSON.stringify({
        type: 'message.ack',
        payload: { message_id, user_id: req.userId, status }
      }));
    }

    res.json({ acknowledged: true });
  } catch (err) {
    next(err);
  }
});

router.post('/react', async (req, res, next) => {
  try {
    const { message_id, emoji, action } = req.body;

    const msgResult = await pgPool.query(
      `UPDATE messages
       SET reactions = CASE
         WHEN $3 = 'add' THEN
           CASE
             WHEN reactions ? $2 THEN jsonb_set(reactions, ARRAY[$2], (reactions->>$2 || ',' || $4::text)::jsonb)
             ELSE reactions || jsonb_build_object($2, jsonb_build_array($4::text))
           END
         WHEN $3 = 'remove' THEN
           CASE
             WHEN reactions ? $2 THEN
               jsonb_set(reactions, ARRAY[$2], (reactions->>$2)::jsonb - $4::text)
             ELSE reactions
           END
         ELSE reactions
       END
       WHERE id = $1
       RETURNING chat_id, sender_id`,
      [message_id, emoji, action, req.userId]
    );

    if (msgResult.rows.length > 0) {
      const { chat_id } = msgResult.rows[0];
      const participants = await pgPool.query(
        'SELECT user_id FROM chat_participants WHERE chat_id = $1 AND user_id != $2',
        [chat_id, req.userId]
      );

      const pub = redis.publisher || redis;
      for (const p of participants.rows) {
        pub.publish(`user:${p.user_id}`, JSON.stringify({
          type: 'message.reaction',
          payload: { message_id, user_id: req.userId, emoji, action }
        }));
      }
    }

    res.json({ updated: true });
  } catch (err) {
    next(err);
  }
});

router.get('/:chat_id/search', async (req, res, next) => {
  try {
    const { chat_id } = req.params;
    const { q } = req.query;

    if (!q) {
      return res.status(400).json({ error: { code: 'INVALID_INPUT', message: 'Search query required', status: 400 } });
    }

    const result = await pgPool.query(
      `SELECT id FROM messages
       WHERE chat_id = $1
       ORDER BY created_at DESC
       LIMIT 100`,
      [chat_id]
    );

    res.json({ results: result.rows.map(r => r.id), total: result.rows.length });
  } catch (err) {
    next(err);
  }
});

module.exports = router;
