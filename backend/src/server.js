require('dotenv').config();
const express = require('express');
const http = require('http');
const { WebSocketServer } = require('ws');
const cors = require('cors');
const helmet = require('helmet');
const { migrate } = require('./config/database');
const { setupWebSocket } = require('./services/websocket');
const authRoutes = require('./routes/auth');
const messageRoutes = require('./routes/messages');
const mediaRoutes = require('./routes/media');
const contactRoutes = require('./routes/contacts');
const groupRoutes = require('./routes/groups');
const statusRoutes = require('./routes/status');
const { errorHandler } = require('./middleware/auth');

const app = express();
const server = http.createServer(app);

app.use(helmet());
app.use(cors({ origin: process.env.CORS_ORIGIN }));
app.use(express.json({ limit: '1mb' }));
app.use(express.urlencoded({ extended: true }));

app.use('/api/v1/auth', authRoutes);
app.use('/api/v1/messages', messageRoutes);
app.use('/api/v1/media', mediaRoutes);
app.use('/api/v1/contacts', contactRoutes);
app.use('/api/v1/groups', groupRoutes);
app.use('/api/v1/status', statusRoutes);

app.get('/api/v1/health', (req, res) => {
  res.json({ status: 'ok', timestamp: new Date().toISOString() });
});

app.use(errorHandler);

const wss = new WebSocketServer({ server, path: '/v1' });
setupWebSocket(wss);

const PORT = process.env.PORT || 3000;

async function start() {
  try {
    await migrate();
    server.listen(PORT, () => {
      console.log(`SecureChat server listening on port ${PORT}`);
    });
  } catch (err) {
    console.error('Failed to start server:', err);
    process.exit(1);
  }
}

start();

module.exports = { app, server, wss };
