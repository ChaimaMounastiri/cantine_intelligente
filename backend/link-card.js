// backend/link-card.js
// Utilisation : node link-card.js <VOTRE_UID_RFID>

const { initFirebase, getFirestore } = require('./src/config/firebase');
require('dotenv').config();

async function linkCard() {
  const uid = process.argv[2];
  if (!uid) {
    console.error("Erreur : Veuillez fournir l'UID de la carte (ex: A3F2B1C4)");
    process.exit(1);
  }

  initFirebase();
  const db = getFirestore();
  const collection = 'students';

  try {
    // Récupérer le premier étudiant pour le test
    const snap = await db.collection(collection).limit(1).get();
    
    if (snap.empty) {
      console.error("Aucun étudiant trouvé dans la collection 'students'.");
      process.exit(1);
    }

    const studentDoc = snap.docs[0];
    await studentDoc.ref.update({
      rfidUid: uid.toUpperCase(),
      isCardValid: true
    });

    console.log(`\n✅ Succès ! La carte ${uid.toUpperCase()} est maintenant liée à l'étudiant : ${studentDoc.data().fullName}`);
    process.exit(0);
  } catch (error) {
    console.error("Erreur lors de la mise à jour :", error);
    process.exit(1);
  }
}

linkCard();
