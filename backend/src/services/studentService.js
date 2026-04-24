// src/services/studentService.js
// Logique métier étudiants — accès Firestore

const { getFirestore } = require('../config/firebase');

const COLLECTION = 'students';

/**
 * Récupère un étudiant par son UID RFID
 */
async function getStudentByRfid(rfidUid) {
  const db = getFirestore();
  const snap = await db
    .collection(COLLECTION)
    .where('rfidUid', '==', rfidUid)
    .limit(1)
    .get();

  if (snap.empty) return null;
  const doc = snap.docs[0];
  const data = doc.data();
  
  // Normalisation agressive pour corriger TOUTES les erreurs de saisie (espaces dans les noms de champs, types, etc.)
  const cleanData = {};
  Object.keys(data).forEach(key => {
    cleanData[key.trim()] = data[key];
  });

  const normalized = {
    id: doc.id,
    ...cleanData,
    fullName: String(cleanData.fullName || '').trim(),
    studentId: String(cleanData.studentId || '').trim(),
    balance: parseFloat(cleanData.balance) || 0,
    isCardValid: cleanData.isCardValid !== false && 
                 String(cleanData.isCardValid).trim().toLowerCase() !== 'false'
  };

  return normalized;
}

/**
 * Récupère un étudiant par son ID Firestore
 */
async function getStudentById(studentId) {
  const db = getFirestore();
  const doc = await db.collection(COLLECTION).doc(studentId).get();
  if (!doc.exists) return null;
  return { id: doc.id, ...doc.data() };
}

/**
 * Récupère un étudiant par son code étudiant (pour login)
 */
async function getStudentByCode(studentCode) {
  const db = getFirestore();
  // Chercher avec 'studentId' ET 'studentId ' pour être sûr
  let snap = await db.collection(COLLECTION).where('studentId', '==', studentCode).limit(1).get();
  
  if (snap.empty) {
    snap = await db.collection(COLLECTION).where('studentId ', '==', studentCode).limit(1).get();
  }

  if (snap.empty) return null;
  const doc = snap.docs[0];
  const data = doc.data();
  
  // Normalisation agressive pour corriger TOUTES les erreurs de saisie (espaces dans les noms de champs, types, etc.)
  const cleanData = {};
  Object.keys(data).forEach(key => {
    cleanData[key.trim()] = data[key];
  });

  const normalized = {
    id: doc.id,
    ...cleanData,
    fullName: String(cleanData.fullName || '').trim(),
    studentId: String(cleanData.studentId || '').trim(),
    balance: parseFloat(cleanData.balance) || 0,
    isCardValid: cleanData.isCardValid !== false && 
                 String(cleanData.isCardValid).trim().toLowerCase() !== 'false'
  };

  return normalized;
}

/**
 * Met à jour le solde d'un étudiant (via transaction Firestore)
 */
async function updateBalance(studentId, newBalance) {
  const db = getFirestore();
  await db.collection(COLLECTION).doc(studentId).update({
    balance: newBalance,
    updatedAt: new Date().toISOString(),
  });
}

/**
 * Met à jour le token FCM d'un étudiant
 */
async function updateFcmToken(studentId, fcmToken) {
  const db = getFirestore();
  await db.collection(COLLECTION).doc(studentId).update({ fcmToken });
}

module.exports = {
  getStudentByRfid,
  getStudentById,
  getStudentByCode,
  updateBalance,
  updateFcmToken,
};
