// src/websocket.js
// WebSocket server — diffuse les événements RFID en temps réel vers l'app Flutter

const { WebSocketServer } = require('ws');
const jwt = require('jsonwebtoken');

let wss;
const clients = new Set();

/**
 * Initialise le serveur WebSocket sur le même port HTTP (upgrade)
 */
function initWebSocket(server) {
  wss = new WebSocketServer({ server, path: '/ws' });

  wss.on('connection', (ws, req) => {
    // Authentification via query param : ?token=<JWT>
    const url = new URL(req.url, `http://${req.headers.host}`);
    const token = url.searchParams.get('token');

    if (!token) {
      ws.close(1008, 'Token requis');
      return;
    }

    try {
      jwt.verify(token, process.env.JWT_SECRET);
    } catch {
      ws.close(1008, 'Token invalide');
      return;
    }

    clients.add(ws);
    console.log(`[WS] Client connecté. Total : ${clients.size}`);

    ws.on('close', () => {
      clients.delete(ws);
      console.log(`[WS] Client déconnecté. Total : ${clients.size}`);
    });

    ws.on('error', (err) => {
      console.error('[WS] Erreur client :', err.message);
      clients.delete(ws);
    });

    // Ping/pong pour garder la connexion vivante
    ws.isAlive = true;
    ws.on('pong', () => { ws.isAlive = true; });
  });

  // Heartbeat toutes les 30 secondes
  const interval = setInterval(() => {
    clients.forEach((ws) => {
      if (!ws.isAlive) { clients.delete(ws); ws.terminate(); return; }
      ws.isAlive = false;
      ws.ping();
    });
  }, 30000);

  wss.on('close', () => clearInterval(interval));

  console.log('[WS] WebSocket server initialisé sur /ws');
}

/**
 * Diffuse un message JSON à tous les clients connectés
 */
function broadcast(data) {
  const msg = JSON.stringify(data);
  clients.forEach((ws) => {
    if (ws.readyState === ws.OPEN) {
      ws.send(msg);
    }
  });
}

module.exports = { initWebSocket, broadcast };
