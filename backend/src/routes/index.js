// src/routes/index.js
// Toutes les routes de l'API

const express = require('express');
const router = express.Router();

const { authMiddleware } = require('../middleware/auth');
const authCtrl = require('../controllers/authController');
const rfidCtrl = require('../controllers/rfidController');
const menuCtrl = require('../controllers/menuController');
const reservationCtrl = require('../controllers/reservationController');
const rechargeCtrl = require('../controllers/rechargeController');
const adminCtrl = require('../controllers/adminController'); // New

// ─── Santé de l'API ───────────────────────────────────────────────────────
router.get('/health', (req, res) => {
  res.json({ success: true, status: 'ok', timestamp: new Date().toISOString() });
});

// ─── Auth ─────────────────────────────────────────────────────────────────
// POST /api/auth/login         — Connexion étudiant
// GET  /api/auth/me            — Profil étudiant connecté
// POST /api/auth/fcm-token     — Enregistrer token FCM
router.post('/auth/login', authCtrl.login);
router.get('/auth/me', authMiddleware, authCtrl.me);
router.post('/auth/fcm-token', authMiddleware, authCtrl.updateFcmToken);

// ─── RFID (depuis ESP32) ──────────────────────────────────────────────────
// POST /api/rfid/scan          — Scan carte RFID (ESP32 → serveur)
// POST /api/rfid/gate          — Contrôle barrière (admin)
router.post('/rfid/scan', rfidCtrl.handleScan);
router.post('/rfid/gate', authMiddleware, rfidCtrl.controlGate);

// ─── Menu ─────────────────────────────────────────────────────────────────
// GET  /api/menu/today         — Menu du jour
// POST /api/menu               — Créer/modifier menu (admin)
router.get('/menu/today', menuCtrl.todayMenu); // Removed authMiddleware
router.post('/menu', menuCtrl.createOrUpdateMenu); // Removed authMiddleware for admin

// ─── Réservations ────────────────────────────────────────────────────────
// POST /api/reservation        — Créer une réservation
// GET  /api/reservation/today/status — A-t-il déjà réservé ?
router.post('/reservation', authMiddleware, reservationCtrl.reserve);
router.get('/reservation/today/status', authMiddleware, reservationCtrl.todayStatus);

// ─── Historique des repas ─────────────────────────────────────────────────
// GET  /api/history/:studentId — Historique repas d'un étudiant
router.get('/history/:studentId', authMiddleware, reservationCtrl.history);

// ─── Recharge ─────────────────────────────────────────────────────────────
// POST /api/recharge           — Recharger le solde
// GET  /api/recharge/history   — Historique des recharges
router.post('/recharge', authMiddleware, rechargeCtrl.recharge);
router.get('/recharge/history', authMiddleware, rechargeCtrl.history);

// ─── Admin Dashboard ──────────────────────────────────────────────────────
// GET  /api/admin/reservations — List all today's reservations
// GET  /api/admin/students     — List all students
// POST /api/admin/students     — Register new student
// DELETE /api/admin/students/:id — Delete student
// Note: Auth removed for admin dashboard access
router.get('/admin/reservations', adminCtrl.getTodayReservations);
router.get('/admin/students', adminCtrl.getAllStudents);
router.post('/admin/students', adminCtrl.registerStudent);
router.put('/admin/students/:id', adminCtrl.updateStudent);
router.delete('/admin/students/:id', adminCtrl.deleteStudent);

module.exports = router;
