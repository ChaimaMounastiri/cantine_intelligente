const express = require('express');
const cors = require('cors');
const bodyParser = require('body-parser');
const WebSocket = require('ws');
const http = require('http');
const sqlite3 = require('sqlite3').verbose();

const app = express();
const server = http.createServer(app);
const wss = new WebSocket.Server({ server });

// Middleware
app.use(cors());
app.use(bodyParser.json());

// Base de données SQLite
const db = new sqlite3.Database('./cantine.db');

// Création des tables
db.serialize(() => {
  db.run(`
    CREATE TABLE IF NOT EXISTS eleves (
      uid TEXT PRIMARY KEY,
      nom TEXT,
      solde REAL,
      allergique INTEGER,
      regime TEXT,
      created_at DATETIME DEFAULT CURRENT_TIMESTAMP
    )
  `);
  
  db.run(`
    CREATE TABLE IF NOT EXISTS transactions (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      uid TEXT,
      menu_id INTEGER,
      prix REAL,
      timestamp DATETIME DEFAULT CURRENT_TIMESTAMP,
      FOREIGN KEY (uid) REFERENCES eleves(uid)
    )
  `);
  
  db.run(`
    CREATE TABLE IF NOT EXISTS menus (
      id INTEGER PRIMARY KEY,
      nom TEXT,
      prix REAL,
      ingredients TEXT,
      disponible INTEGER
    )
  `);
  
  // Insertion des données par défaut
  const stmt = db.prepare("INSERT OR IGNORE INTO eleves (uid, nom, solde, allergique, regime) VALUES (?, ?, ?, ?, ?)");
  stmt.run("11223344", "Alice Martin", 15.50, 0, "normal");
  stmt.run("AABBCCDD", "Thomas Petit", 8.25, 1, "sans_gluten");
  stmt.run("55667788", "Sarah Dubois", 22.00, 0, "normal");
  stmt.run("99AABBCC", "Lucas Bernard", 3.50, 0, "sans_porc");
  stmt.run("FFEEDDCC", "Emma Robert", 12.00, 1, "vegan");
  stmt.finalize();
});

// ==================== API ENDPOINTS ====================

// Récupérer un élève par UID
app.get('/api/eleve', (req, res) => {
  const { uid } = req.query;
  db.get("SELECT * FROM eleves WHERE uid = ?", [uid], (err, row) => {
    if (err) {
      res.status(500).json({ error: err.message });
      return;
    }
    if (row) {
      res.json({
        uid: row.uid,
        nom: row.nom,
        solde: row.solde,
        allergique: row.allergique === 1,
        regime: row.regime
      });
    } else {
      res.status(404).json({ error: "Élève non trouvé" });
    }
  });
});

// Créer une transaction
app.post('/api/transaction', (req, res) => {
  const { uid, menuId, prix } = req.body;
  
  db.run("INSERT INTO transactions (uid, menu_id, prix) VALUES (?, ?, ?)", 
    [uid, menuId, prix], 
    function(err) {
      if (err) {
        res.status(500).json({ error: err.message });
        return;
      }
      
      // Mettre à jour le solde
      db.run("UPDATE eleves SET solde = solde - ? WHERE uid = ?", [prix, uid]);
      
      // Notifier tous les clients WebSocket
      wss.clients.forEach(client => {
        if (client.readyState === WebSocket.OPEN) {
          client.send(JSON.stringify({
            type: 'transaction',
            uid: uid,
            menuId: menuId,
            prix: prix,
            timestamp: new Date().toISOString()
          }));
        }
      });
      
      res.json({ id: this.lastID, success: true });
    }
  );
});

// Recharger le solde
app.post('/api/recharge', (req, res) => {
  const { uid, montant } = req.body;
  
  db.run("UPDATE eleves SET solde = solde + ? WHERE uid = ?", [montant, uid], function(err) {
    if (err) {
      res.status(500).json({ error: err.message });
      return;
    }
    
    // Notifier les clients
    wss.clients.forEach(client => {
      if (client.readyState === WebSocket.OPEN) {
        client.send(JSON.stringify({
          type: 'recharge',
          uid: uid,
          montant: montant
        }));
      }
    });
    
    res.json({ success: true });
  });
});

// Récupérer les statistiques
app.get('/api/stats', (req, res) => {
  db.get(`
    SELECT 
      COUNT(*) as total_eleves,
      SUM(solde) as total_credits,
      (SELECT COUNT(*) FROM transactions WHERE date(timestamp) = date('now')) as transactions_aujourdhui
    FROM eleves
  `, (err, row) => {
    if (err) {
      res.status(500).json({ error: err.message });
      return;
    }
    res.json(row);
  });
});

// Récupérer l'historique des transactions
app.get('/api/transactions', (req, res) => {
  const { uid, limit = 50 } = req.query;
  let query = `
    SELECT t.*, e.nom 
    FROM transactions t 
    JOIN eleves e ON t.uid = e.uid 
    ORDER BY t.timestamp DESC 
    LIMIT ?
  `;
  let params = [limit];
  
  if (uid) {
    query = `
      SELECT t.*, e.nom 
      FROM transactions t 
      JOIN eleves e ON t.uid = e.uid 
      WHERE t.uid = ? 
      ORDER BY t.timestamp DESC 
      LIMIT ?
    `;
    params = [uid, limit];
  }
  
  db.all(query, params, (err, rows) => {
    if (err) {
      res.status(500).json({ error: err.message });
      return;
    }
    res.json(rows);
  });
});

// Liste des menus
app.get('/api/menus', (req, res) => {
  const menus = [
    { id: 1, nom: "Steak frites", prix: 4.50, ingredients: "Boeuf, pommes de terre", disponible: true },
    { id: 2, nom: "Poisson riz", prix: 4.00, ingredients: "Poisson, riz, legumes", disponible: true },
    { id: 3, nom: "Pizza veggie", prix: 3.50, ingredients: "Tomate, fromage, legumes", disponible: true },
    { id: 4, nom: "Salade vegan", prix: 3.00, ingredients: "Legumes, quinoa, tofu", disponible: true },
    { id: 5, nom: "Sans gluten", prix: 5.00, ingredients: "Poulet, riz, legumes", disponible: true },
    { id: 6, nom: "Pates carbonara", prix: 4.20, ingredients: "Pates, creme, lardons", disponible: true },
    { id: 7, nom: "Tacos poulet", prix: 5.50, ingredients: "Tortilla, poulet, salade", disponible: true },
    { id: 8, nom: "Quiche lorraine", prix: 3.80, ingredients: "Pate, oeufs, lardons", disponible: true }
  ];
  res.json(menus);
});

// WebSocket pour les notifications en temps réel
wss.on('connection', (ws) => {
  console.log('Client connecté');
  ws.on('close', () => console.log('Client déconnecté'));
});

// Démarrer le serveur
const PORT = 3000;
server.listen(PORT, () => {
  console.log(`Serveur démarré sur http://localhost:${PORT}`);
});