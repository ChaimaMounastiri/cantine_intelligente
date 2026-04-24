// src/controllers/menuController.js

const { getTodayMenu, upsertMenu } = require('../services/menuService');

/**
 * GET /api/menu/today
 * Retourne le menu du jour
 */
async function todayMenu(req, res, next) {
  try {
    const menu = await getTodayMenu();
    return res.json({ success: true, menu });
  } catch (err) {
    next(err);
  }
}

/**
 * POST /api/menu (admin)
 * Crée ou met à jour le menu
 */
async function createOrUpdateMenu(req, res, next) {
  try {
    const { date, mainDish, side, dessert, price, isAvailable, availableFrom } = req.body;
    if (!date || !mainDish || !price) {
      return res.status(400).json({ success: false, message: 'date, mainDish et price sont requis.' });
    }
    const menu = await upsertMenu({ date, mainDish, side, dessert, price, isAvailable: isAvailable ?? true, availableFrom: availableFrom ?? '10:00' });
    return res.status(201).json({ success: true, menu });
  } catch (err) {
    next(err);
  }
}

module.exports = { todayMenu, createOrUpdateMenu };
