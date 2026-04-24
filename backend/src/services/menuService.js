// src/services/menuService.js

const { getFirestore } = require('../config/firebase');

const COLLECTION = 'daily_menus';

function todayDate() {
  return new Date().toISOString().substring(0, 10);
}

/**
 * Retourne le menu du jour (isAvailable=true)
 */
async function getTodayMenu() {
  const db = getFirestore();
  const today = todayDate();

  console.log(`[Menu] Recherche du menu pour la date : ${today}`);

  const snap = await db
    .collection(COLLECTION)
    .where('date', '==', today)
    .limit(1)
    .get();

  if (snap.empty) {
    console.log('[Menu] Aucun menu trouvé, retour au menu de démonstration.');
    return {
      id: 'menu_demo',
      date: today,
      mainDish: 'Couscous agneau aux légumes',
      side: 'Salade fraîche + pain',
      dessert: 'Yaourt + fruit de saison',
      price: 2.0,
      isAvailable: true,
      availableFrom: '10:00',
    };
  }

  const doc = snap.docs[0];
  console.log('[Menu] Menu trouvé en base !');
  return { id: doc.id, ...doc.data() };
}

/**
 * Crée ou met à jour un menu (usage admin)
 */
async function upsertMenu(menuData) {
  const db = getFirestore();
  
  // On cherche s'il existe déjà un menu pour cette date pour le modifier au lieu d'en créer un nouveau
  const existing = await db.collection(COLLECTION)
    .where('date', '==', menuData.date)
    .limit(1)
    .get();

  let ref;
  if (!existing.empty) {
    ref = db.collection(COLLECTION).doc(existing.docs[0].id);
  } else {
    ref = db.collection(COLLECTION).doc();
  }

  await ref.set({ ...menuData, id: ref.id }, { merge: true });
  return { id: ref.id, ...menuData };
}

module.exports = { getTodayMenu, upsertMenu };
