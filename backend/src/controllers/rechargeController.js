// src/controllers/rechargeController.js

const { rechargeBalance, getRechargeHistory } = require('../services/rechargeService');

/**
 * POST /api/recharge
 * Body: { amount: 10, paymentMethod: 'Carte bancaire' }
 */
async function recharge(req, res, next) {
  try {
    const studentId = req.user.studentId;
    const { amount, paymentMethod } = req.body;

    if (!amount || !paymentMethod) {
      return res.status(400).json({ success: false, message: 'amount et paymentMethod sont requis.' });
    }

    const result = await rechargeBalance({ studentId, amount, paymentMethod });
    return res.status(201).json({ success: true, ...result });
  } catch (err) {
    if (err.status) {
      return res.status(err.status).json({ success: false, message: err.message });
    }
    next(err);
  }
}

/**
 * GET /api/recharge/history
 * Historique des recharges de l'étudiant connecté
 */
async function history(req, res, next) {
  try {
    const { getRechargeHistory: getHistory } = require('../services/rechargeService');
    const recharges = await getHistory(req.user.studentId);
    return res.json({ success: true, recharges });
  } catch (err) {
    next(err);
  }
}

module.exports = { recharge, history };
