// src/config/firebase.js
// Initialisation Firebase Admin SDK (côté serveur uniquement)

const admin = require('firebase-admin');
const path = require('path');

let firebaseApp;

function initFirebase() {
  if (firebaseApp) return firebaseApp;

  let credential;

  // Option 1 : fichier JSON de clé de service (développement local)
  const serviceAccountPath = process.env.FIREBASE_SERVICE_ACCOUNT_PATH;
  if (serviceAccountPath) {
    try {
      const serviceAccount = require(path.resolve(serviceAccountPath));
      credential = admin.credential.cert(serviceAccount);
    } catch (e) {
      console.warn('[Firebase] Fichier service account non trouvé, utilisation des variables env.');
    }
  }

  // Option 2 : variables d'environnement (production / CI)
  if (!credential && process.env.FIREBASE_PROJECT_ID) {
    credential = admin.credential.cert({
      projectId: process.env.FIREBASE_PROJECT_ID,
      clientEmail: process.env.FIREBASE_CLIENT_EMAIL,
      privateKey: process.env.FIREBASE_PRIVATE_KEY?.replace(/\\n/g, '\n'),
    });
  }

  if (!credential) {
    throw new Error(
      'Firebase : aucune credential trouvée. Configurez FIREBASE_SERVICE_ACCOUNT_PATH ou les variables FIREBASE_PROJECT_ID/CLIENT_EMAIL/PRIVATE_KEY dans .env'
    );
  }

  firebaseApp = admin.initializeApp({
    credential,
    databaseURL: process.env.FIREBASE_DATABASE_URL,
  });

  console.log('[Firebase] Admin SDK initialisé avec succès.');
  return firebaseApp;
}

// Exporté une fois initialisé
let db, rtdb;

function getFirestore() {
  if (!db) {
    initFirebase();
    db = admin.firestore();
  }
  return db;
}

function getRtdb() {
  if (!rtdb) {
    initFirebase();
    rtdb = admin.database();
  }
  return rtdb;
}

module.exports = { initFirebase, getFirestore, getRtdb, admin };
