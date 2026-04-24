// src/services/reservationService.js

const { getFirestore } = require('../config/firebase');
const { v4: uuidv4 } = require('uuid');

function todayDate() {
  return new Date().toISOString().substring(0, 10);
}

/**
 * Vérifie si l'étudiant a déjà réservé aujourd'hui
 */
async function hasReservationToday(studentId) {
  const db = getFirestore();
  const snap = await db
    .collection('reservations')
    .where('studentId', '==', studentId)
    .where('date', '==', todayDate())
    .where('status', '==', 'confirmed')
    .limit(1)
    .get();
  return !snap.empty;
}

/**
 * Crée une réservation avec transaction atomique :
 *  1. Vérifie le solde
 *  2. Débite le solde
 *  3. Crée la réservation
 *  4. Enregistre dans l'historique
 */
async function createReservation({ studentId, menu, type, currentBalance }) {
  const db = getFirestore();

  if (currentBalance < menu.price) {
    throw Object.assign(new Error('Solde insuffisant pour cette réservation.'), { status: 400 });
  }

  const alreadyReserved = await hasReservationToday(studentId);
  if (alreadyReserved) {
    throw Object.assign(new Error('Vous avez déjà réservé pour aujourd\'hui.'), { status: 409 });
  }

  const newBalance = parseFloat((currentBalance - menu.price).toFixed(2));
  const now = new Date().toISOString();

  const reservationId = uuidv4();
  const historyId = uuidv4();

  await db.runTransaction(async (tx) => {
    const studentRef = db.collection('students').doc(studentId);
    const studentDoc = await tx.get(studentRef);

    if (!studentDoc.exists) throw new Error('Étudiant introuvable.');

    const liveBalance = studentDoc.data().balance;
    if (liveBalance < menu.price) {
      throw Object.assign(new Error('Solde insuffisant (vérification en temps réel).'), { status: 400 });
    }

    // 1. Débiter le solde
    tx.update(studentRef, {
      balance: parseFloat((liveBalance - menu.price).toFixed(2)),
      updatedAt: now,
    });

    // 2. Créer la réservation
    tx.set(db.collection('reservations').doc(reservationId), {
      id: reservationId,
      studentId,
      menuId: menu.id,
      menuName: menu.mainDish,
      date: menu.date,
      type,
      status: 'confirmed',
      served: false, // Nouveau : Pas encore servi
      amount: menu.price,
      createdAt: now,
    });

    // 3. Historique repas
    tx.set(db.collection('meal_history').doc(historyId), {
      id: historyId,
      studentId,
      menuName: menu.mainDish,
      type,
      amount: menu.price,
      balanceBefore: liveBalance,
      balanceAfter: parseFloat((liveBalance - menu.price).toFixed(2)),
      dateTime: now,
    });
  });

  return {
    reservationId,
    newBalance,
    menuName: menu.mainDish,
    type,
    date: menu.date,
  };
}

/**
 * Récupère l'historique des repas d'un étudiant
 */
async function getMealHistory(studentId, limit = 30) {
  const db = getFirestore();
  const snap = await db
    .collection('meal_history')
    .where('studentId', '==', studentId)
    .orderBy('dateTime', 'desc')
    .limit(limit)
    .get();

  return snap.docs.map((d) => ({ id: d.id, ...d.data() }));
}

/**
 * Marque une réservation comme consommée (l'étudiant est passé à la cantine)
 */
async function consumeReservation(studentId) {
  const db = getFirestore();
  const today = new Date().toISOString().substring(0, 10);
  
  const snap = await db.collection('reservations')
    .where('studentId', '==', studentId)
    .where('date', '==', today)
    .where('status', '==', 'confirmed')
    .limit(1)
    .get();

  if (!snap.empty) {
    await snap.docs[0].ref.update({
      served: true,
      servedAt: new Date().toISOString()
    });
    return true;
  }
  return false;
}

module.exports = { createReservation, hasReservationToday, getMealHistory, consumeReservation };
