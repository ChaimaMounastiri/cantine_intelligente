// src/services/adminService.js
const { getFirestore } = require('../config/firebase');
const bcrypt = require('bcryptjs');

/**
 * Get all reservations for today
 */
async function getTodayReservations() {
  const db = getFirestore();
  const today = new Date().toISOString().substring(0, 10);
  
  const snap = await db.collection('reservations')
    .where('date', '==', today)
    .where('status', '==', 'confirmed')
    .get();

  return snap.docs.map(doc => ({ id: doc.id, ...doc.data() }));
}

/**
 * Get all students (with data normalization)
 */
async function getAllStudents() {
  const db = getFirestore();
  const snap = await db.collection('students').get();
  
  return snap.docs.map(doc => {
    const data = doc.data();
    const cleanData = {};
    
    // Nettoyage des noms de champs (enlève les espaces comme "studentId ")
    Object.keys(data).forEach(key => {
      cleanData[key.trim()] = data[key];
    });

    return {
      id: doc.id,
      fullName: cleanData.fullName || cleanData.name || 'Sans nom',
      studentId: cleanData.studentId || cleanData.code || 'N/A',
      rfidUid: cleanData.rfidUid || 'Pas de badge',
      balance: parseFloat(cleanData.balance) || 0,
      class: cleanData.class || cleanData.class_ || cleanData.studentClass || '',
      isCardValid: cleanData.isCardValid !== false && String(cleanData.isCardValid).trim().toLowerCase() !== 'false',
    };
  });
}

/**
 * Register a new student
 */
async function createStudent(studentData) {
  const db = getFirestore();
  
  // Hash the PIN (default to 1234 if not provided)
  const pin = studentData.pin || '1234';
  const pinHash = await bcrypt.hash(pin, 10);

  const docData = {
    fullName: studentData.fullName,
    studentId: studentData.studentId,
    rfidUid: studentData.rfidUid,
    class: studentData.class || '',
    balance: parseFloat(studentData.balance) || 0.0,
    isCardValid: true,
    pinHash,
    createdAt: new Date().toISOString(),
    updatedAt: new Date().toISOString()
  };

  const ref = await db.collection('students').add(docData);
  return { id: ref.id, ...docData };
}

/**
 * Update a student
 */
async function updateStudent(id, studentData) {
  const db = getFirestore();
  
  // Filtrer les valeurs undefined pour éviter les erreurs Firestore
  const cleanData = {};
  Object.keys(studentData).forEach(key => {
    if (studentData[key] !== undefined) {
      cleanData[key] = studentData[key];
    }
  });

  const updateData = { ...cleanData, updatedAt: new Date().toISOString() };
  
  // Si un nouveau PIN est fourni, on le hashe
  if (cleanData.pin) {
    updateData.pinHash = await bcrypt.hash(cleanData.pin, 10);
    delete updateData.pin;
  }

  // Utilisation de set avec merge: true pour être plus robuste
  // Cela évite l'erreur "No document to update"
  await db.collection('students').doc(id.trim()).set(updateData, { merge: true });
  return { id, ...updateData };
}

/**
 * Delete a student
 */
async function deleteStudent(id) {
  const db = getFirestore();
  await db.collection('students').doc(id).delete();
}

module.exports = {
  getTodayReservations,
  getAllStudents,
  createStudent,
  deleteStudent,
  updateStudent
};
