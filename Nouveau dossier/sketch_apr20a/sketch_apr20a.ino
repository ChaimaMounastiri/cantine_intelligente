#include <SPI.h>
#include <MFRC522.h>
#include <WiFi.h>
#include <HTTPClient.h>
#include <ESP32Servo.h>

#define SS_PIN 5
#define RST_PIN 22
#define SERVO_PIN 13
#define BUZZER_PIN 21

const char* ssid = "Redmi 10";
const char* password = "hayfa124";
const char* serverUrl = "http://192.168.252.5:3000/api/rfid/scan";
const char* espSecret = "esp32_rfid_secret_123";

MFRC522 mfrc522(SS_PIN, RST_PIN);
Servo myServo;

void bip(int frequence, int dureeMs) {
  long halfPeriod = 1000000 / frequence / 2;
  long startTime = millis();
  while (millis() - startTime < dureeMs) {
    digitalWrite(BUZZER_PIN, HIGH);
    delayMicroseconds(halfPeriod);
    digitalWrite(BUZZER_PIN, LOW);
    delayMicroseconds(halfPeriod);
  }
}

void reinitialiserLecteur() {
  mfrc522.PICC_HaltA();
  mfrc522.PCD_StopCrypto1();
  delay(100);
  mfrc522.PCD_Reset();   // Reset complet du chip
  delay(100);
  mfrc522.PCD_Init();    // Redémarrage propre
  delay(100);
  Serial.println("--- Lecteur prêt pour prochain scan ---");
}

void setup() {
  Serial.begin(115200);
  SPI.begin(18, 19, 23, 5);
  mfrc522.PCD_Init();
  
  myServo.attach(SERVO_PIN);
  myServo.write(0);
  
  pinMode(BUZZER_PIN, OUTPUT);
  digitalWrite(BUZZER_PIN, LOW);

  WiFi.begin(ssid, password);
  Serial.print("Connexion WiFi...");
  while (WiFi.status() != WL_CONNECTED) { delay(500); Serial.print("."); }
  Serial.println("\nWiFi connecté !");
  bip(1200, 100);
  Serial.println("Système prêt !");
}

void loop() {
  if (WiFi.status() != WL_CONNECTED) {
    WiFi.begin(ssid, password);
    delay(1000);
    return;
  }

  if (!mfrc522.PICC_IsNewCardPresent() || !mfrc522.PICC_ReadCardSerial()) {
    return;
  }

  // Lire l'UID
  String uid = "";
  for (byte i = 0; i < mfrc522.uid.size; i++) {
    uid += String(mfrc522.uid.uidByte[i] < 0x10 ? "0" : "");
    uid += String(mfrc522.uid.uidByte[i], HEX);
  }
  uid.toUpperCase();
  Serial.println("Carte : " + uid);

  // Envoyer au serveur
  HTTPClient http;
  http.begin(serverUrl);
  http.addHeader("Content-Type", "application/json");
  http.addHeader("X-ESP32-Secret", espSecret);

  int httpCode = http.POST("{\"uid\":\"" + uid + "\"}");

  if (httpCode > 0) {
    String response = http.getString();
    Serial.println("Serveur : " + response);

    if (response.indexOf("\"authorized\":true") != -1) {
      Serial.println("ACCÈS AUTORISÉ");
      bip(1000, 150); delay(50); bip(1500, 200);
      
      myServo.write(90);  // Ouvre
      delay(3000);        // Attend 3 secondes
      myServo.write(0);   // Ferme
      delay(500);         // Stabilisation
      
    } else {
      Serial.println("ACCÈS REFUSÉ");
      bip(300, 600);
    }
  } else {
    Serial.println("Erreur HTTP: " + String(httpCode));
    bip(300, 600);
  }
  http.end();

  // RÉINITIALISATION APRÈS que le servo a fini (très important !)
  reinitialiserLecteur();
}
