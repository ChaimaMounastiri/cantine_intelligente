// src/services/rfidService.js
// Traitement des scans RFID provenant de l'ESP32

const { getFirestore, getRtdb } = require('../config/firebase');
const { getStudentByRfid } = require('./studentService');

/**
 * Traite un scan RFID reçu de l'ESP32 via POST /api/rfid/scan
 * 1. Cherche l'étudiant par UID
 * 2. Contrôle la barrière via Firebase RTDB
 * 3. Marque le scan comme traité dans RTDB
 * 4. Notifie les clients WebSocket connectés
 *
 * @param {string} rfidUid - UID de la carte RFID
 * @param {Function} broadcastWs - fonction pour diffuser aux clients WebSocket
 */
async function processRfidScan(rfidUid, broadcastWs) {
  console.log(`[RFID] Début du traitement - UID: ${rfidUid}`);
  const student = await getStudentByRfid(rfidUid);
  console.log(`[RFID] Étudiant trouvé: ${student ? student.fullName : 'AUCUN'}`);
  
  const now = new Date().toISOString();

  const result = {
    rfidUid,
    timestamp: now,
    authorized: false,
    student: null,
    reason: null,
  };

  if (!student) {
    result.reason = 'UNKNOWN_CARD';
    // await sendGateControl(false); // DÉSACTIVÉ POUR TEST
  } else if (!student.isCardValid) {
    result.reason = 'CARD_INVALID';
    result.student = sanitizeStudent(student);
    // await sendGateControl(false); // DÉSACTIVÉ POUR TEST
  } else if (student.balance < 0) {
    result.reason = 'INSUFFICIENT_BALANCE';
    result.student = sanitizeStudent(student);
    // await sendGateControl(false); // DÉSACTIVÉ POUR TEST
  } else {
    // VÉRIFICATION DE LA RÉSERVATION DU JOUR
    const { hasReservationToday, consumeReservation } = require('./reservationService');
    const hasReservation = await hasReservationToday(student.id);
    
    if (!hasReservation) {
      result.authorized = false;
      result.reason = 'NO_RESERVATION';
      result.student = sanitizeStudent(student);
    } else {
      result.authorized = true;
      result.reason = 'ACCESS_GRANTED';
      result.student = sanitizeStudent(student);
      
      // Marquer comme consommé pour le dashboard admin
      await consumeReservation(student.id);
      
      // await sendGateControl(true); // DÉSACTIVÉ POUR TEST
    }

    // Fermer la barrière après 4 secondes (si activé)
    // setTimeout(() => sendGateControl(false), 4000); 
  }

  // Marquer scan comme traité dans RTDB
  // await markScanProcessed(rfidUid, result); // DÉSACTIVÉ POUR TEST

  // Notifier les clients WebSocket (app Flutter)
  if (broadcastWs) {
    console.log('[RFID] Envoi WebSocket...');
    broadcastWs({ type: 'RFID_SCAN', data: result });
  }

  console.log('[RFID] Traitement terminé.');
  return result;
}

/**
 * Envoie une commande à la barrière via Firebase RTDB
 */
async function sendGateControl(open) {
  try {
    const db = getRtdb();
    await db.ref('gate_control').set({
      open,
      timestamp: new Date().toISOString(),
    });
  } catch (error) {
    console.warn('[RFID] Erreur RTDB (Barrière) : Probablement non configurée.');
  }
}

/**
 * Marque le scan comme traité dans RTDB pour éviter le retraitement
 */
async function markScanProcessed(rfidUid, result) {
  try {
    const db = getRtdb();
    await db.ref('rfid_scan').update({
      processed: true,
      processedAt: new Date().toISOString(),
      authorized: result.authorized,
      reason: result.reason,
    });
  } catch (error) {
    // On ignore silencieusement pour ne pas bloquer le scan
  }
}

/**
 * Retourne uniquement les champs sûrs de l'étudiant
 */
function sanitizeStudent(student) {
  return {
    id: student.id,
    fullName: student.fullName,
    studentId: student.studentId,
    class: student.class_,
    balance: student.balance,
    isCardValid: student.isCardValid,
    avatarUrl: student.avatarUrl || '',
  };
}

module.exports = { processRfidScan, sendGateControl };
