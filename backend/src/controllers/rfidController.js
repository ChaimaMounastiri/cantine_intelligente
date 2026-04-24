// src/controllers/rfidController.js

const { processRfidScan, sendGateControl } = require('../services/rfidService');

// Référence vers la fonction broadcastWs (injectée depuis server.js)
let _broadcast = null;
function setBroadcast(fn) {
  _broadcast = fn;
}

/**
 * POST /api/rfid/scan
 * Reçoit un scan de l'ESP32 : { uid: "A3F2B1C4", timestamp: "..." }
 * Pas d'auth JWT — sécurisé par secret partagé dans le header X-ESP32-Secret
 */
async function handleScan(req, res, next) {
  try {
    const espSecret = req.headers['x-esp32-secret'];
    if (espSecret !== process.env.ESP32_SECRET && process.env.NODE_ENV !== 'development') {
      return res.status(403).json({ success: false, message: 'Accès refusé.' });
    }

    const { uid } = req.body;
    if (!uid || typeof uid !== 'string') {
      return res.status(400).json({ success: false, message: 'UID RFID requis.' });
    }

    const result = await processRfidScan(uid.toUpperCase(), _broadcast);

    return res.json({ success: true, ...result });
  } catch (err) {
    next(err);
  }
}

/**
 * POST /api/rfid/gate
 * Contrôle manuel de la barrière (admin)
 * Body: { open: true|false }
 */
async function controlGate(req, res, next) {
  try {
    const { open } = req.body;
    if (typeof open !== 'boolean') {
      return res.status(400).json({ success: false, message: 'Le champ "open" (boolean) est requis.' });
    }
    await sendGateControl(open);
    return res.json({ success: true, gateOpen: open });
  } catch (err) {
    next(err);
  }
}

module.exports = { handleScan, controlGate, setBroadcast };
