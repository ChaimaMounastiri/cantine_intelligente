// src/controllers/reservationController.js

const { createReservation, hasReservationToday, getMealHistory } = require('../services/reservationService');
const { getStudentById } = require('../services/studentService');

/**
 * POST /api/reservation
 * Body: { menuId, type: 'sur_place'|'emporter' }
 */
async function reserve(req, res, next) {
  try {
    const studentId = req.user.studentId;
    const { type } = req.body;

    if (!type || !['sur_place', 'emporter'].includes(type)) {
      return res.status(400).json({ success: false, message: "Le champ 'type' doit être 'sur_place' ou 'emporter'." });
    }

    // Récupérer solde en temps réel
    const student = await getStudentById(studentId);
    if (!student) return res.status(404).json({ success: false, message: 'Étudiant introuvable.' });

    // Récupérer le menu du jour
    const { getTodayMenu } = require('../services/menuService');
    const menu = await getTodayMenu();
    if (!menu) return res.status(404).json({ success: false, message: 'Aucun menu disponible aujourd\'hui.' });

    const result = await createReservation({
      studentId,
      menu,
      type,
      currentBalance: student.balance,
    });

    return res.status(201).json({ success: true, ...result });
  } catch (err) {
    if (err.status) {
      return res.status(err.status).json({ success: false, message: err.message });
    }
    next(err);
  }
}

/**
 * GET /api/reservation/today/status
 * Vérifie si l'étudiant a réservé aujourd'hui
 */
async function todayStatus(req, res, next) {
  try {
    const hasReserved = await hasReservationToday(req.user.studentId);
    return res.json({ success: true, hasReservation: hasReserved });
  } catch (err) {
    next(err);
  }
}

/**
 * GET /api/history/:studentId
 * Historique des repas — l'étudiant ne peut accéder qu'à son propre historique
 */
async function history(req, res, next) {
  try {
    const { studentId } = req.params;
    if (studentId !== req.user.studentId) {
      return res.status(403).json({ success: false, message: 'Accès refusé.' });
    }

    const limit = Math.min(parseInt(req.query.limit) || 30, 100);
    const meals = await getMealHistory(studentId, limit);
    return res.json({ success: true, meals, count: meals.length });
  } catch (err) {
    next(err);
  }
}

module.exports = { reserve, todayStatus, history };
