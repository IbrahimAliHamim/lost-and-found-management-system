
-- Create and select the database
CREATE DATABASE IF NOT EXISTS lost_and_found_db
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

USE lost_and_found_db;

-- TABLE 1: users
-- Stores admin/staff login accounts

CREATE TABLE IF NOT EXISTS users (
    user_id     INT AUTO_INCREMENT PRIMARY KEY,
    username    VARCHAR(50)  NOT NULL UNIQUE,
    password    VARCHAR(255) NOT NULL,          -- store hashed passwords in production
    full_name   VARCHAR(100) NOT NULL,
    email       VARCHAR(100) UNIQUE,
    role        ENUM('admin', 'staff') NOT NULL DEFAULT 'staff',
    is_active   TINYINT(1)   NOT NULL DEFAULT 1,
    created_at  DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at  DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
);


-- TABLE 2: categories
-- Item categories (Electronics, Clothing, etc.)

CREATE TABLE IF NOT EXISTS categories (
    category_id   INT AUTO_INCREMENT PRIMARY KEY,
    category_name VARCHAR(100) NOT NULL UNIQUE,
    description   VARCHAR(255),
    created_at    DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- TABLE 3: items
-- Core table — all lost and found items

CREATE TABLE IF NOT EXISTS items (
    item_id       INT AUTO_INCREMENT PRIMARY KEY,
    item_name     VARCHAR(150) NOT NULL,
    category_id   INT          NOT NULL,
    item_type     ENUM('Lost', 'Found') NOT NULL,
    status        ENUM('Lost', 'Found', 'Claimed', 'Pending') NOT NULL DEFAULT 'Lost',
    description   TEXT,
    location      VARCHAR(255) NOT NULL,
    date_reported DATE         NOT NULL,
    reporter_name VARCHAR(100) NOT NULL,
    contact_info  VARCHAR(150) NOT NULL,
    reported_by   INT,                          -- FK to users (NULL if reported by public)
    image_url     VARCHAR(500),
    created_at    DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at    DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,

    CONSTRAINT fk_item_category FOREIGN KEY (category_id)
        REFERENCES categories(category_id) ON DELETE RESTRICT ON UPDATE CASCADE,

    CONSTRAINT fk_item_user FOREIGN KEY (reported_by)
        REFERENCES users(user_id) ON DELETE SET NULL ON UPDATE CASCADE
);


-- TABLE 4: claims
-- Tracks claim requests made by people who believe an item is theirs

CREATE TABLE IF NOT EXISTS claims (
    claim_id      INT AUTO_INCREMENT PRIMARY KEY,
    item_id       INT          NOT NULL,
    claimant_name VARCHAR(100) NOT NULL,
    contact_info  VARCHAR(150) NOT NULL,
    proof_details TEXT,
    claim_date    DATE         NOT NULL DEFAULT (CURRENT_DATE),
    status        ENUM('Pending', 'Approved', 'Rejected') NOT NULL DEFAULT 'Pending',
    reviewed_by   INT,                          -- FK to users who approved/rejected
    reviewed_at   DATETIME,
    notes         TEXT,
    created_at    DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at    DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,

    CONSTRAINT fk_claim_item FOREIGN KEY (item_id)
        REFERENCES items(item_id) ON DELETE CASCADE ON UPDATE CASCADE,

    CONSTRAINT fk_claim_reviewer FOREIGN KEY (reviewed_by)
        REFERENCES users(user_id) ON DELETE SET NULL ON UPDATE CASCADE
);


-- TABLE 5: activity_log
-- Audit trail of all actions performed in the system

CREATE TABLE IF NOT EXISTS activity_log (
    log_id      INT AUTO_INCREMENT PRIMARY KEY,
    user_id     INT,
    action      VARCHAR(255) NOT NULL,
    target_type VARCHAR(50),                   -- e.g. 'item', 'claim', 'user'
    target_id   INT,
    details     TEXT,
    ip_address  VARCHAR(45),
    logged_at   DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_log_user FOREIGN KEY (user_id)
        REFERENCES users(user_id) ON DELETE SET NULL ON UPDATE CASCADE
);


-- INDEXES for performance

CREATE INDEX idx_items_type       ON items(item_type);
CREATE INDEX idx_items_status     ON items(status);
CREATE INDEX idx_items_category   ON items(category_id);
CREATE INDEX idx_items_date       ON items(date_reported);
CREATE INDEX idx_claims_status    ON claims(status);
CREATE INDEX idx_claims_item      ON claims(item_id);
CREATE INDEX idx_log_user         ON activity_log(user_id);
CREATE INDEX idx_log_date         ON activity_log(logged_at);

-- ============================================================
-- SAMPLE DATA
-- ============================================================

-- ---- Users ----
INSERT INTO users (username, password, full_name, email, role) VALUES
('Hamim', 'Hamim123', 'Ibrahim Ali Hamim', 'hamim@lostfound.com',  'admin'),
('Rashad', 'Rashad123', 'Rashadul Islam', 'Rashad@lostfound.com',  'staff'),
('Harunur', 'Harunur123', 'Harunur Rashid', 'harunur@lostfound.com',  'staff');
('Ariful', 'Ariful123', 'Ariful Islam', 'ariful@lostfound.com',  'staff'),
('Rokon', 'Rokon123', 'Rokon Mia', 'rokon@lostfound.com',  'staff'),

-- ---- Categories ----
INSERT INTO categories (category_name, description) VALUES
('Electronics',  'Mobile phones, laptops, earphones, chargers, etc.'),
('Clothing',     'Shirts, jackets, shoes, scarves, hats, etc.'),
('Accessories',  'Watches, rings, bracelets, glasses, etc.'),
('Documents',    'ID cards, passports, certificates, books, etc.'),
('Keys',         'House keys, car keys, padlocks, etc.'),
('Bags',         'Backpacks, handbags, wallets, purses, etc.'),
('Other',        'Items that do not fit other categories.');

-- ---- Items ----
INSERT INTO items (item_name, category_id, item_type, status, description, location, date_reported, reporter_name, contact_info, reported_by) VALUES
('Black Samsung Galaxy S23',    1, 'Lost',  'Lost',    'Black Samsung phone in a cracked blue case, lock screen has a cat wallpaper.', 'Library – 2nd Floor',        '2025-03-10', 'Rahim Uddin',    '01712-345678', 1),
('Apple AirPods Pro (White)',   1, 'Found', 'Found',   'White AirPods in original case, found on a chair near the cafeteria.',         'Cafeteria Seating Area',     '2025-03-11', 'Nadia Islam',    '01834-567890', 2),
('Brown Leather Wallet',        6, 'Lost',  'Lost',    'Brown bifold wallet containing NID card and some cash.',                        'Bus Stop – Gate 3',          '2025-03-12', 'Karim Molla',    '01956-789012', 1),
('Blue Denim Jacket',           2, 'Found', 'Found',   'Medium-size blue denim jacket with a small logo patch on the left sleeve.',    'Gym Changing Room',          '2025-03-13', 'Sumaiya Begum',  '01678-901234', 2),
('Student ID Card – Batch 22',  4, 'Found', 'Found',   'Student ID for Batch 22; name partially visible as "Arif H".',                 'Main Gate Security Desk',    '2025-03-14', 'Security Guard', '01500-112233', 1),
('Silver Car Key – Toyota',     5, 'Lost',  'Lost',    'Toyota car key with a red keychain, also has a small USB drive attached.',     'Parking Lot B',              '2025-03-15', 'Jashim Ahmed',   '01711-223344', 3),
('HP Laptop Charger (65W)',     1, 'Found', 'Found',   'HP 65W charger with a black cable, found under a desk in Lab 3.',              'Computer Lab – Room 3',      '2025-03-16', 'Lab Assistant',  '01600-334455', 2),
('Prescription Glasses',        3, 'Lost',  'Lost',    'Gold-framed prescription glasses in a dark green case.',                        'Reading Room',               '2025-03-17', 'Tania Khanam',   '01833-445566', 1),
('Red Backpack',                6, 'Found', 'Claimed', 'Medium red Adidas backpack containing textbooks and a pencil case.',           'Auditorium Entrance',        '2025-03-18', 'Farhan Hossain', '01955-556677', 3),
('Passport – Bangladeshi',      4, 'Found', 'Found',   'Bangladeshi passport found near the international office. Name visible.',      'International Office Lobby', '2025-03-19', 'Office Staff',   '01400-667788', 1),
('Black Umbrella',              7, 'Lost',  'Lost',    'Black foldable umbrella with a white handle, brand: Rainmate.',                'Corridor near Canteen',      '2025-03-20', 'Mitu Akter',     '01722-778899', 2),
('Gold Ring',                   3, 'Found', 'Pending', 'Small gold ring found near the prayer room, no visible engravings.',           'Prayer Room Entrance',       '2025-03-21', 'Halima Khatun',  '01511-889900', 1);

-- ---- Claims ----
INSERT INTO claims (item_id, claimant_name, contact_info, proof_details, claim_date, status, reviewed_by, reviewed_at, notes) VALUES
(9,  'Rafiq Islam',    '01955-000111', 'Red Adidas bag with my name written inside the front pocket in black marker.', '2025-03-20', 'Approved', 1, '2025-03-21 10:30:00', 'Claimant verified ownership. Item returned successfully.'),
(3,  'Karim Molla',    '01956-789012', 'NID inside the wallet matches my identity.',                                   '2025-03-14', 'Pending',  NULL, NULL,                 NULL),
(10, 'Nasreen Jahan',  '01400-112244', 'The passport is mine; I can provide my birth certificate as backup.',         '2025-03-22', 'Pending',  NULL, NULL,                 NULL),
(12, 'Dilara Begum',   '01511-990011', 'The ring belongs to my mother. It was lost last Friday near prayer time.',    '2025-03-23', 'Rejected', 1, '2025-03-23 14:00:00', 'Could not verify claim. Insufficient proof provided.');

-- ---- Activity Log ----
INSERT INTO activity_log (user_id, action, target_type, target_id, details) VALUES
(1, 'User logged in',              'user',  1,  'Admin logged into the system.'),
(1, 'Item reported as Lost',       'item',  1,  'Lost item: Black Samsung Galaxy S23 reported by Rahim Uddin.'),
(2, 'Item reported as Found',      'item',  2,  'Found item: Apple AirPods Pro reported by Nadia Islam.'),
(1, 'Item reported as Lost',       'item',  3,  'Lost item: Brown Leather Wallet reported by Karim Molla.'),
(2, 'Item reported as Found',      'item',  4,  'Found item: Blue Denim Jacket reported by Sumaiya Begum.'),
(1, 'Claim approved',              'claim', 1,  'Claim for Red Backpack (item_id=9) approved. Item returned to Rafiq Islam.'),
(1, 'Item status updated',         'item',  9,  'Item status changed to Claimed.'),
(1, 'Claim rejected',              'claim', 4,  'Claim for Gold Ring (item_id=12) rejected due to insufficient proof.');


-- USEFUL VIEWS


-- View: All items with category name
CREATE OR REPLACE VIEW vw_items_full AS
SELECT
    i.item_id,
    i.item_name,
    c.category_name,
    i.item_type,
    i.status,
    i.description,
    i.location,
    i.date_reported,
    i.reporter_name,
    i.contact_info,
    u.full_name AS reported_by_user,
    i.created_at
FROM items i
JOIN categories c ON i.category_id = c.category_id
LEFT JOIN users u ON i.reported_by = u.user_id;

-- View: All claims with item and claimant details
CREATE OR REPLACE VIEW vw_claims_full AS
SELECT
    cl.claim_id,
    i.item_name,
    i.item_type,
    i.location,
    cl.claimant_name,
    cl.contact_info,
    cl.proof_details,
    cl.claim_date,
    cl.status AS claim_status,
    u.full_name AS reviewed_by_user,
    cl.reviewed_at,
    cl.notes
FROM claims cl
JOIN items i ON cl.item_id = i.item_id
LEFT JOIN users u ON cl.reviewed_by = u.user_id;

-- View: Dashboard summary stats
CREATE OR REPLACE VIEW vw_dashboard_stats AS
SELECT
    (SELECT COUNT(*) FROM items WHERE item_type = 'Lost'  AND status != 'Claimed') AS total_lost,
    (SELECT COUNT(*) FROM items WHERE item_type = 'Found' AND status != 'Claimed') AS total_found,
    (SELECT COUNT(*) FROM items WHERE status = 'Claimed')                          AS total_claimed,
    (SELECT COUNT(*) FROM claims WHERE status = 'Pending')                         AS pending_claims,
    (SELECT COUNT(*) FROM items)                                                    AS total_items;

-- 
-- STORED PROCEDURES


DELIMITER $$

-- Procedure: Get all items by type and status
CREATE PROCEDURE sp_get_items(
    IN p_type   VARCHAR(10),   -- 'Lost', 'Found', or NULL for all
    IN p_status VARCHAR(10)    -- 'Lost','Found','Claimed','Pending', or NULL for all
)
BEGIN
    SELECT * FROM vw_items_full
    WHERE (p_type   IS NULL OR item_type = p_type)
      AND (p_status IS NULL OR status    = p_status)
    ORDER BY date_reported DESC;
END$$

-- Procedure: Search items by keyword
CREATE PROCEDURE sp_search_items(IN p_keyword VARCHAR(100))
BEGIN
    SET p_keyword = CONCAT('%', p_keyword, '%');
    SELECT * FROM vw_items_full
    WHERE item_name   LIKE p_keyword
       OR description LIKE p_keyword
       OR location    LIKE p_keyword
       OR reporter_name LIKE p_keyword
    ORDER BY date_reported DESC;
END$$

-- Procedure: Submit a new claim
CREATE PROCEDURE sp_submit_claim(
    IN p_item_id       INT,
    IN p_claimant_name VARCHAR(100),
    IN p_contact       VARCHAR(150),
    IN p_proof         TEXT
)
BEGIN
    INSERT INTO claims (item_id, claimant_name, contact_info, proof_details, claim_date)
    VALUES (p_item_id, p_claimant_name, p_contact, p_proof, CURRENT_DATE);

    UPDATE items SET status = 'Pending' WHERE item_id = p_item_id;

    SELECT 'Claim submitted successfully.' AS message;
END$$

-- Procedure: Approve a claim
CREATE PROCEDURE sp_approve_claim(
    IN p_claim_id   INT,
    IN p_user_id    INT,
    IN p_notes      TEXT
)
BEGIN
    DECLARE v_item_id INT;

    SELECT item_id INTO v_item_id FROM claims WHERE claim_id = p_claim_id;

    UPDATE claims
    SET status      = 'Approved',
        reviewed_by = p_user_id,
        reviewed_at = NOW(),
        notes       = p_notes
    WHERE claim_id = p_claim_id;

    UPDATE items SET status = 'Claimed' WHERE item_id = v_item_id;

    INSERT INTO activity_log (user_id, action, target_type, target_id, details)
    VALUES (p_user_id, 'Claim approved', 'claim', p_claim_id, CONCAT('Item ID ', v_item_id, ' marked as Claimed.'));

    SELECT 'Claim approved and item marked as Claimed.' AS message;
END$$

-- Procedure: Reject a claim
CREATE PROCEDURE sp_reject_claim(
    IN p_claim_id INT,
    IN p_user_id  INT,
    IN p_notes    TEXT
)
BEGIN
    DECLARE v_item_id INT;
    SELECT item_id INTO v_item_id FROM claims WHERE claim_id = p_claim_id;

    UPDATE claims
    SET status      = 'Rejected',
        reviewed_by = p_user_id,
        reviewed_at = NOW(),
        notes       = p_notes
    WHERE claim_id = p_claim_id;

    UPDATE items SET status = 'Found' WHERE item_id = v_item_id;

    INSERT INTO activity_log (user_id, action, target_type, target_id, details)
    VALUES (p_user_id, 'Claim rejected', 'claim', p_claim_id, CONCAT('Item ID ', v_item_id, ' reverted to Found.'));

    SELECT 'Claim rejected.' AS message;
END$$

DELIMITER ;
