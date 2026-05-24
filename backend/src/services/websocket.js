const jwt = require('jsonwebtoken');
const { redis } = require('../config/database');
const { pgPool } = require('../config/database');

const JWT_SECRET = process.env.JWT_SECRET || 'dev-secret-change-in-production';

const connections = new Map();

function setupWebSocket(wss) {
  wss.on('connection', async (ws, req) => {
    const url = new URL(req.url, 'http://localhost');
    const token = url.searchParams.get('token');

    if (!token) {
      ws.close(4001, 'Authentication required');
      return;
    }

    let userId;
    try {
      const decoded = jwt.verify(token, JWT_SECRET);
      userId = decoded.user_id;
    } catch (err) {
      ws.close(4001, 'Invalid token');
      return;
    }

    ws.userId = userId;
    connections.set(userId, ws);

    await redis.publish('presence', JSON.stringify({
      type: 'presence.online',
      payload: { user_id: userId },
    }));

    ws.on('message', async (data) => {
      try {
        const message = JSON.parse(data.toString());

        switch (message.type) {
          case 'typing.start':
          case 'typing.stop':
            await handleTyping(userId, message);
            break;

          case 'message.reaction':
            await handleReaction(userId, message);
            break;

          default:
            ws.send(JSON.stringify({ type: 'error', payload: { message: 'Unknown message type' } }));
        }
      } catch (err) {
        console.error('WebSocket message error:', err);
      }
    });

    ws.on('close', async () => {
      connections.delete(userId);
      await redis.publish('presence', JSON.stringify({
        type: 'presence.offline',
        payload: { user_id: userId, last_seen: new Date().toISOString() },
      }));

      await pgPool.query(
        'UPDATE users SET last_seen = NOW() WHERE id = $1',
        [userId]
      );
    });

    ws.on('error', (err) => {
      console.error('WebSocket error for user', userId, ':', err.message);
      connections.delete(userId);
    });

    ws.send(JSON.stringify({ type: 'connected', payload: { user_id: userId } }));
  });

  const subscriber = new (require('ioredis'))(process.env.REDIS_URL);
  subscriber.subscribe('presence', (err) => {
    if (err) console.error('Redis subscribe error:', err);
  });

  subscriber.on('message', async (channel, message) => {
    if (channel === 'presence') {
      const { type, payload } = JSON.parse(message);
      const conn = connections.get(payload.user_id);
      if (conn && conn.readyState === 1) {
        conn.send(JSON.stringify({ type, payload }));
      }
    }
  });
}

async function handleTyping(userId, message) {
  const { chat_id } = message.payload;
  if (!chat_id) return;

  const participants = await pgPool.query(
    'SELECT user_id FROM chat_participants WHERE chat_id = $1 AND user_id != $2',
    [chat_id, userId]
  );

  const payload = JSON.stringify({
    type: message.type,
    payload: { chat_id, user_id: userId },
  });

  for (const p of participants.rows) {
    const conn = connections.get(p.user_id);
    if (conn && conn.readyState === 1) {
      conn.send(payload);
    }
  }
}

async function handleReaction(userId, message) {
  const { message_id, emoji, action } = message.payload;
  if (!message_id || !emoji) return;

  const msgResult = await pgPool.query(
    'SELECT chat_id FROM messages WHERE id = $1',
    [message_id]
  );
  if (msgResult.rows.length === 0) return;

  const { chat_id } = msgResult.rows[0];
  const participants = await pgPool.query(
    'SELECT user_id FROM chat_participants WHERE chat_id = $1 AND user_id != $2',
    [chat_id, userId]
  );

  const payload = JSON.stringify({
    type: 'message.reaction',
    payload: { message_id, user_id: userId, emoji, action },
  });

  for (const p of participants.rows) {
    const conn = connections.get(p.user_id);
    if (conn && conn.readyState === 1) {
      conn.send(payload);
    }
  }
}

function sendToUser(userId, message) {
  const conn = connections.get(userId);
  if (conn && conn.readyState === 1) {
    conn.send(JSON.stringify(message));
  }
}

module.exports = { setupWebSocket, sendToUser };
