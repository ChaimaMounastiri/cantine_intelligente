# CantineRFID — Application Flutter

Application mobile Flutter pour la gestion de cantine scolaire avec système RFID.

---

## Architecture technique

```
Flutter App ──► Firebase (Firestore + RTDB + Auth + FCM)
                     ▲
ESP32 + RC522 ───────┘ (via WiFi → Firebase RTDB)
```

---

## Structure du projet

```
lib/
├── main.dart
├── theme/
│   └── app_theme.dart
├── models/
│   ├── student.dart
│   └── menu.dart
├── providers/
│   ├── student_provider.dart
│   └── menu_provider.dart
├── services/
│   ├── firebase_service.dart
│   └── notification_service.dart
├── screens/
│   ├── splash_screen.dart
│   ├── dashboard_screen.dart
│   ├── scan_screen.dart
│   ├── menu_screen.dart
│   ├── history_screen.dart
│   └── recharge_screen.dart
└── widgets/
    ├── balance_hero_card.dart
    └── quick_action_card.dart
```

---

## Configuration Firebase

### 1. Créer le projet Firebase
- Aller sur https://console.firebase.google.com
- Créer un projet "cantine-rfid"
- Activer : Firestore, Realtime Database, Authentication, Cloud Messaging

### 2. Collections Firestore

```
students/
  {studentId}/
    rfidUid: "A3F2B1C4"         # UID de la carte RFID
    fullName: "Ahmed Ben Salem"
    studentId: "2024001"
    class: "L3 Informatique"
    balance: 18.50
    isCardValid: true
    avatarUrl: ""

daily_menus/
  {menuId}/
    date: "2026-04-05"
    mainDish: "Couscous agneau"
    side: "Salade + pain"
    dessert: "Yaourt + fruit"
    price: 2.00
    isAvailable: true
    availableFrom: "10:00"

meal_history/
  {histId}/
    studentId: "..."
    menuName: "Couscous agneau"
    type: "sur_place"           # ou "emporter"
    amount: 2.00
    balanceBefore: 20.50
    balanceAfter: 18.50
    dateTime: "2026-04-05T12:14:00"

reservations/
  {reservId}/
    studentId: "..."
    menuId: "..."
    date: "2026-04-05"
    type: "sur_place"
    status: "confirmed"         # confirmed | cancelled | used
    createdAt: "..."

recharges/
  {rechargeId}/
    studentId: "..."
    amount: 10.00
    balanceBefore: 8.50
    balanceAfter: 18.50
    paymentMethod: "Carte bancaire"
    createdAt: "..."
    status: "completed"
```

### 3. Realtime Database (ESP32 ↔ App)

```json
{
  "rfid_scan": {
    "uid": "A3F2B1C4",
    "timestamp": "2026-04-05T12:14:00",
    "processed": false
  },
  "gate_control": {
    "open": true,
    "timestamp": "2026-04-05T12:14:01"
  }
}
```

### 4. Règles Firestore (développement)

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /students/{uid} {
      allow read, write: if request.auth != null && request.auth.uid == uid;
    }
    match /daily_menus/{doc} {
      allow read: if request.auth != null;
    }
    match /meal_history/{doc} {
      allow read, write: if request.auth != null;
    }
    match /reservations/{doc} {
      allow read, write: if request.auth != null;
    }
    match /recharges/{doc} {
      allow read, write: if request.auth != null;
    }
  }
}
```

---

## Code ESP32 (Arduino/C++)

```cpp
#include <WiFi.h>
#include <FirebaseESP32.h>
#include <SPI.h>
#include <MFRC522.h>

// Configuration WiFi
const char* WIFI_SSID = "VOTRE_WIFI";
const char* WIFI_PASSWORD = "VOTRE_MOT_DE_PASSE";

// Configuration Firebase
#define FIREBASE_HOST "votre-projet.firebaseio.com"
#define FIREBASE_AUTH "VOTRE_DATABASE_SECRET"

// Pins RFID RC522
#define SS_PIN  5
#define RST_PIN 27
#define RELAY_PIN 26   // Pin pour la barrière/solénoïde

MFRC522 rfid(SS_PIN, RST_PIN);
FirebaseData fbdo;
FirebaseConfig config;
FirebaseAuth auth;

void setup() {
  Serial.begin(115200);
  SPI.begin();
  rfid.PCD_Init();
  pinMode(RELAY_PIN, OUTPUT);
  digitalWrite(RELAY_PIN, LOW);

  // Connexion WiFi
  WiFi.begin(WIFI_SSID, WIFI_PASSWORD);
  while (WiFi.status() != WL_CONNECTED) {
    delay(500);
    Serial.print(".");
  }
  Serial.println("\nWiFi connecté !");

  // Configuration Firebase
  config.host = FIREBASE_HOST;
  config.signer.tokens.legacy_token = FIREBASE_AUTH;
  Firebase.begin(&config, &auth);
  Firebase.reconnectWiFi(true);

  // Écouter les commandes de barrière
  listenGateControl();
}

void loop() {
  // Vérifier si une carte est présente
  if (!rfid.PICC_IsNewCardPresent() || !rfid.PICC_ReadCardSerial()) {
    // Vérifier commandes barrière en attente
    checkGateControl();
    delay(100);
    return;
  }

  // Lire l'UID de la carte
  String uid = "";
  for (byte i = 0; i < rfid.uid.size; i++) {
    uid += String(rfid.uid.uidByte[i], HEX);
  }
  uid.toUpperCase();
  Serial.println("Carte détectée : " + uid);

  // Envoyer l'UID à Firebase RTDB
  String path = "/rfid_scan";
  FirebaseJson json;
  json.set("uid", uid);
  json.set("timestamp", getTimestamp());
  json.set("processed", false);

  if (Firebase.setJSON(fbdo, path, json)) {
    Serial.println("UID envoyé à Firebase !");
    // Feedback sonore/visuel : LED verte ou buzzer
    signalScan();
  } else {
    Serial.println("Erreur Firebase : " + fbdo.errorReason());
  }

  rfid.PICC_HaltA();
  rfid.PCD_StopCrypto1();
  delay(2000); // Anti-rebond
}

void checkGateControl() {
  if (Firebase.getBool(fbdo, "/gate_control/open")) {
    bool shouldOpen = fbdo.boolData();
    digitalWrite(RELAY_PIN, shouldOpen ? HIGH : LOW);
  }
}

void signalScan() {
  // Exemple : LED verte flash
  // pinMode(LED_PIN, OUTPUT);
  // digitalWrite(LED_PIN, HIGH); delay(200); digitalWrite(LED_PIN, LOW);
}

String getTimestamp() {
  // Retourner timestamp simple (utiliser NTP pour production)
  return String(millis());
}

void listenGateControl() {
  // Streaming Firebase pour commandes en temps réel
  // (utiliser FirebaseESP32 streaming API)
}
```

---

## Installation & démarrage

```bash
# 1. Cloner et installer les dépendances
flutter pub get

# 2. Configurer Firebase
# - Télécharger google-services.json → android/app/
# - Télécharger GoogleService-Info.plist → ios/Runner/

# 3. Lancer l'application
flutter run

# 4. Build release
flutter build apk --release      # Android
flutter build ios --release      # iOS
```

---

## Couleurs & design

| Couleur | Usage |
|---------|-------|
| 🟢 Vert (#1D9E75) | Carte valide, réservation confirmée, succès |
| 🔴 Rouge (#E24B4A) | Carte invalide, solde insuffisant, erreur |
| 🔵 Bleu (#378ADD) | Repas sur place, informations |
| 🟡 Ambre (#BA7517) | Alertes, rappels, à emporter |

---

## Notifications FCM (Cloud Functions)

```javascript
// functions/index.js
const functions = require('firebase-functions');
const admin = require('firebase-admin');
admin.initializeApp();

// Notification quand le solde descend sous 5 DT
exports.lowBalanceAlert = functions.firestore
  .document('students/{studentId}')
  .onUpdate(async (change, context) => {
    const before = change.before.data();
    const after = change.after.data();
    if (before.balance >= 5 && after.balance < 5) {
      const token = after.fcmToken;
      if (!token) return;
      await admin.messaging().send({
        token,
        notification: {
          title: '⚠️ Solde insuffisant',
          body: `Votre solde est de ${after.balance.toFixed(2)} DT. Rechargez votre compte.`,
        },
      });
    }
  });

// Rappel quotidien à 11h30 pour réserver
exports.dailyMenuReminder = functions.pubsub
  .schedule('30 11 * * 1-5')
  .timeZone('Africa/Tunis')
  .onRun(async () => {
    const students = await admin.firestore().collection('students').get();
    const messages = students.docs
      .filter(doc => doc.data().fcmToken)
      .map(doc => ({
        token: doc.data().fcmToken,
        notification: {
          title: '🍱 N\'oubliez pas de réserver !',
          body: 'Le menu du jour est disponible. Réservez avant 12h.',
        },
      }));
    await admin.messaging().sendEach(messages);
  });
```
