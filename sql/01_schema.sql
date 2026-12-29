-- ============================================================================
-- Μάθημα: ECE_ΓΚ703 — Βάσεις Δεδομένων (Πανεπιστήμιο Πατρών, ΗΜΤΥ)
-- Ομάδα 10: Μπαράκος Γεώργιος, Παππάς Αθανάσιος
-- Θέμα: Σύστημα Διαχείρισης Εστιατορίου
-- Αρχείο: 01_schema.sql (Φάση Β.α — DDL, Περιορισμοί Ακεραιότητας, Όψεις, Triggers, Ευρετήρια)
-- ============================================================================

PRAGMA foreign_keys = ON;

-- Καθαρισμός υπαρχόντων πινάκων σε σωστή σειρά (λόγω Foreign Keys)
DROP VIEW IF EXISTS v_order_summary;
DROP VIEW IF EXISTS v_low_stock_ingredients;
DROP VIEW IF EXISTS v_dish_allergens;

DROP TABLE IF EXISTS Πληρωμή;
DROP TABLE IF EXISTS Παραγγελία_Πιάτο;
DROP TABLE IF EXISTS Συνταγή_Πιάτου;
DROP TABLE IF EXISTS Προμήθεια_Υλικού;
DROP TABLE IF EXISTS Πιάτο_Αλλεργιογόνα;
DROP TABLE IF EXISTS Κράτηση_Τραπέζι;
DROP TABLE IF EXISTS Παραγγελία;
DROP TABLE IF EXISTS Κράτηση;
DROP TABLE IF EXISTS Υπάλληλος;
DROP TABLE IF EXISTS Πελάτης;
DROP TABLE IF EXISTS Τραπέζι;
DROP TABLE IF EXISTS Πιάτο;
DROP TABLE IF EXISTS Υλικό_αποθήκης;
DROP TABLE IF EXISTS Προμηθευτής;

-- ============================================================================
-- Α. ΠΙΝΑΚΕΣ ΙΣΧΥΡΩΝ ΟΝΤΟΤΗΤΩΝ & ΣΥΣΧΕΤΙΣΕΩΝ 1:N
-- ============================================================================

-- 1. Πελάτης
CREATE TABLE Πελάτης (
    ID              INTEGER PRIMARY KEY AUTOINCREMENT,
    Ονοματεπώνυμο   VARCHAR(100) NOT NULL,
    Τηλέφωνο        VARCHAR(20)  UNIQUE,
    Email           VARCHAR(100) UNIQUE,
    Διεύθυνση       VARCHAR(150),
    Πόντοι          INTEGER      NOT NULL DEFAULT 0 CHECK (Πόντοι >= 0)
);

-- 2. Κράτηση (ενσωματώνει τη συσχέτιση 1:N «Κάνει» με Πελάτη)
CREATE TABLE Κράτηση (
    ID_Κράτησης     INTEGER PRIMARY KEY AUTOINCREMENT,
    Ημερομηνία      DATE    NOT NULL,
    Ώρα             TIME    NOT NULL,
    Άτομα           INTEGER NOT NULL CHECK (Άτομα > 0 AND Άτομα <= 50),
    ID_Πελάτη       INTEGER NOT NULL,
    CONSTRAINT fk_Κράτηση_Πελάτης
        FOREIGN KEY (ID_Πελάτη) REFERENCES Πελάτης(ID)
        ON DELETE RESTRICT
        ON UPDATE CASCADE
);

-- 3. Τραπέζι
CREATE TABLE Τραπέζι (
    Αριθμός         INTEGER PRIMARY KEY CHECK (Αριθμός > 0),
    Χωρητικότητα    INTEGER     NOT NULL CHECK (Χωρητικότητα > 0),
    Τοποθεσία       VARCHAR(50) NOT NULL,
    Κατάσταση       VARCHAR(30) NOT NULL DEFAULT 'Ελεύθερο'
                    CHECK (Κατάσταση IN ('Ελεύθερο', 'Κατειλημμένο', 'Κρατημένο', 'Εκτός λειτουργίας'))
);

-- 4. Υπάλληλος (ενσωματώνει την αναδρομική συσχέτιση 1:N «Επιβλέπει»)
-- Σημείωση: Το πεδίο Ονοματεπ ορίζεται ως VARCHAR(100) (διόρθωση από INT του αρχικού σχήματος).
CREATE TABLE Υπάλληλος (
    ID              INTEGER PRIMARY KEY AUTOINCREMENT,
    Ονοματεπ        VARCHAR(100) NOT NULL,
    ΑΦΜ             VARCHAR(9)   NOT NULL UNIQUE CHECK (LENGTH(ΑΦΜ) = 9),
    Ιδιότητα        VARCHAR(50)  NOT NULL,
    ID_Προϊσταμένου INTEGER,
    CONSTRAINT fk_Υπάλληλος_Προϊστάμενος
        FOREIGN KEY (ID_Προϊσταμένου) REFERENCES Υπάλληλος(ID)
        ON DELETE SET NULL
        ON UPDATE CASCADE,
    CONSTRAINT chk_not_self_supervisor
        CHECK (ID_Προϊσταμένου IS NULL OR ID_Προϊσταμένου <> ID)
);

-- 5. Παραγγελία (ενσωματώνει τις 1:N «Πηγαίνει», «Καταχωρεί», «Αναλαμβάνει»)
CREATE TABLE Παραγγελία (
    ID                  INTEGER PRIMARY KEY AUTOINCREMENT,
    Ημ_ώρα              DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP,
    Τύπος               VARCHAR(30)   NOT NULL
                        CHECK (Τύπος IN ('Dine-in', 'Take-away', 'Delivery')),
    Κατάσταση           VARCHAR(30)   NOT NULL DEFAULT 'Σε εξέλιξη'
                        CHECK (Κατάσταση IN ('Σε εξέλιξη', 'Έτοιμη', 'Σερβιρίστηκε', 'Ολοκληρωμένη', 'Ακυρωμένη')),
    Συν_ποσό            DECIMAL(10,2) NOT NULL DEFAULT 0.00 CHECK (Συν_ποσό >= 0),
    Αριθμός_Τραπεζιού   INTEGER,
    ID_Πελάτη           INTEGER,
    ID_Υπαλλήλου        INTEGER       NOT NULL,
    CONSTRAINT fk_Παραγγελία_Τραπέζι
        FOREIGN KEY (Αριθμός_Τραπεζιού) REFERENCES Τραπέζι(Αριθμός)
        ON DELETE SET NULL
        ON UPDATE CASCADE,
    CONSTRAINT fk_Παραγγελία_Πελάτης
        FOREIGN KEY (ID_Πελάτη) REFERENCES Πελάτης(ID)
        ON DELETE SET NULL
        ON UPDATE CASCADE,
    CONSTRAINT fk_Παραγγελία_Υπάλληλος
        FOREIGN KEY (ID_Υπαλλήλου) REFERENCES Υπάλληλος(ID)
        ON DELETE RESTRICT
        ON UPDATE CASCADE
);

-- 6. Πιάτο
CREATE TABLE Πιάτο (
    ID              INTEGER PRIMARY KEY AUTOINCREMENT,
    Όνομα           VARCHAR(100) NOT NULL UNIQUE,
    Τιμή            DECIMAL(8,2) NOT NULL CHECK (Τιμή > 0),
    Κατηγορία       VARCHAR(50)  NOT NULL
);

-- 7. Υλικό_αποθήκης
CREATE TABLE Υλικό_αποθήκης (
    ID              INTEGER PRIMARY KEY AUTOINCREMENT,
    Όνομα           VARCHAR(100)  NOT NULL UNIQUE,
    Απόθεμα         DECIMAL(10,2) NOT NULL DEFAULT 0.00 CHECK (Απόθεμα >= 0),
    Μον_Μέτρησης    VARCHAR(20)   NOT NULL
);

-- 8. Προμηθευτής
CREATE TABLE Προμηθευτής (
    ID              INTEGER PRIMARY KEY AUTOINCREMENT,
    Επωνυμία        VARCHAR(120) NOT NULL,
    ΑΦΜ             VARCHAR(9)   NOT NULL UNIQUE CHECK (LENGTH(ΑΦΜ) = 9),
    Τηλέφωνο        VARCHAR(20)
);

-- ============================================================================
-- Β. ΑΣΘΕΝΗΣ ΟΝΤΟΤΗΤΑ & ΠΛΕΙΟΤΙΜΟ ΓΝΩΡΙΣΜΑ
-- ============================================================================

-- 9. Πληρωμή (Ασθενής οντότητα: ταυτοποιείται από την Παραγγελία μέσω «Εξοφλείται»)
CREATE TABLE Πληρωμή (
    ID_Παραγγελίας  INTEGER       NOT NULL,
    Αρ_συναλλαγής   INTEGER       NOT NULL CHECK (Αρ_συναλλαγής > 0),
    Ποσό            DECIMAL(10,2) NOT NULL CHECK (Ποσό > 0),
    Τρόπος_πληρωμής VARCHAR(40)   NOT NULL
                    CHECK (Τρόπος_πληρωμής IN ('Κάρτα', 'Μετρητά', 'IRIS', 'Κουπόνι')),
    Φιλοδώρημα      DECIMAL(10,2) NOT NULL DEFAULT 0.00 CHECK (Φιλοδώρημα >= 0),
    Ημ_ώρα          DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (ID_Παραγγελίας, Αρ_συναλλαγής),
    CONSTRAINT fk_Πληρωμή_Παραγγελία
        FOREIGN KEY (ID_Παραγγελίας) REFERENCES Παραγγελία(ID)
        ON DELETE CASCADE
        ON UPDATE CASCADE
);

-- 10. Πιάτο_Αλλεργιογόνα (Πλειότιμο γνώρισμα Αλλεργιογόνα -> 1NF)
CREATE TABLE Πιάτο_Αλλεργιογόνα (
    ID_Πιάτου       INTEGER     NOT NULL,
    Αλλεργιογόνο    VARCHAR(50) NOT NULL,
    PRIMARY KEY (ID_Πιάτου, Αλλεργιογόνο),
    CONSTRAINT fk_Αλλεργιογόνα_Πιάτο
        FOREIGN KEY (ID_Πιάτου) REFERENCES Πιάτο(ID)
        ON DELETE CASCADE
        ON UPDATE CASCADE
);

-- ============================================================================
-- Γ. ΕΝΔΙΑΜΕΣΟΙ ΠΙΝΑΚΕΣ ΣΥΣΧΕΤΙΣΕΩΝ M:N
-- ============================================================================

-- 11. Κράτηση_Τραπέζι (M:N «Δεσμεύει»)
CREATE TABLE Κράτηση_Τραπέζι (
    ID_Κράτησης         INTEGER NOT NULL,
    Αριθμός_Τραπεζιού   INTEGER NOT NULL,
    PRIMARY KEY (ID_Κράτησης, Αριθμός_Τραπεζιού),
    CONSTRAINT fk_ΚράτησηΤραπέζι_Κράτηση
        FOREIGN KEY (ID_Κράτησης) REFERENCES Κράτηση(ID_Κράτησης)
        ON DELETE CASCADE
        ON UPDATE CASCADE,
    CONSTRAINT fk_ΚράτησηΤραπέζι_Τραπέζι
        FOREIGN KEY (Αριθμός_Τραπεζιού) REFERENCES Τραπέζι(Αριθμός)
        ON DELETE RESTRICT
        ON UPDATE CASCADE
);

-- 12. Παραγγελία_Πιάτο (M:N «Περιέχει» με Ποσότητα & ιστορική Τιμή_μονάδας)
CREATE TABLE Παραγγελία_Πιάτο (
    ID_Παραγγελίας  INTEGER      NOT NULL,
    ID_Πιάτου       INTEGER      NOT NULL,
    Ποσότητα        INTEGER      NOT NULL CHECK (Ποσότητα > 0),
    Τιμή_μονάδας    DECIMAL(8,2) NOT NULL CHECK (Τιμή_μονάδας > 0),
    PRIMARY KEY (ID_Παραγγελίας, ID_Πιάτου),
    CONSTRAINT fk_ΠαραγγελίαΠιάτο_Παραγγελία
        FOREIGN KEY (ID_Παραγγελίας) REFERENCES Παραγγελία(ID)
        ON DELETE CASCADE
        ON UPDATE CASCADE,
    CONSTRAINT fk_ΠαραγγελίαΠιάτο_Πιάτο
        FOREIGN KEY (ID_Πιάτου) REFERENCES Πιάτο(ID)
        ON DELETE RESTRICT
        ON UPDATE CASCADE
);

-- 13. Συνταγή_Πιάτου (M:N «Αποτελείται» με Απαιτ_Ποσότ)
CREATE TABLE Συνταγή_Πιάτου (
    ID_Πιάτου       INTEGER       NOT NULL,
    ID_Υλικού       INTEGER       NOT NULL,
    Απαιτ_Ποσότ     DECIMAL(10,2) NOT NULL CHECK (Απαιτ_Ποσότ > 0),
    PRIMARY KEY (ID_Πιάτου, ID_Υλικού),
    CONSTRAINT fk_Συνταγή_Πιάτο
        FOREIGN KEY (ID_Πιάτου) REFERENCES Πιάτο(ID)
        ON DELETE CASCADE
        ON UPDATE CASCADE,
    CONSTRAINT fk_Συνταγή_Υλικό
        FOREIGN KEY (ID_Υλικού) REFERENCES Υλικό_αποθήκης(ID)
        ON DELETE RESTRICT
        ON UPDATE CASCADE
);

-- 14. Προμήθεια_Υλικού (M:N «Προμηθεύει» με Τιμή_αγοράς & Ημ_παράδοσης)
CREATE TABLE Προμήθεια_Υλικού (
    ID_Προμηθευτή   INTEGER       NOT NULL,
    ID_Υλικού       INTEGER       NOT NULL,
    Τιμή_αγοράς     DECIMAL(10,2) NOT NULL CHECK (Τιμή_αγοράς > 0),
    Ημ_παράδοσης    DATE          NOT NULL,
    PRIMARY KEY (ID_Προμηθευτή, ID_Υλικού, Ημ_παράδοσης),
    CONSTRAINT fk_Προμήθεια_Προμηθευτής
        FOREIGN KEY (ID_Προμηθευτή) REFERENCES Προμηθευτής(ID)
        ON DELETE RESTRICT
        ON UPDATE CASCADE,
    CONSTRAINT fk_Προμήθεια_Υλικό
        FOREIGN KEY (ID_Υλικού) REFERENCES Υλικό_αποθήκης(ID)
        ON DELETE RESTRICT
        ON UPDATE CASCADE
);

-- ============================================================================
-- Δ. TRIGGERS (Αυτόματος υπολογισμός παράγωγου γνωρίσματος Συν_ποσό)
-- ============================================================================

CREATE TRIGGER trg_order_total_after_insert
AFTER INSERT ON Παραγγελία_Πιάτο
BEGIN
    UPDATE Παραγγελία
    SET Συν_ποσό = (
        SELECT COALESCE(SUM(Ποσότητα * Τιμή_μονάδας), 0.00)
        FROM Παραγγελία_Πιάτο
        WHERE ID_Παραγγελίας = NEW.ID_Παραγγελίας
    )
    WHERE ID = NEW.ID_Παραγγελίας;
END;

CREATE TRIGGER trg_order_total_after_update
AFTER UPDATE ON Παραγγελία_Πιάτο
BEGIN
    UPDATE Παραγγελία
    SET Συν_ποσό = (
        SELECT COALESCE(SUM(Ποσότητα * Τιμή_μονάδας), 0.00)
        FROM Παραγγελία_Πιάτο
        WHERE ID_Παραγγελίας = NEW.ID_Παραγγελίας
    )
    WHERE ID = NEW.ID_Παραγγελίας;
END;

CREATE TRIGGER trg_order_total_after_delete
AFTER DELETE ON Παραγγελία_Πιάτο
BEGIN
    UPDATE Παραγγελία
    SET Συν_ποσό = (
        SELECT COALESCE(SUM(Ποσότητα * Τιμή_μονάδας), 0.00)
        FROM Παραγγελία_Πιάτο
        WHERE ID_Παραγγελίας = OLD.ID_Παραγγελίας
    )
    WHERE ID = OLD.ID_Παραγγελίας;
END;

-- ============================================================================
-- Ε. ΟΨΕΙΣ (VIEWS) ΓΙΑ ΣΥΧΝΕΣ ΕΠΙΧΕΙΡΗΣΙΑΚΕΣ ΠΡΟΒΟΛΕΣ
-- ============================================================================

-- Συνοπτική εικόνα παραγγελιών με κατάσταση εξόφλησης
CREATE VIEW v_order_summary AS
SELECT
    o.ID AS ID_Παραγγελίας,
    o.Ημ_ώρα,
    o.Τύπος,
    o.Κατάσταση,
    o.Αριθμός_Τραπεζιού,
    COALESCE(c.Ονοματεπώνυμο, 'Περαστικός') AS Πελάτης,
    e.Ονοματεπ AS Υπάλληλος,
    o.Συν_ποσό,
    COALESCE((SELECT SUM(p.Ποσό) FROM Πληρωμή p WHERE p.ID_Παραγγελίας = o.ID), 0.00) AS Εξοφλημένο_Ποσό,
    ROUND(o.Συν_ποσό - COALESCE((SELECT SUM(p.Ποσό) FROM Πληρωμή p WHERE p.ID_Παραγγελίας = o.ID), 0.00), 2) AS Υπόλοιπο
FROM Παραγγελία o
LEFT JOIN Πελάτης c ON o.ID_Πελάτη = c.ID
JOIN Υπάλληλος e ON o.ID_Υπαλλήλου = e.ID;

-- Υλικά με χαμηλό απόθεμα (< 5 μονάδες)
CREATE VIEW v_low_stock_ingredients AS
SELECT ID, Όνομα, Απόθεμα, Μον_Μέτρησης
FROM Υλικό_αποθήκης
WHERE Απόθεμα < 5.00
ORDER BY Απόθεμα ASC;

-- Πιάτα με συγκεντρωτικά τα αλλεργιογόνα τους
CREATE VIEW v_dish_allergens AS
SELECT
    d.ID,
    d.Όνομα,
    d.Κατηγορία,
    d.Τιμή,
    COALESCE(GROUP_CONCAT(a.Αλλεργιογόνο, ', '), 'Κανένα') AS Αλλεργιογόνα
FROM Πιάτο d
LEFT JOIN Πιάτο_Αλλεργιογόνα a ON d.ID = a.ID_Πιάτου
GROUP BY d.ID, d.Όνομα, d.Κατηγορία, d.Τιμή;

-- ============================================================================
-- ΣΤ. ΕΥΡΕΤΗΡΙΑ (INDEXES) ΓΙΑ ΒΕΛΤΙΣΤΟΠΟΙΗΣΗ ΑΝΑΖΗΤΗΣΕΩΝ
-- ============================================================================

CREATE INDEX idx_reservation_date       ON Κράτηση(Ημερομηνία, Ώρα);
CREATE INDEX idx_reservation_customer   ON Κράτηση(ID_Πελάτη);
CREATE INDEX idx_order_datetime         ON Παραγγελία(Ημ_ώρα);
CREATE INDEX idx_order_customer         ON Παραγγελία(ID_Πελάτη);
CREATE INDEX idx_order_employee         ON Παραγγελία(ID_Υπαλλήλου);
CREATE INDEX idx_order_status           ON Παραγγελία(Κατάσταση);
CREATE INDEX idx_dish_category          ON Πιάτο(Κατηγορία);
CREATE INDEX idx_payment_method         ON Πληρωμή(Τρόπος_πληρωμής);
CREATE INDEX idx_supply_date            ON Προμήθεια_Υλικού(Ημ_παράδοσης);
