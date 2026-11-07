# INFOMAN1 — Midterm Practical Assessment: Answer Document

**Name:** Red Cyrus Oloresisimo  
**Student ID:** 2510818  
**Repository URL:** https://github.com/redcyruspectre/infoman1  
**Date Submitted:** November 7, 2026

---

## Task 1: Normalization Audit & 3NF Decomposition

### Approach
I loaded `eventhub_seed.sql` into `eventhub_midterm` and audited all 7 rows of `event_booking_flat` against the composite primary key `(booking_id, session_code)`. I inspected repeating values across bookings, noticed that `SESS-A1` appears under two different bookings (`101` and `103`) with different pricing and speakers, and separated multi-valued speakers first (1NF), partial booking/session dependencies second (2NF), and transitive organizer and venue dependencies last (3NF).

### 1. Data Anomalies in `event_booking_flat`

- **Update Anomaly:** Venue `V-METRO` (`Metro Tech Auditorium`, `Quezon City`, capacity `300`) is repeated across 3 rows (`101/SESS-A1`, `101/SESS-A2`, and `103/SESS-A1`), and organizer `2` (`Green Earth Initiative`, `contact@greenearth.org`) is repeated across bookings `102` and `104`. If `Metro Tech Auditorium` changes capacity to `350` or `Green Earth Initiative` updates its email, every matching row must be updated; missing even one row leaves conflicting facts in the same table.
- **Insertion Anomaly:** Because the primary key is `(booking_id, session_code)` and every booking/venue/organizer column is `NOT NULL`, you cannot register a brand-new venue like `V-CAMPUS`, a new organizer, or a new speaker before an actual booking and session exist without inventing fake `booking_id`, `session_code`, and ticket records.
- **Deletion Anomaly:** Organizer `3` (`Innovate Campus Lab`, `lead@innovatecampus.edu`) and speaker `Ms. Lim` exist only on row `(103, 'SESS-A1')`. Canceling and deleting booking `103` permanently erases `Innovate Campus Lab`'s contact details and `Ms. Lim`'s existence from the database.

### 2. Functional Dependencies
- `(booking_id, session_code) -> ticket_category, ticket_price, tickets_booked` *(full key dependency; `speaker_list` is multi-valued)*
- `booking_id -> booking_date, event_title, organizer_id, organizer_name, organizer_email, venue_code, venue_name, venue_city, venue_capacity` *(partial dependency on part of the composite key)*
- `organizer_id -> organizer_name, organizer_email` *(transitive dependency via `booking_id -> organizer_id`)*
- `venue_code -> venue_name, venue_city, venue_capacity` *(transitive dependency via `booking_id -> venue_code`)*

### 3. Normalization Progression

- **First Normal Form (1NF):** Remove the multi-valued comma-separated `speaker_list` column (e.g., `'Dr. Perez, Engr. Cruz'`) so every cell holds a single atomic value. Each speaker becomes an atomic record linked to its booked session via a dedicated junction table (`session_speakers`), eliminating repeating groups and enabling direct speaker lookups without string parsing.
- **Second Normal Form (2NF):** From the composite key `(booking_id, session_code)`, split out all attributes partially dependent on `booking_id` alone (`booking_date`, `event_title`, `organizer_id`, `organizer_name`, `organizer_email`, `venue_code`, `venue_name`, `venue_city`, `venue_capacity`) into a `bookings` table. Keep `ticket_category`, `ticket_price`, and `tickets_booked` in `booking_sessions` keyed by the full composite key `(booking_id, session_code)` because `SESS-A1` carries different ticket categories, prices, and quantities in booking `101` versus booking `103`.
- **Third Normal Form (3NF):** Eliminate transitive dependencies inside `bookings`: extract `organizer_id -> organizer_name, organizer_email` into `organizers`, and extract `venue_code -> venue_name, venue_city, venue_capacity` into `venues`. Keep `organizer_id` and `venue_code` as foreign keys in `bookings`. Extract distinct speaker names into `speakers(speaker_id, speaker_name)` and link them to `booking_sessions` through `session_speakers(booking_id, session_code, speaker_id)`.

### 4. Final Relational Schema Notation

- `organizers`(<u>`organizer_id`</u>, `organizer_name`, `organizer_email`)
- `venues`(<u>`venue_code`</u>, `venue_name`, `venue_city`, `venue_capacity`)
- `bookings`(<u>`booking_id`</u>, `booking_date`, `event_title`, `organizer_id` [FK], `venue_code` [FK])
- `booking_sessions`(<u>`booking_id`</u> [FK], <u>`session_code`</u>, `ticket_category`, `ticket_price`, `tickets_booked`)
- `speakers`(<u>`speaker_id`</u>, `speaker_name`)
- `session_speakers`(<u>`booking_id`</u> [FK], <u>`session_code`</u> [FK], <u>`speaker_id`</u> [FK])

### Evidence
- **1NF violation:** Rows `(101, 'SESS-A1')`, `(103, 'SESS-A1')`, `(104, 'SESS-C1')`, and `(106, 'SESS-D2')` store two comma-separated names inside `speaker_list` (`'Dr. Perez, Engr. Cruz'`, `'Dr. Perez, Ms. Lim'`, `'Prof. Santos, Dr. Reyes'`, `'Dr. Aquino, Engr. Tan'`).
- **2NF violation:** Rows `(101, 'SESS-A1')` and `(101, 'SESS-A2')` duplicate identical booking-level facts (`2025-04-10`, `Modern Web & DB Summit`, organizer `1`, venue `V-METRO`), proving those attributes depend only on `booking_id`.
- **3NF violation:** `V-METRO` (`Metro Tech Auditorium`, `Quezon City`, `300`) repeats across bookings `101` and `103`; `V-BAY` repeats across `102` and `104`; `V-PARK` and organizer `4` (`Digital Health Alliance`) repeat across `105` and `106`.

### Reflection
Why does the many-to-many relationship between sessions and speakers require a junction table instead of another column?

One booked session can have multiple speakers (for example, `(101, 'SESS-A1')` has both Dr. Perez and Engr. Cruz), and one speaker can present in multiple sessions (Dr. Perez speaks in both `(101, 'SESS-A1')` and `(103, 'SESS-A1')`). Adding extra columns like `speaker1`, `speaker2` violates 1NF with repeating groups, creates `NULL` waste, caps the maximum speakers per session, and makes querying or counting sessions per speaker clumsy. A junction table (`session_speakers`) stores one atomic row per session-speaker pairing, supports any number of speakers cleanly, enforces uniqueness through its composite primary key, and preserves referential integrity with foreign keys.

---

## Task 2: DDL Implementation with Constraints

### Approach
I implemented all 6 normalized 3NF tables in [task2_schema_ddl.sql](task2_schema_ddl.sql) using `InnoDB` in dependency order (`organizers`, `venues`, `bookings`, `booking_sessions`, `speakers`, `session_speakers`). I matched data types to domain requirements (`INT` keys, `VARCHAR` codes/names/emails, `DATE` for `booking_date`, `DECIMAL(8,2)` for exact currency prices) and enforced every guardrail: `PRIMARY KEY`, `FOREIGN KEY`, `NOT NULL`, `UNIQUE` (`organizer_email`, `speaker_name`), `DEFAULT` (`ticket_category = 'Standard'`, `tickets_booked = 1`), and `CHECK` (`venue_capacity > 0`, `ticket_price > 0`, `tickets_booked > 0`).

### Code / Query Used
Full script: [task2_schema_ddl.sql](task2_schema_ddl.sql)

```sql
CREATE TABLE organizers (
    organizer_id INT PRIMARY KEY,
    organizer_name VARCHAR(100) NOT NULL,
    organizer_email VARCHAR(100) NOT NULL,
    CONSTRAINT uq_organizers_email UNIQUE (organizer_email)
) ENGINE=InnoDB;

CREATE TABLE venues (
    venue_code VARCHAR(20) PRIMARY KEY,
    venue_name VARCHAR(100) NOT NULL,
    venue_city VARCHAR(50) NOT NULL,
    venue_capacity INT NOT NULL,
    CONSTRAINT chk_venue_capacity CHECK (venue_capacity > 0)
) ENGINE=InnoDB;

CREATE TABLE bookings (
    booking_id INT PRIMARY KEY,
    booking_date DATE NOT NULL,
    event_title VARCHAR(150) NOT NULL,
    organizer_id INT NOT NULL,
    venue_code VARCHAR(20) NOT NULL,
    CONSTRAINT fk_bookings_organizer FOREIGN KEY (organizer_id) REFERENCES organizers(organizer_id),
    CONSTRAINT fk_bookings_venue FOREIGN KEY (venue_code) REFERENCES venues(venue_code)
) ENGINE=InnoDB;

CREATE TABLE booking_sessions (
    booking_id INT NOT NULL,
    session_code VARCHAR(20) NOT NULL,
    ticket_category VARCHAR(50) NOT NULL DEFAULT 'Standard',
    ticket_price DECIMAL(8,2) NOT NULL,
    tickets_booked INT NOT NULL DEFAULT 1,
    PRIMARY KEY (booking_id, session_code),
    CONSTRAINT fk_sessions_booking FOREIGN KEY (booking_id) REFERENCES bookings(booking_id),
    CONSTRAINT chk_ticket_price CHECK (ticket_price > 0),
    CONSTRAINT chk_tickets_booked CHECK (tickets_booked > 0)
) ENGINE=InnoDB;

CREATE TABLE speakers (
    speaker_id INT AUTO_INCREMENT PRIMARY KEY,
    speaker_name VARCHAR(100) NOT NULL,
    CONSTRAINT uq_speakers_name UNIQUE (speaker_name)
) ENGINE=InnoDB;

CREATE TABLE session_speakers (
    booking_id INT NOT NULL,
    session_code VARCHAR(20) NOT NULL,
    speaker_id INT NOT NULL,
    PRIMARY KEY (booking_id, session_code, speaker_id),
    CONSTRAINT fk_ss_session FOREIGN KEY (booking_id, session_code)
        REFERENCES booking_sessions(booking_id, session_code),
    CONSTRAINT fk_ss_speaker FOREIGN KEY (speaker_id)
        REFERENCES speakers(speaker_id)
) ENGINE=InnoDB;
```

### Evidence: Table Verification (SHOW TABLES / DESCRIBE)

```text
+----------------------------+
| Tables_in_eventhub_midterm |
+----------------------------+
| booking_sessions           |
| bookings                   |
| event_booking_flat         |
| organizers                 |
| session_speakers           |
| speakers                   |
| venues                     |
+----------------------------+

-- DESCRIBE organizers;
+-----------------+--------------+------+-----+---------+-------+
| Field           | Type         | Null | Key | Default | Extra |
+-----------------+--------------+------+-----+---------+-------+
| organizer_id    | int          | NO   | PRI | NULL    |       |
| organizer_name  | varchar(100) | NO   |     | NULL    |       |
| organizer_email | varchar(100) | NO   | UNI | NULL    |       |
+-----------------+--------------+------+-----+---------+-------+

-- DESCRIBE venues;
+----------------+--------------+------+-----+---------+-------+
| Field          | Type         | Null | Key | Default | Extra |
+----------------+--------------+------+-----+---------+-------+
| venue_code     | varchar(20)  | NO   | PRI | NULL    |       |
| venue_name     | varchar(100) | NO   |     | NULL    |       |
| venue_city     | varchar(50)  | NO   |     | NULL    |       |
| venue_capacity | int          | NO   |     | NULL    |       |
+----------------+--------------+------+-----+---------+-------+

-- DESCRIBE bookings;
+--------------+--------------+------+-----+---------+-------+
| Field        | Type         | Null | Key | Default | Extra |
+--------------+--------------+------+-----+---------+-------+
| booking_id   | int          | NO   | PRI | NULL    |       |
| booking_date | date         | NO   |     | NULL    |       |
| event_title  | varchar(150) | NO   |     | NULL    |       |
| organizer_id | int          | NO   | MUL | NULL    |       |
| venue_code   | varchar(20)  | NO   | MUL | NULL    |       |
+--------------+--------------+------+-----+---------+-------+

-- DESCRIBE booking_sessions;
+-----------------+--------------+------+-----+----------+-------+
| Field           | Type         | Null | Key | Default  | Extra |
+-----------------+--------------+------+-----+----------+-------+
| booking_id      | int          | NO   | PRI | NULL     |       |
| session_code    | varchar(20)  | NO   | PRI | NULL     |       |
| ticket_category | varchar(50)  | NO   |     | Standard |       |
| ticket_price    | decimal(8,2) | NO   |     | NULL     |       |
| tickets_booked  | int          | NO   |     | 1        |       |
+-----------------+--------------+------+-----+----------+-------+

-- DESCRIBE speakers;
+--------------+--------------+------+-----+---------+----------------+
| Field        | Type         | Null | Key | Default | Extra          |
+--------------+--------------+------+-----+---------+----------------+
| speaker_id   | int          | NO   | PRI | NULL    | auto_increment |
| speaker_name | varchar(100) | NO   | UNI | NULL    |                |
+--------------+--------------+------+-----+---------+----------------+

-- DESCRIBE session_speakers;
+--------------+-------------+------+-----+---------+-------+
| Field        | Type        | Null | Key | Default | Extra |
+--------------+-------------+------+-----+---------+-------+
| booking_id   | int         | NO   | PRI | NULL    |       |
| session_code | varchar(20) | NO   | PRI | NULL    |       |
| speaker_id   | int         | NO   | PRI | NULL    |       |
+--------------+-------------+------+-----+---------+-------+
```

### Reflection
Which table in your schema needed a composite primary key, and why?

Both `booking_sessions` and `session_speakers` needed composite primary keys. In `booking_sessions`, neither `booking_id` alone (booking `101` has two sessions `SESS-A1` and `SESS-A2`) nor `session_code` alone (`SESS-A1` occurs in both booking `101` and booking `103` with different pricing) is unique, so `(booking_id, session_code)` is required to identify each booked session uniquely. In `session_speakers`, the composite key `(booking_id, session_code, speaker_id)` uniquely identifies each session-speaker link and prevents assigning the same speaker twice to the same session.

---

## Task 3: Data Migration & Safe DML Operations

### Approach
I migrated data in parent-before-child order from `event_booking_flat` into `organizers` (4 rows), `venues` (3 rows), `bookings` (6 rows), and `booking_sessions` (7 rows) using `INSERT INTO ... SELECT DISTINCT`. I extracted the 7 unique speaker names into `speakers` and dynamically populated all 11 atomic rows in `session_speakers` by matching `speakers.speaker_name` against `REPLACE(event_booking_flat.speaker_list, ', ', ',')` via `FIND_IN_SET`. I then inserted `V-CAMPUS` (unbooked venue for Task 5) and `V-TEMP` (for the Safe Change Loop delete), executed both Safe Change Loops, and tested the `CHECK (ticket_price > 0)` constraint with a negative price.

### Code / Query Used
Full script: [task3_dml_operations.sql](task3_dml_operations.sql)

```sql
INSERT INTO organizers (organizer_id, organizer_name, organizer_email)
SELECT DISTINCT organizer_id, organizer_name, organizer_email
FROM event_booking_flat ORDER BY organizer_id;

INSERT INTO venues (venue_code, venue_name, venue_city, venue_capacity)
SELECT DISTINCT venue_code, venue_name, venue_city, venue_capacity
FROM event_booking_flat ORDER BY venue_code;

INSERT INTO bookings (booking_id, booking_date, event_title, organizer_id, venue_code)
SELECT DISTINCT booking_id, booking_date, event_title, organizer_id, venue_code
FROM event_booking_flat ORDER BY booking_id;

INSERT INTO booking_sessions (booking_id, session_code, ticket_category, ticket_price, tickets_booked)
SELECT booking_id, session_code, ticket_category, ticket_price, tickets_booked
FROM event_booking_flat ORDER BY booking_id, session_code;

INSERT INTO speakers (speaker_name) VALUES
('Dr. Perez'), ('Engr. Cruz'), ('Prof. Santos'), ('Ms. Lim'),
('Dr. Reyes'), ('Dr. Aquino'), ('Engr. Tan');

INSERT INTO session_speakers (booking_id, session_code, speaker_id)
SELECT f.booking_id, f.session_code, sp.speaker_id
FROM event_booking_flat AS f
INNER JOIN speakers AS sp
  ON FIND_IN_SET(sp.speaker_name, REPLACE(f.speaker_list, ', ', ',')) > 0
ORDER BY f.booking_id, f.session_code, sp.speaker_id;

INSERT INTO venues (venue_code, venue_name, venue_city, venue_capacity) VALUES
('V-CAMPUS', 'Campus Innovation Hall', 'Quezon City', 200),
('V-TEMP', 'Temporary Annex Pavilion', 'Makati', 50);
```

Migrated row counts verified live: `organizers` = `4`, `venues` = `4` (after removing `V-TEMP`), `bookings` = `6`, `booking_sessions` = `7`, `speakers` = `7`, `session_speakers` = `11`.

### Safe Change Loop: 10% Ticket Price Increase

- **Step 1 (Preview Rows):**
  ```sql
  SELECT booking_id, session_code, ticket_category, ticket_price,
         ROUND(ticket_price * 1.10, 2) AS projected_price
  FROM booking_sessions
  WHERE ticket_category = 'VIP';
  ```
- **Step 2 (Confirm Target Count):**
  `SELECT COUNT(*) AS target_rows FROM booking_sessions WHERE ticket_category = 'VIP';` returned **`2`** (`(101, 'SESS-A2')` at `1200.00 -> 1320.00` and `(105, 'SESS-D1')` at `1500.00 -> 1650.00`).
- **Step 3 (Execute UPDATE):**
  ```sql
  UPDATE booking_sessions
  SET ticket_price = ROUND(ticket_price * 1.10, 2)
  WHERE ticket_category = 'VIP';
  ```
- **Step 4 (Verify Changes):**
  ```sql
  SELECT booking_id, session_code, ticket_category, ticket_price
  FROM booking_sessions
  WHERE ticket_category = 'VIP';
  ```
  Verified output: `(101, 'SESS-A2', 'VIP', 1320.00)` and `(105, 'SESS-D1', 'VIP', 1650.00)`.

### Safe Change Loop: DELETE of `V-TEMP`
- **Step 1 (Preview Rows):**
  ```sql
  SELECT venue_code, venue_name, venue_city, venue_capacity
  FROM venues
  WHERE venue_code = 'V-TEMP';
  ```
- **Step 2 (Confirm Target Count):**
  `SELECT COUNT(*) AS target_rows FROM venues WHERE venue_code = 'V-TEMP';` returned **`1`** (`V-TEMP | Temporary Annex Pavilion | Makati | 50`).
- **Step 3 (Execute DELETE):**
  ```sql
  DELETE FROM venues
  WHERE venue_code = 'V-TEMP';
  ```
- **Step 4 (Verify Changes):**
  ```sql
  SELECT venue_code, venue_name, venue_city, venue_capacity
  FROM venues
  ORDER BY venue_code;
  ```
  Verified output: `V-TEMP` is removed; the 4 remaining venues (`V-BAY`, `V-CAMPUS`, `V-METRO`, `V-PARK`) are intact.

### Evidence: Constraint Protection Verification

- **Invalid SQL Statement:**
  ```sql
  INSERT INTO booking_sessions (booking_id, session_code, ticket_category, ticket_price, tickets_booked)
  VALUES (102, 'SESS-ERR', 'Standard', -100.00, 2);
  ```
- **MySQL Error Message Received:**
  ```text
  ERROR 3819 (HY000) at line 1: Check constraint 'chk_ticket_price' is violated.
  ```

### Reflection
Why is the `DELETE` targeted by primary key rather than by venue name?

The primary key (`venue_code = 'V-TEMP'`) is guaranteed unique and immutable, so it can match at most one exact row. Targeting by `venue_name` risks deleting multiple rows if two branches or pavilions share a similar name, or deleting zero rows if capitalization or spacing differs, causing unintended data loss or missed cleanup.

---

## Task 4: Filtering, Functions & Aggregate Analytics

### Approach
All four analytical queries are stored in [task4_queries.sql](task4_queries.sql) and run against the updated post-Task 3 normalized tables. I used explicit parentheses in Query 1 to override `AND`-before-`OR` precedence, combined `CONCAT`, `UPPER`, `DATE_FORMAT`, `DATEDIFF`, and `LIMIT` in Query 2, applied both `%` and `_` wildcards in Query 3, and grouped revenue by venue with a post-aggregation `HAVING` filter in Query 4.

### Query 1: Compound Logical Filtering with Precedence
**SQL Query:**
```sql
SELECT booking_id, session_code, ticket_category, ticket_price, tickets_booked
FROM booking_sessions
WHERE (ticket_category = 'VIP' OR ticket_price >= 500.00)
  AND tickets_booked >= 2
ORDER BY ticket_price DESC, booking_id ASC;
```
**Output:**
```text
+------------+--------------+-----------------+--------------+----------------+
| booking_id | session_code | ticket_category | ticket_price | tickets_booked |
+------------+--------------+-----------------+--------------+----------------+
|        101 | SESS-A2      | VIP             |      1320.00 |              2 |
|        106 | SESS-D2      | Standard        |       600.00 |              6 |
|        101 | SESS-A1      | Standard        |       500.00 |              4 |
+------------+--------------+-----------------+--------------+----------------+
```
*(Without parentheses, `AND` would bind tighter than `OR`, wrongly returning `(105, 'SESS-D1')` VIP even though it only has `1` ticket booked.)*

### Query 2: Scalar String & Date Functions
**SQL Query:**
```sql
SELECT b.booking_id,
       CONCAT(UPPER(v.venue_code), ' - ', b.event_title) AS event_label,
       DATE_FORMAT(b.booking_date, '%b %d, %Y') AS formatted_date,
       DATEDIFF(b.booking_date, '2025-04-01') AS days_into_april
FROM bookings AS b
INNER JOIN venues AS v ON b.venue_code = v.venue_code
ORDER BY b.booking_date ASC
LIMIT 5;
```
**Output:**
```text
+------------+-------------------------------------+----------------+-----------------+
| booking_id | event_label                         | formatted_date | days_into_april |
+------------+-------------------------------------+----------------+-----------------+
|        101 | V-METRO - Modern Web & DB Summit    | Apr 10, 2025   |               9 |
|        102 | V-BAY - Urban Ecology Seminar       | Apr 12, 2025   |              11 |
|        103 | V-METRO - AI & Cloud Infrastructure | Apr 15, 2025   |              14 |
|        104 | V-BAY - Community Climate Action    | Apr 18, 2025   |              17 |
|        105 | V-PARK - Health Informatics 2025    | Apr 20, 2025   |              19 |
+------------+-------------------------------------+----------------+-----------------+
```

### Query 3: Pattern Matching with LIKE Wildcards
**SQL Query:**
```sql
SELECT o.organizer_name, o.organizer_email, b.booking_id, bs.session_code, bs.ticket_category
FROM organizers AS o
INNER JOIN bookings AS b ON o.organizer_id = b.organizer_id
INNER JOIN booking_sessions AS bs ON b.booking_id = bs.booking_id
WHERE o.organizer_email LIKE '%.ph'
   OR bs.session_code LIKE 'SESS-A_'
ORDER BY b.booking_id, bs.session_code;
```
**Output:**
```text
+-------------------------+-------------------------+------------+--------------+-----------------+
| organizer_name          | organizer_email         | booking_id | session_code | ticket_category |
+-------------------------+-------------------------+------------+--------------+-----------------+
| Tech Forward PH         | info@techforward.ph     |        101 | SESS-A1      | Standard        |
| Tech Forward PH         | info@techforward.ph     |        101 | SESS-A2      | VIP             |
| Innovate Campus Lab     | lead@innovatecampus.edu |        103 | SESS-A1      | Student         |
| Digital Health Alliance | care@digitalhealth.ph   |        105 | SESS-D1      | VIP             |
| Digital Health Alliance | care@digitalhealth.ph   |        106 | SESS-D2      | Standard        |
+-------------------------+-------------------------+------------+--------------+-----------------+
```

### Query 4: GROUP BY and HAVING Summary
**SQL Query:**
```sql
SELECT v.venue_code,
       v.venue_name,
       COUNT(bs.session_code) AS total_sessions,
       SUM(bs.tickets_booked) AS total_tickets,
       SUM(bs.ticket_price * bs.tickets_booked) AS total_revenue
FROM venues AS v
INNER JOIN bookings AS b ON v.venue_code = b.venue_code
INNER JOIN booking_sessions AS bs ON b.booking_id = bs.booking_id
GROUP BY v.venue_code, v.venue_name
HAVING SUM(bs.ticket_price * bs.tickets_booked) > 3000.00
ORDER BY total_revenue DESC;
```
**Output:**
```text
+------------+------------------------------+----------------+---------------+---------------+
| venue_code | venue_name                   | total_sessions | total_tickets | total_revenue |
+------------+------------------------------+----------------+---------------+---------------+
| V-METRO    | Metro Tech Auditorium        |              3 |            16 |       7140.00 |
| V-PARK     | Greenfield Innovation Center |              2 |             7 |       5250.00 |
+------------+------------------------------+----------------+---------------+---------------+
```

### Reflection
Why does Query 4 filter with `HAVING` instead of `WHERE`?

In SQL's logical execution order, `WHERE` filters individual rows before `GROUP BY` runs, so aggregate sums like `SUM(bs.ticket_price * bs.tickets_booked)` do not exist yet and cannot be placed in `WHERE`. `HAVING` executes after `GROUP BY` computes each venue's total revenue, allowing the query to keep only venues exceeding `3000.00` (dropping `V-BAY` at `2800.00`).

---

## Task 5: Multi-Table Joins & Outer Join Diagnostics

### Approach
All queries are stored in [task5_joins.sql](task5_joins.sql). For the main report, I started from `bookings` (`b`) and joined `organizers` (`o`) on `b.organizer_id = o.organizer_id`, `venues` (`v`) on `b.venue_code = v.venue_code`, and `booking_sessions` (`bs`) on `b.booking_id = bs.booking_id`. For outer-join diagnostics, I started from `venues` (`v`) and `LEFT JOIN`ed `bookings` (`b`) on `v.venue_code = b.venue_code` to expose unbooked venues (`V-CAMPUS`) and demonstrate the silent inner join trap.

### 1. Multi-Table INNER JOIN
**SQL Query:**
```sql
SELECT b.booking_id,
       b.booking_date,
       b.event_title,
       o.organizer_name,
       v.venue_name,
       bs.session_code,
       bs.ticket_category,
       bs.tickets_booked,
       bs.ticket_price,
       bs.tickets_booked * bs.ticket_price AS session_revenue
FROM bookings AS b
INNER JOIN organizers AS o ON b.organizer_id = o.organizer_id
INNER JOIN venues AS v ON b.venue_code = v.venue_code
INNER JOIN booking_sessions AS bs ON b.booking_id = bs.booking_id
ORDER BY b.booking_id, bs.session_code;
```
**Output:**
```text
+------------+--------------+-----------------------------+-------------------------+------------------------------+--------------+-----------------+----------------+--------------+-----------------+
| booking_id | booking_date | event_title                 | organizer_name          | venue_name                   | session_code | ticket_category | tickets_booked | ticket_price | session_revenue |
+------------+--------------+-----------------------------+-------------------------+------------------------------+--------------+-----------------+----------------+--------------+-----------------+
|        101 | 2025-04-10   | Modern Web & DB Summit      | Tech Forward PH         | Metro Tech Auditorium        | SESS-A1      | Standard        |              4 |       500.00 |         2000.00 |
|        101 | 2025-04-10   | Modern Web & DB Summit      | Tech Forward PH         | Metro Tech Auditorium        | SESS-A2      | VIP             |              2 |      1320.00 |         2640.00 |
|        102 | 2025-04-12   | Urban Ecology Seminar       | Green Earth Initiative  | Bayview Convention Hall      | SESS-B1      | Standard        |              5 |       350.00 |         1750.00 |
|        103 | 2025-04-15   | AI & Cloud Infrastructure   | Innovate Campus Lab     | Metro Tech Auditorium        | SESS-A1      | Student         |             10 |       250.00 |         2500.00 |
|        104 | 2025-04-18   | Community Climate Action    | Green Earth Initiative  | Bayview Convention Hall      | SESS-C1      | Standard        |              3 |       350.00 |         1050.00 |
|        105 | 2025-04-20   | Health Informatics 2025     | Digital Health Alliance | Greenfield Innovation Center | SESS-D1      | VIP             |              1 |      1650.00 |         1650.00 |
|        106 | 2025-04-22   | Telemedicine Implementation | Digital Health Alliance | Greenfield Innovation Center | SESS-D2      | Standard        |              6 |       600.00 |         3600.00 |
+------------+--------------+-----------------------------+-------------------------+------------------------------+--------------+-----------------+----------------+--------------+-----------------+
```

### 2. Finding Unbooked Venues (LEFT JOIN ... IS NULL)
**SQL Query:**
```sql
SELECT v.venue_code, v.venue_name, v.venue_city, v.venue_capacity
FROM venues AS v
LEFT JOIN bookings AS b ON v.venue_code = b.venue_code
WHERE b.booking_id IS NULL
ORDER BY v.venue_code;
```
**Output:**
```text
+------------+------------------------+-------------+----------------+
| venue_code | venue_name             | venue_city  | venue_capacity |
+------------+------------------------+-------------+----------------+
| V-CAMPUS   | Campus Innovation Hall | Quezon City |            200 |
+------------+------------------------+-------------+----------------+
```

### 3. The "Silent Inner Join" Trap Comparison
- **Version A (Flawed WHERE filter):**
  ```sql
  SELECT v.venue_code, v.venue_name, b.booking_id, b.booking_date
  FROM venues AS v
  LEFT JOIN bookings AS b ON v.venue_code = b.venue_code
  WHERE b.booking_date >= '2025-04-15'
  ORDER BY v.venue_code, b.booking_id;
  ```
  *Result / Behavior:* Returns **4 rows** (`V-BAY` 104, `V-METRO` 103, `V-PARK` 105, `V-PARK` 106). Unbooked venue `V-CAMPUS` is silently dropped, behaving identically to an `INNER JOIN`.

- **Version B (Correct ON condition):**
  ```sql
  SELECT v.venue_code, v.venue_name, b.booking_id, b.booking_date
  FROM venues AS v
  LEFT JOIN bookings AS b
    ON v.venue_code = b.venue_code
   AND b.booking_date >= '2025-04-15'
  ORDER BY v.venue_code, b.booking_id;
  ```
  *Result / Behavior:* Returns **5 rows** — the same 4 booking rows **plus** `V-CAMPUS | Campus Innovation Hall | NULL | NULL`, preserving all venues on the left side.

- **Technical Explanation:**
  Because `WHERE` runs **after** the `LEFT JOIN` completes, any unmatched left-table row (`V-CAMPUS`) has `NULL` in `b.booking_date`. Testing `NULL >= '2025-04-15'` evaluates to `UNKNOWN`, which `WHERE` rejects, silently converting the outer join into an inner join. Moving `AND b.booking_date >= '2025-04-15'` into the `ON` clause filters which right-table bookings are eligible to match while preserving unmatched venues from `venues`.

### Reflection
Why is `= NULL` the wrong way to find unbooked venues, and what is the correct test?

In SQL's three-valued logic, `NULL` means the absence of a value rather than an equalable value, so `b.booking_id = NULL` always evaluates to `UNKNOWN` (never `TRUE`) and returns zero rows. The correct test is `WHERE b.booking_id IS NULL`, which explicitly checks whether the right-side join key failed to match any row.

---

## Task 6: Schema Evolution & Cross-Week Synthesis

### Approach
In [task6_evolution.sql](task6_evolution.sql), I evolved `venues` by adding `venue_status VARCHAR(20) NOT NULL DEFAULT 'ACTIVE'` alongside a named `CHECK` constraint restricting status values to `'ACTIVE'`, `'MAINTENANCE'`, and `'CLOSED'`—covering the real operational lifecycle of campus and community event spaces. I then updated `V-PARK` by its primary key to `'MAINTENANCE'`, verified that an invalid status (`'RETIRED'`) is rejected by MySQL, and built an integrated synthesis report combining `LEFT JOIN`, `COALESCE`, `COUNT(DISTINCT ...)`, `SUM`, `GROUP BY`, and `ORDER BY`.

### 1. ALTER TABLE Statement & Status Constraint
```sql
ALTER TABLE venues
ADD COLUMN venue_status VARCHAR(20) NOT NULL DEFAULT 'ACTIVE',
ADD CONSTRAINT chk_venue_status
    CHECK (venue_status IN ('ACTIVE', 'MAINTENANCE', 'CLOSED'));
```

### 2. Targeted Primary-Key UPDATE
```sql
UPDATE venues
SET venue_status = 'MAINTENANCE'
WHERE venue_code = 'V-PARK';
```

### 3. Constraint Test (invalid status)
- **Invalid SQL Statement:**
  ```sql
  UPDATE venues
  SET venue_status = 'RETIRED'
  WHERE venue_code = 'V-PARK';
  ```
- **MySQL Error Message Received:**
  ```text
  ERROR 3819 (HY000) at line 1: Check constraint 'chk_venue_status' is violated.
  ```

### 4. Integrated Synthesis Report Query
**SQL Query:**
```sql
SELECT v.venue_code,
       v.venue_name,
       v.venue_city,
       v.venue_status,
       COUNT(DISTINCT b.booking_id) AS total_bookings,
       COUNT(bs.session_code) AS total_sessions,
       COALESCE(SUM(bs.tickets_booked), 0) AS total_tickets,
       COALESCE(SUM(bs.ticket_price * bs.tickets_booked), 0.00) AS total_revenue
FROM venues AS v
LEFT JOIN bookings AS b ON v.venue_code = b.venue_code
LEFT JOIN booking_sessions AS bs ON b.booking_id = bs.booking_id
GROUP BY v.venue_code, v.venue_name, v.venue_city, v.venue_status
ORDER BY total_revenue DESC, v.venue_code ASC;
```
**Output:**
```text
+------------+------------------------------+-------------+--------------+----------------+----------------+---------------+---------------+
| venue_code | venue_name                   | venue_city  | venue_status | total_bookings | total_sessions | total_tickets | total_revenue |
+------------+------------------------------+-------------+--------------+----------------+----------------+---------------+---------------+
| V-METRO    | Metro Tech Auditorium        | Quezon City | ACTIVE       |              2 |              3 |            16 |       7140.00 |
| V-PARK     | Greenfield Innovation Center | Pasig       | MAINTENANCE  |              2 |              2 |             7 |       5250.00 |
| V-BAY      | Bayview Convention Hall      | Manila      | ACTIVE       |              2 |              2 |             8 |       2800.00 |
| V-CAMPUS   | Campus Innovation Hall       | Quezon City | ACTIVE       |              0 |              0 |             0 |          0.00 |
+------------+------------------------------+-------------+--------------+----------------+----------------+---------------+---------------+
```

### Reflection
Why does adding `NOT NULL DEFAULT 'ACTIVE'` succeed on a table that already holds rows?

When you add a `NOT NULL` column with an explicit `DEFAULT 'ACTIVE'` value, MySQL automatically backfills `'ACTIVE'` into every existing row in `venues` (`V-BAY`, `V-CAMPUS`, `V-METRO`, `V-PARK`). Because every row immediately satisfies both `NOT NULL` and `CHECK (venue_status IN ('ACTIVE', 'MAINTENANCE', 'CLOSED'))`, the schema change succeeds cleanly without failing on existing data.

---

## Task 7: Self-Review & Reflection

### Self-Audit Checklist
- [x] All three anomalies (update, insert, delete) clearly explained with examples
- [x] Schema systematically normalized from flat table $\rightarrow$ 1NF $\rightarrow$ 2NF $\rightarrow$ 3NF
- [x] Speakers modeled with a junction table
- [x] All primary keys underlined and foreign keys marked in schema notation
- [x] DDL created with `NOT NULL`, `UNIQUE`, `DEFAULT`, and `CHECK` constraints
- [x] 4-step Safe Change Loop followed for the `UPDATE` and the `DELETE`
- [x] Invalid insert correctly triggered and documented MySQL constraint error
- [x] Query 1 properly uses parentheses for `AND` / `OR` operator precedence
- [x] Query 4 properly uses `HAVING` instead of `WHERE` for aggregate filter
- [x] Outer join missing-record query uses `IS NULL` check
- [x] Silent inner join trap clearly explained with both query variations
- [x] `ALTER TABLE` successfully executed and invalid status rejected
- [x] Integrated synthesis report combines joins, aggregation, grouping, and ordering

### Concluding Reflection
1. What was the most significant challenge when decomposing the unnormalized flat table into 3NF, and how did separating entities improve data integrity?

   The most significant challenge was recognizing that `session_code` (`SESS-A1`) is reused across two distinct bookings (`101` and `103`) with different ticket categories, prices, and speaker assignments, which meant `booking_sessions` had to keep the composite key `(booking_id, session_code)` while `bookings` split out booking-level attributes and `session_speakers` resolved the many-to-many speaker relationship cleanly. Separating `organizers`, `venues`, `bookings`, `booking_sessions`, `speakers`, and `session_speakers` improved data integrity immediately: each organizer, venue, and speaker is stored once as a single source of truth, new venues like `V-CAMPUS` can be registered without fake bookings, foreign keys block orphaned records, and `CHECK` / `UNIQUE` / `NOT NULL` guardrails reject bad writes at the database layer.

2. What are the practical performance tradeoffs between keeping a single flat table versus querying multiple normalized tables using `JOIN`s in a high-traffic production environment?

   A single flat table avoids runtime `JOIN` overhead on simple reads, which can make ad-hoc scans slightly faster, but it wastes storage, bloats indexes with duplicated text, slows down updates because one venue or organizer change must lock and rewrite many rows, and creates severe data-inconsistency risks under concurrent writes. A normalized 3NF schema makes writes (`INSERT`, `UPDATE`, `DELETE`) fast, small, and consistent with minimal lock contention, at the tradeoff of requiring multi-table `JOIN`s on read-heavy dashboards—a cost that production systems easily manage with primary/foreign-key indexes, covering indexes, read replicas, or selective materialized summary views for analytics.
