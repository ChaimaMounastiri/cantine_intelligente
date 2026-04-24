// src/controllers/authController.js

const { getStudentByCode, getStudentById } = require('../services/studentService');
const { generateToken } = require('../middleware/auth');
const bcrypt = require('bcryptjs');

/**
 * POST /api/auth/login
 * Body: { studentCode: "2024001", pin: "1234" }
 */
async function login(req, res, next) {
  try {
    const { studentCode, pin } = req.body;

    if (!studentCode || !pin) {
      return res.status(400).json({ success: false, message: 'Code étudiant et PIN requis.' });
    }

    console.log(`[Auth] Tentative de connexion pour : "${studentCode}"`);
    
    // DEBUG: Lister tous les étudiants pour voir ce qui est lu
    const { getFirestore } = require('../config/firebase');
    const allStudents = await getFirestore().collection('students').get();
    console.log(`[Auth] Nombre d'étudiants trouvés dans Firestore : ${allStudents.size}`);
    allStudents.docs.forEach(doc => {
      const data = doc.data();
      console.log(` - Document ID: ${doc.id}`);
      console.log(`   Champs disponibles : ${Object.keys(data).join(', ')}`);
      console.log(`   Valeur de studentId: "${data.studentId}"`);
    });

    const student = await getStudentByCode(studentCode.trim());

    if (!student) {
      console.warn(`[Auth] Étudiant non trouvé dans Firestore pour le code : "${studentCode}"`);
      return res.status(401).json({ success: false, message: 'Identifiants incorrects.' });
    }

    console.log(`[Auth] Étudiant trouvé : ${student.fullName}`);

    // Vérifier le PIN (hashé en bcrypt dans Firestore)
    const pinHash = student.pinHash || '';
    const pinValid = pinHash ? await bcrypt.compare(pin, pinHash) : pin === '1234'; // PIN par défaut pour la démo

    if (!pinValid) {
      console.warn(`[Auth] PIN invalide pour : ${student.fullName}`);
      return res.status(401).json({ success: false, message: 'Identifiants incorrects.' });
    }

    console.log(`[Auth] Connexion réussie pour : ${student.fullName}`);

    if (!student.isCardValid) {
      return res.status(403).json({ success: false, message: 'Carte désactivée. Contactez l\'administrateur.' });
    }

    const token = generateToken(student);

    return res.json({
      success: true,
      token,
      student: {
        id: student.id,
        fullName: student.fullName,
        studentId: student.studentId,
        class: student.studentClass || student.class || student.class_ || '',
        balance: student.balance,
        isCardValid: student.isCardValid,
        rfidUid: student.rfidUid,
        avatarUrl: student.avatarUrl || '',
      },
    });
  } catch (err) {
    next(err);
  }
}

/**
 * GET /api/auth/me
 * Retourne le profil de l'étudiant connecté
 */
async function me(req, res, next) {
  try {
    const student = await getStudentById(req.user.studentId);
    if (!student) {
      return res.status(404).json({ success: false, message: 'Étudiant introuvable.' });
    }

    return res.json({
      success: true,
      student: {
        id: student.id,
        fullName: student.fullName,
        studentId: student.studentId,
        class: student.studentClass || student.class || student.class_ || '',
        balance: student.balance,
        isCardValid: student.isCardValid,
        rfidUid: student.rfidUid,
        avatarUrl: student.avatarUrl || '',
      },
    });
  } catch (err) {
    next(err);
  }
}

/**
 * POST /api/auth/fcm-token
 * Enregistre le token FCM pour les notifications push
 */
async function updateFcmToken(req, res, next) {
  try {
    const { fcmToken } = req.body;
    if (!fcmToken) return res.status(400).json({ success: false, message: 'fcmToken requis.' });

    const { updateFcmToken: doUpdate } = require('../services/studentService');
    await doUpdate(req.user.studentId, fcmToken);

    return res.json({ success: true, message: 'Token FCM mis à jour.' });
  } catch (err) {
    next(err);
  }
}

module.exports = { login, me, updateFcmToken };
