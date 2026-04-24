// src/server.js
// Point d'entrée du serveur Node.js — CantineRFID Backend

require('dotenv').config();

const express = require('express');
const http = require('http');
const cors = require('cors');
const helmet = require('helmet');
const morgan = require('morgan');
const rateLimit = require('express-rate-limit');

const { initFirebase } = require('./config/firebase');
const routes = require('./routes/index');
const { errorHandler, notFound } = require('./middleware/errorHandler');
const { initWebSocket, broadcast } = require('./websocket');
const { setBroadcast } = require('./controllers/rfidController');

// ─── Initialisation Firebase ──────────────────────────────────────────────
initFirebase();

// ─── App Express ──────────────────────────────────────────────────────────
const app = express();

// Sécurité
// Sécurité - Relaxed CSP for development and admin dashboard
app.use(helmet({
  contentSecurityPolicy: {
    directives: {
      "default-src": ["'self'"],
      "script-src": ["'self'", "'unsafe-inline'", "https://cdnjs.cloudflare.com"],
      "script-src-attr": ["'unsafe-inline'"],
      "style-src": ["'self'", "'unsafe-inline'", "https://fonts.googleapis.com", "https://cdnjs.cloudflare.com"],
      "font-src": ["'self'", "https://fonts.gstatic.com", "https://cdnjs.cloudflare.com"],
      "img-src": ["'self'", "data:", "https:*"],
    },
  },
}));

// CORS — autoriser l'app Flutter (développement : toutes origines)
app.use(cors({
  origin: process.env.NODE_ENV === 'production'
    ? ['https://votre-domaine.com'] // à adapter
    : '*',
  methods: ['GET', 'POST', 'PUT', 'PATCH', 'DELETE', 'OPTIONS'],
  allowedHeaders: ['Content-Type', 'Authorization', 'X-ESP32-Secret'],
}));

// Logging
app.use(morgan(process.env.NODE_ENV === 'production' ? 'combined' : 'dev'));

// Parsing JSON
app.use(express.json({ limit: '1mb' }));
app.use(express.urlencoded({ extended: true }));

// Servir les fichiers statiques de l'admin
const path = require('path');
app.use('/admin', express.static(path.join(__dirname, '../public')));

// Rate limiting global
const limiter = rateLimit({
  windowMs: parseInt(process.env.RATE_LIMIT_WINDOW_MS) || 15 * 60 * 1000,
  max: parseInt(process.env.RATE_LIMIT_MAX) || 100,
  standardHeaders: true,
  legacyHeaders: false,
  message: { success: false, message: 'Trop de requêtes. Réessayez plus tard.' },
});
app.use('/api', limiter);

// ─── Routes API ───────────────────────────────────────────────────────────
app.use('/api', routes);

// ─── 404 + Gestion des erreurs ────────────────────────────────────────────
app.use(notFound);
app.use(errorHandler);

// ─── Serveur HTTP + WebSocket ─────────────────────────────────────────────
const PORT = parseInt(process.env.PORT) || 3000;
const server = http.createServer(app);

// Initialiser WebSocket sur le même serveur HTTP
initWebSocket(server);

// Injecter broadcast dans le contrôleur RFID
setBroadcast(broadcast);

server.listen(PORT, () => {
  console.log(`\n🚀 CantineRFID Backend démarré`);
  console.log(`   HTTP  → http://localhost:${PORT}/api`);
  console.log(`   WS    → ws://localhost:${PORT}/ws?token=<JWT>`);
  console.log(`   Mode  → ${process.env.NODE_ENV || 'development'}\n`);
});

// Graceful shutdown
process.on('SIGTERM', () => {
  console.log('[Server] SIGTERM reçu, arrêt en cours...');
  server.close(() => process.exit(0));
});
