// src/services/rechargeService.js

const { getFirestore } = require('../config/firebase');
const { v4: uuidv4 } = require('uuid');

const VALID_AMOUNTS = [5, 10, 20, 50];

/**
 * Recharge le solde d'un étudiant avec transaction atomique
 */
async function rechargeBalance({ studentId, amount, paymentMethod }) {
  const db = getFirestore();

  if (!VALID_AMOUNTS.includes(Number(amount))) {
    throw Object.assign(
      new Error(`Montant invalide. Valeurs acceptées : ${VALID_AMOUNTS.join(', ')} DT`),
      { status: 400 }
    );
  }

  const now = new Date().toISOString();
  const rechargeId = uuidv4();
  let newBalance;

  await db.runTransaction(async (tx) => {
    const studentRef = db.collection('students').doc(studentId);
    const studentDoc = await tx.get(studentRef);

    if (!studentDoc.exists) throw new Error('Étudiant introuvable.');

    const currentBalance = studentDoc.data().balance || 0;
    newBalance = parseFloat((currentBalance + Number(amount)).toFixed(2));

    tx.update(studentRef, { balance: newBalance, updatedAt: now });

    tx.set(db.collection('recharges').doc(rechargeId), {
      id: rechargeId,
      studentId,
      amount: Number(amount),
      balanceBefore: currentBalance,
      balanceAfter: newBalance,
      paymentMethod,
      status: 'completed',
      createdAt: now,
    });
  });

  return { rechargeId, newBalance, amount: Number(amount) };
}

/**
 * Historique des recharges d'un étudiant
 */
async function getRechargeHistory(studentId, limit = 20) {
  const db = getFirestore();
  const snap = await db
    .collection('recharges')
    .where('studentId', '==', studentId)
    .orderBy('createdAt', 'desc')
    .limit(limit)
    .get();
  return snap.docs.map((d) => ({ id: d.id, ...d.data() }));
}

module.exports = { rechargeBalance, getRechargeHistory };
