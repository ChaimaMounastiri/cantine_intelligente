// src/middleware/auth.js
// Middleware d'authentification JWT

const jwt = require('jsonwebtoken');

/**
 * Middleware : vérifie le token JWT dans le header Authorization
 * Header attendu : Authorization: Bearer <token>
 */
function authMiddleware(req, res, next) {
  const authHeader = req.headers['authorization'];
  if (!authHeader || !authHeader.startsWith('Bearer ')) {
    return res.status(401).json({ success: false, message: 'Token manquant ou invalide.' });
  }

  const token = authHeader.split(' ')[1];
  try {
    const payload = jwt.verify(token, process.env.JWT_SECRET);
    req.user = payload; // { studentId, studentCode, iat, exp }
    next();
  } catch (err) {
    return res.status(401).json({ success: false, message: 'Token expiré ou invalide.' });
  }
}

/**
 * Génère un JWT pour un étudiant
 */
function generateToken(student) {
  return jwt.sign(
    {
      studentId: student.id,
      studentCode: student.studentId,
      rfidUid: student.rfidUid,
    },
    process.env.JWT_SECRET,
    { expiresIn: process.env.JWT_EXPIRES_IN || '7d' }
  );
}

module.exports = { authMiddleware, generateToken };
