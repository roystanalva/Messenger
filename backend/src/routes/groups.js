const express = require('express');
const { pgPool } = require('../config/database');
const { authenticate, apiLimiter } = require('../middleware/auth');

const router = express.Router();

router.use(authenticate);
router.use(apiLimiter);

router.post('/', async (req, res, next) => {
  try {
    const { name, participant_ids, icon } = req.body;

    if (!name || !participant_ids || participant_ids.length === 0) {
      return res.status(400).json({ error: { code: 'INVALID_INPUT', message: 'Name and participants required', status: 400 } });
    }

    const allIds = [...new Set([req.userId, ...participant_ids])];
    if (allIds.length > 256) {
      return res.status(400).json({ error: { code: 'LIMIT_EXCEEDED', message: 'Max 256 participants', status: 400 } });
    }

    const chatResult = await pgPool.query(
      "INSERT INTO chats (type, name, icon) VALUES ('group', $1, $2) RETURNING id",
      [name, icon]
    );
    const chatId = chatResult.rows[0].id;

    const values = allIds.map((uid, i) => `($1, $${i + 2}, ${uid === req.userId ? "'admin'" : "'member'"})`).join(', ');
    await pgPool.query(
      `INSERT INTO chat_participants (chat_id, user_id, role) VALUES ${values}`,
      [chatId, ...allIds]
    );

    res.status(201).json({ group_id: chatId, created_at: chatResult.rows[0].created_at });
  } catch (err) {
    next(err);
  }
});

router.post('/:id/members', async (req, res, next) => {
  try {
    const { id } = req.params;
    const { participant_ids } = req.body;

    const adminCheck = await pgPool.query(
      'SELECT 1 FROM chat_participants WHERE chat_id = $1 AND user_id = $2 AND role = $3',
      [id, req.userId, 'admin']
    );
    if (adminCheck.rows.length === 0) {
      return res.status(403).json({ error: { code: 'FORBIDDEN', message: 'Only admins can add members', status: 403 } });
    }

    const values = participant_ids.map((uid, i) => `($1, $${i + 2}, 'member')`).join(', ');
    await pgPool.query(
      `INSERT INTO chat_participants (chat_id, user_id, role) VALUES ${values} ON CONFLICT DO NOTHING`,
      [id, ...participant_ids]
    );

    res.json({ added: participant_ids });
  } catch (err) {
    next(err);
  }
});

router.delete('/:id/members/:user_id', async (req, res, next) => {
  try {
    const { id, user_id } = req.params;

    const adminCheck = await pgPool.query(
      'SELECT 1 FROM chat_participants WHERE chat_id = $1 AND user_id = $2 AND role = $3',
      [id, req.userId, 'admin']
    );
    if (adminCheck.rows.length === 0) {
      return res.status(403).json({ error: { code: 'FORBIDDEN', message: 'Only admins can remove members', status: 403 } });
    }

    await pgPool.query(
      'DELETE FROM chat_participants WHERE chat_id = $1 AND user_id = $2',
      [id, user_id]
    );

    res.json({ removed: true });
  } catch (err) {
    next(err);
  }
});

router.patch('/:id', async (req, res, next) => {
  try {
    const { id } = req.params;
    const { name, icon } = req.body;

    const adminCheck = await pgPool.query(
      'SELECT 1 FROM chat_participants WHERE chat_id = $1 AND user_id = $2 AND role = $3',
      [id, req.userId, 'admin']
    );
    if (adminCheck.rows.length === 0) {
      return res.status(403).json({ error: { code: 'FORBIDDEN', message: 'Only admins can update group', status: 403 } });
    }

    const updates = [];
    const values = [];
    let paramIndex = 1;

    if (name) { updates.push(`name = $${paramIndex++}`); values.push(name); }
    if (icon) { updates.push(`icon = $${paramIndex++}`); values.push(icon); }

    if (updates.length > 0) {
      updates.push(`updated_at = NOW()`);
      values.push(id);
      await pgPool.query(
        `UPDATE chats SET ${updates.join(', ')} WHERE id = $${paramIndex}`,
        values
      );
    }

    res.json({ updated: true });
  } catch (err) {
    next(err);
  }
});

router.post('/:id/leave', async (req, res, next) => {
  try {
    const { id } = req.params;
    await pgPool.query(
      'DELETE FROM chat_participants WHERE chat_id = $1 AND user_id = $2',
      [id, req.userId]
    );

    res.json({ left: true });
  } catch (err) {
    next(err);
  }
});

module.exports = router;
