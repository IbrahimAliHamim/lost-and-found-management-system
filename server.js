// ============================================================
//   LOST AND FOUND MANAGEMENT SYSTEM
//   server.js — Node.js + Express Backend
// ============================================================

require('dotenv').config();
const express = require('express');
const mysql   = require('mysql2');
const cors    = require('cors');
const path    = require('path');

const app  = express();
const PORT = process.env.PORT || 3000;

// --- Middleware ---
app.use(cors());
app.use(express.json());
app.use(express.static(__dirname)); // serves HTML files from same folder

// ============================================================
// DATABASE CONNECTION
// ============================================================
const db = mysql.createConnection({
  host     : process.env.DB_HOST     || 'localhost',
  user     : process.env.DB_USER     || 'root',
  password : process.env.DB_PASSWORD || '',
  database : process.env.DB_NAME     || 'lost_and_found_db'
});

db.connect(err => {
  if (err) {
    console.error('❌ Database connection failed:', err.message);
    return;
  }
  console.log('✅ Connected to MySQL database: lost_and_found_db');
});

// ============================================================
// ROUTES — SERVE HTML PAGES
// ============================================================
app.get('/', (req, res) => {
  res.sendFile(path.join(__dirname, 'login.html'));
});

app.get('/dashboard', (req, res) => {
  res.sendFile(path.join(__dirname, 'dashboard.html'));
});

// ============================================================
// API — AUTH (Login)
// ============================================================

// POST /api/login
app.post('/api/login', (req, res) => {
  const { username, password } = req.body;

  if (!username || !password)
    return res.status(400).json({ success: false, message: 'Username and password required.' });

  const sql = 'SELECT user_id, username, full_name, role FROM users WHERE username = ? AND password = ? AND is_active = 1';
  db.query(sql, [username, password], (err, results) => {
    if (err) return res.status(500).json({ success: false, message: err.message });

    if (results.length === 0)
      return res.status(401).json({ success: false, message: 'Invalid username or password.' });

    const user = results[0];

    // Log the login activity
    db.query(
      'INSERT INTO activity_log (user_id, action, target_type, details) VALUES (?, ?, ?, ?)',
      [user.user_id, 'User logged in', 'user', `${user.full_name} logged in.`]
    );

    res.json({ success: true, user });
  });
});

// ============================================================
// API — ITEMS
// ============================================================

// GET /api/items — get all items
app.get('/api/items', (req, res) => {
  const sql = `
    SELECT i.*, c.category_name
    FROM items i
    JOIN categories c ON i.category_id = c.category_id
    ORDER BY i.created_at DESC`;
  db.query(sql, (err, results) => {
    if (err) return res.status(500).json({ success: false, message: err.message });
    res.json({ success: true, data: results });
  });
});

// GET /api/items/:id — get single item
app.get('/api/items/:id', (req, res) => {
  const sql = `
    SELECT i.*, c.category_name
    FROM items i
    JOIN categories c ON i.category_id = c.category_id
    WHERE i.item_id = ?`;
  db.query(sql, [req.params.id], (err, results) => {
    if (err) return res.status(500).json({ success: false, message: err.message });
    if (results.length === 0) return res.status(404).json({ success: false, message: 'Item not found.' });
    res.json({ success: true, data: results[0] });
  });
});

// POST /api/items — report a new item
app.post('/api/items', (req, res) => {
  const { item_name, category_id, item_type, description, location, date_reported, reporter_name, contact_info } = req.body;

  if (!item_name || !category_id || !item_type || !location || !reporter_name || !contact_info)
    return res.status(400).json({ success: false, message: 'Please fill in all required fields.' });

  const sql = `
    INSERT INTO items (item_name, category_id, item_type, status, description, location, date_reported, reporter_name, contact_info)
    VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)`;

  db.query(sql, [item_name, category_id, item_type, item_type, description || '', location, date_reported, reporter_name, contact_info],
    (err, result) => {
      if (err) return res.status(500).json({ success: false, message: err.message });

      // Log activity
      db.query(
        'INSERT INTO activity_log (action, target_type, target_id, details) VALUES (?, ?, ?, ?)',
        [`${item_type} item reported`, 'item', result.insertId, `"${item_name}" reported by ${reporter_name}`]
      );

      res.json({ success: true, message: 'Item reported successfully!', item_id: result.insertId });
    }
  );
});

// PUT /api/items/:id/status — update item status
app.put('/api/items/:id/status', (req, res) => {
  const { status } = req.body;
  db.query('UPDATE items SET status = ? WHERE item_id = ?', [status, req.params.id], (err) => {
    if (err) return res.status(500).json({ success: false, message: err.message });
    res.json({ success: true, message: 'Status updated.' });
  });
});

// DELETE /api/items/:id — delete item
app.delete('/api/items/:id', (req, res) => {
  db.query('DELETE FROM items WHERE item_id = ?', [req.params.id], (err) => {
    if (err) return res.status(500).json({ success: false, message: err.message });

    db.query(
      'INSERT INTO activity_log (action, target_type, target_id, details) VALUES (?, ?, ?, ?)',
      ['Item deleted', 'item', req.params.id, `Item ID ${req.params.id} deleted.`]
    );

    res.json({ success: true, message: 'Item deleted.' });
  });
});

// ============================================================
// API — SEARCH
// ============================================================

// GET /api/search?q=keyword&category=&type=
app.get('/api/search', (req, res) => {
  const { q, category, type } = req.query;
  let sql = `
    SELECT i.*, c.category_name
    FROM items i
    JOIN categories c ON i.category_id = c.category_id
    WHERE 1=1`;
  const params = [];

  if (q) {
    sql += ' AND (i.item_name LIKE ? OR i.description LIKE ? OR i.location LIKE ?)';
    params.push(`%${q}%`, `%${q}%`, `%${q}%`);
  }
  if (category) { sql += ' AND c.category_name = ?'; params.push(category); }
  if (type)     { sql += ' AND i.item_type = ?';     params.push(type); }

  sql += ' ORDER BY i.date_reported DESC';

  db.query(sql, params, (err, results) => {
    if (err) return res.status(500).json({ success: false, message: err.message });
    res.json({ success: true, data: results });
  });
});

// ============================================================
// API — CATEGORIES
// ============================================================

// GET /api/categories
app.get('/api/categories', (req, res) => {
  db.query('SELECT * FROM categories ORDER BY category_name', (err, results) => {
    if (err) return res.status(500).json({ success: false, message: err.message });
    res.json({ success: true, data: results });
  });
});

// ============================================================
// API — CLAIMS
// ============================================================

// GET /api/claims — get all claims
app.get('/api/claims', (req, res) => {
  const sql = `
    SELECT cl.*, i.item_name, i.item_type, i.location
    FROM claims cl
    JOIN items i ON cl.item_id = i.item_id
    ORDER BY cl.created_at DESC`;
  db.query(sql, (err, results) => {
    if (err) return res.status(500).json({ success: false, message: err.message });
    res.json({ success: true, data: results });
  });
});

// POST /api/claims — submit a claim
app.post('/api/claims', (req, res) => {
  const { item_id, claimant_name, contact_info, proof_details } = req.body;

  if (!item_id || !claimant_name || !contact_info)
    return res.status(400).json({ success: false, message: 'Name and contact info required.' });

  const sql = `INSERT INTO claims (item_id, claimant_name, contact_info, proof_details, claim_date) VALUES (?, ?, ?, ?, CURDATE())`;
  db.query(sql, [item_id, claimant_name, contact_info, proof_details || ''], (err, result) => {
    if (err) return res.status(500).json({ success: false, message: err.message });

    // Set item status to Pending
    db.query('UPDATE items SET status = "Pending" WHERE item_id = ?', [item_id]);

    db.query(
      'INSERT INTO activity_log (action, target_type, target_id, details) VALUES (?, ?, ?, ?)',
      ['Claim submitted', 'claim', result.insertId, `Claim for item ID ${item_id} by ${claimant_name}`]
    );

    res.json({ success: true, message: 'Claim submitted successfully!', claim_id: result.insertId });
  });
});

// PUT /api/claims/:id/approve — approve a claim
app.put('/api/claims/:id/approve', (req, res) => {
  const { notes, user_id } = req.body;
  const claimId = req.params.id;

  // Get item_id from claim
  db.query('SELECT item_id FROM claims WHERE claim_id = ?', [claimId], (err, rows) => {
    if (err || rows.length === 0) return res.status(404).json({ success: false, message: 'Claim not found.' });

    const itemId = rows[0].item_id;

    db.query(
      'UPDATE claims SET status = "Approved", reviewed_by = ?, reviewed_at = NOW(), notes = ? WHERE claim_id = ?',
      [user_id || null, notes || '', claimId],
      (err) => {
        if (err) return res.status(500).json({ success: false, message: err.message });

        db.query('UPDATE items SET status = "Claimed" WHERE item_id = ?', [itemId]);

        db.query(
          'INSERT INTO activity_log (action, target_type, target_id, details) VALUES (?, ?, ?, ?)',
          ['Claim approved', 'claim', claimId, `Claim ID ${claimId} approved. Item ${itemId} marked as Claimed.`]
        );

        res.json({ success: true, message: 'Claim approved. Item marked as Claimed.' });
      }
    );
  });
});

// PUT /api/claims/:id/reject — reject a claim
app.put('/api/claims/:id/reject', (req, res) => {
  const { notes, user_id } = req.body;
  const claimId = req.params.id;

  db.query('SELECT item_id FROM claims WHERE claim_id = ?', [claimId], (err, rows) => {
    if (err || rows.length === 0) return res.status(404).json({ success: false, message: 'Claim not found.' });

    const itemId = rows[0].item_id;

    db.query(
      'UPDATE claims SET status = "Rejected", reviewed_by = ?, reviewed_at = NOW(), notes = ? WHERE claim_id = ?',
      [user_id || null, notes || '', claimId],
      (err) => {
        if (err) return res.status(500).json({ success: false, message: err.message });

        db.query('UPDATE items SET status = "Found" WHERE item_id = ?', [itemId]);

        db.query(
          'INSERT INTO activity_log (action, target_type, target_id, details) VALUES (?, ?, ?, ?)',
          ['Claim rejected', 'claim', claimId, `Claim ID ${claimId} rejected.`]
        );

        res.json({ success: true, message: 'Claim rejected.' });
      }
    );
  });
});


// API — DASHBOARD STATS


// GET /api/stats
app.get('/api/stats', (req, res) => {
  const sql = `
    SELECT
      (SELECT COUNT(*) FROM items WHERE item_type = 'Lost'  AND status != 'Claimed') AS total_lost,
      (SELECT COUNT(*) FROM items WHERE item_type = 'Found' AND status != 'Claimed') AS total_found,
      (SELECT COUNT(*) FROM items WHERE status = 'Claimed')                          AS total_claimed,
      (SELECT COUNT(*) FROM claims WHERE status = 'Pending')                         AS pending_claims,
      (SELECT COUNT(*) FROM items)                                                    AS total_items`;
  db.query(sql, (err, results) => {
    if (err) return res.status(500).json({ success: false, message: err.message });
    res.json({ success: true, data: results[0] });
  });
});


// API — ACTIVITY LOG


// GET /api/activity
app.get('/api/activity', (req, res) => {
  db.query('SELECT * FROM activity_log ORDER BY logged_at DESC LIMIT 50', (err, results) => {
    if (err) return res.status(500).json({ success: false, message: err.message });
    res.json({ success: true, data: results });
  });
});


// START SERVER

app.listen(PORT, () => {
  console.log(`🚀 Server running at http://localhost:${PORT}`);
  console.log(`📄 Open http://localhost:${PORT} in your browser`);
});