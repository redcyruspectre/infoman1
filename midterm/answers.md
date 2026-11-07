# INFOMAN1 — Midterm Practical Assessment: Answer Document

**Name:** Red Cyrus Oloresisimo  
**Student ID:** 2510818  
**Repository URL:** https://github.com/redcyruspectre/infoman1  
**Date Submitted:** November 7, 2026

---

## Task 1: Normalization Audit & 3NF Decomposition

### Approach
I loaded [eventhub_seed.sql](eventhub_seed.sql) into `eventhub_midterm` and audited all 7 rows of `event_booking_flat` against the composite primary key `(booking_id, session_code)`. I observed that `speaker_list` stores comma-separated names (1NF violation), `booking_id` alone determines booking-level facts across multiple sessions such as `(101, 'SESS-A1')` and `(101, 'SESS-A2')` (2NF violation), `SESS-A1` is reused under bookings `101` and `103` with different pricing/speakers, and organizer and venue details depend transitively on `organizer_id` and `venue_code` (3NF violation). I decomposed the flat table progressively from 1NF $\rightarrow$ 2NF $\rightarrow$ 3NF while preserving every relationship.

### 1. Data Anomalies in `event_booking_flat`

- **Update Anomaly:** Venue `V-METRO` (`Metro Tech Auditorium`, `Quezon City`, capacity `300`) repeats across 3 rows (`101/SESS-A1`, `101/SESS-A2`, `103/SESS-A1`), and organizer `2` (`Green Earth Initiative`, `contact@greenearth.org`) repeats across bookings `102` and `104`. Updating a venue's capacity or an organizer's email requires editing every matching row; missing even one row leaves inconsistent data.
- **Insertion Anomaly:** Because the primary key is `(booking_id, session_code)` and all columns except `speaker_list` are `NOT NULL`, a new partner venue (such as `V-CAMPUS`, `University Amphitheater`) or a new organizer cannot be registered before a booking and session exist without inventing fake `booking_id`, `session_code`, and ticket data.
- **Deletion Anomaly:** Organizer `3` (`Innovate Campus Lab`, `lead@innovatecampus.edu`) and speaker `Ms. Lim` appear solely on row `(103, 'SESS-A1')`. Deleting booking `103` permanently erases `Innovate Campus Lab`'s contact details and `Ms. Lim` from the system.

### 2. Functional Dependencies
- `(booking_id, session_code) -> ticket_category, ticket_price, tickets_booked` *(full key dependency; `speaker_list` is multi-valued)*
- `booking_id -> booking_date, event_title, organizer_id, organizer_name, organizer_email, venue_code, venue_name, venue_city, venue_capacity` *(partial dependency on part of the composite key)*
- `organizer_id -> organizer_name, organizer_email` *(transitive dependency via `booking_id -> organizer_id`)*
- `venue_code -> venue_name, venue_city, venue_capacity` *(transitive dependency via `booking_id -> venue_code`)*

### 3. Normalization Progression

- **First Normal Form (1NF):** Eliminate the multi-valued comma-separated `speaker_list` column so every cell holds a single atomic value. Model speakers as their own entity (`speakers`) and link each speaker atomically to its session through a many-to-many junction table (`session_speakers`), eliminating repeating groups.
- **Second Normal Form (2NF):** Separate all attributes that depend partially on `booking_id` alone (`booking_date`, `event_title`, `organizer_id`, `organizer_name`, `organizer_email`, `venue_code`, `venue_name`, `venue_city`, `venue_capacity`) into `bookings`. Keep `ticket_category`, `ticket_price`, and `tickets_booked` in `booking_sessions` keyed by `(booking_id, session_code)` because `SESS-A1` has distinct category, price, and ticket counts under booking `101` versus booking `103`.
- **Third Normal Form (3NF):** Remove transitive dependencies from `bookings` by extracting `organizers(organizer_id, organizer_name, organizer_email)` and `venues(venue_code, venue_name, venue_city, venue_capacity)`, leaving `organizer_id` and `venue_code` as foreign keys in `bookings`. Every non-key column across all 6 tables now depends directly and only on its table's primary key.

### 4. Final Relational Schema Notation

- `organizers`(<u>`organizer_id`</u>, `organizer_name`, `organizer_email`)
- `venues`(<u>`venue_code`</u>, `venue_name`, `venue_city`, `venue_capacity`)
- `bookings`(<u>`booking_id`</u>, `booking_date`, `event_title`, `booking_status`, `organizer_id` [FK], `venue_code` [FK])
- `booking_sessions`(<u>`booking_id`</u> [FK], <u>`session_code`</u>, `ticket_category`, `ticket_price`, `tickets_booked`)
- `speakers`(<u>`speaker_id`</u>, `speaker_name`)
- `session_speakers`(<u>`booking_id`</u> [FK], <u>`session_code`</u> [FK], <u>`speaker_id`</u> [FK])

### Evidence
- **1NF violation:** Rows `(101, 'SESS-A1')`, `(103, 'SESS-A1')`, `(104, 'SESS-C1')`, and `(106, 'SESS-D2')` pack two comma-separated speaker names into `speaker_list`.
- **2NF violation:** Rows `(101, 'SESS-A1')` and `(101, 'SESS-A2')` duplicate booking-level attributes (`2025-04-10`, `Modern Web & DB Summit`, organizer `1`, venue `V-METRO`) that depend only on `booking_id`.
- **3NF violation:** Venue details for `V-METRO` repeat across bookings `101` and `103`, `V-BAY` repeats across `102` and `104`, and `V-PARK` + organizer `4` (`Digital Health Alliance`) repeat across `105` and `106`.

### Reflection
Why does the many-to-many relationship between sessions and speakers require a junction table instead of another column?

One booked session can feature multiple speakers (e.g., `(101, 'SESS-A1')` has Dr. Perez and Engr. Cruz) and one speaker can present across multiple sessions (Dr. Perez speaks in both `(101, 'SESS-A1')` and `(103, 'SESS-A1')`). Adding extra columns like `speaker1`, `speaker2` violates 1NF with repeating groups, wastes space with `NULL`s, caps the number of speakers per session, and complicates queries. A junction table (`session_speakers`) stores one atomic row per session-speaker pair, scales to any number of speakers, enforces uniqueness via its composite primary key, and maintains referential integrity via foreign keys.

---

## Task 2: DDL Implementation with Constraints

### Approach
I created all 6 normalized 3NF tables in [task2_schema_ddl.sql](task2_schema_ddl.sql) using `InnoDB` in parent-before-child order (`organizers`, `venues`, `bookings`, `booking_sessions`, `speakers`, `session_speakers`). I chose exact domain data types (`INT`, `VARCHAR`, `DATE`, `DECIMAL(8,2)`) and added every required guardrail: `PRIMARY KEY` (including composite keys on `booking_sessions` and `session_speakers`), `FOREIGN KEY`, `NOT NULL`, `UNIQUE` (`organizer_email`, `speaker_name`), `DEFAULT` (`booking_status = 'CONFIRMED'`, `ticket_category = 'Standard'`, `tickets_booked = 1`), and `CHECK` (`venue_capacity > 0`, `ticket_price >= 0.00`, `tickets_booked > 0`).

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
    booking_status VARCHAR(20) NOT NULL DEFAULT 'CONFIRMED',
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
    CONSTRAINT chk_ticket_price CHECK (ticket_price >= 0.00),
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
+----------------+--------------+------+-----+-----------+-------+
| Field          | Type         | Null | Key | Default   | Extra |
+----------------+--------------+------+-----+-----------+-------+
| booking_id     | int          | NO   | PRI | NULL      |       |
| booking_date   | date         | NO   |     | NULL      |       |
| event_title    | varchar(150) | NO   |     | NULL      |       |
| booking_status | varchar(20)  | NO   |     | CONFIRMED |       |
| organizer_id   | int          | NO   | MUL | NULL      |       |
| venue_code     | varchar(20)  | NO   | MUL | NULL      |       |
+----------------+--------------+------+-----+-----------+-------+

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

Both `booking_sessions` and `session_speakers` needed composite primary keys. In `booking_sessions`, neither `booking_id` alone (booking `101` has two sessions) nor `session_code` alone (`SESS-A1` appears in both bookings `101` and `103` with different pricing) is unique, so `(booking_id, session_code)` is needed to identify each booked session uniquely. In `session_speakers`, the composite key `(booking_id, session_code, speaker_id)` uniquely identifies each session-speaker assignment and prevents duplicate links for the same speaker in the same session.

---

## Task 3: Data Migration & Safe DML Operations

### Approach
I populated all 6 normalized tables in parent-before-child order from `event_booking_flat` (`organizers`: 4 rows, `venues`: 3 rows, `bookings`: 6 rows, `booking_sessions`: 7 rows) using `INSERT INTO ... SELECT DISTINCT`. I extracted the 7 unique speaker names into `speakers` and dynamically populated all 11 atomic `session_speakers` links by matching `speakers.speaker_name` against `REPLACE(event_booking_flat.speaker_list, ', ', ',')` via `FIND_IN_SET`. I then inserted the unbooked venue `V-CAMPUS` (`University Amphitheater`, `Quezon City`, capacity `500`), applied the 4-step Safe Change Loop to the 10% ticket price increase (`WHERE ticket_price > 400.00`) and to the `V-TEMP` delete, and tested `CHECK (ticket_price >= 0.00)` with `-100.00`.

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

INSERT INTO venues (venue_code, venue_name, venue_city, venue_capacity)
VALUES ('V-CAMPUS', 'University Amphitheater', 'Quezon City', 500);
```

### Safe Change Loop: 10% Ticket Price Increase

- **Step 1 (Preview Rows):**
  ```sql
  SELECT booking_id, session_code, ticket_category, ticket_price,
         ROUND(ticket_price * 1.10, 2) AS projected_price
  FROM booking_sessions
  WHERE ticket_price > 400.00
  ORDER BY booking_id, session_code;
  ```
- **Step 2 (Confirm Target Count):**
  `SELECT COUNT(*) AS target_rows FROM booking_sessions WHERE ticket_price > 400.00;` returned **`4`** rows:
  - `(101, 'SESS-A1')` Standard: `500.00 -> 550.00`
  - `(101, 'SESS-A2')` VIP: `1200.00 -> 1320.00`
  - `(105, 'SESS-D1')` VIP: `1500.00 -> 1650.00`
  - `(106, 'SESS-D2')` Standard: `600.00 -> 660.00`
- **Step 3 (Execute UPDATE):**
  ```sql
  UPDATE booking_sessions
  SET ticket_price = ROUND(ticket_price * 1.10, 2)
  WHERE ticket_price > 400.00;
  ```
- **Step 4 (Verify Changes):**
  ```sql
  SELECT booking_id, session_code, ticket_category, ticket_price
  FROM booking_sessions
  ORDER BY booking_id, session_code;
  ```
  ```text
  +------------+--------------+-----------------+--------------+
  | booking_id | session_code | ticket_category | ticket_price |
  +------------+--------------+-----------------+--------------+
  |        101 | SESS-A1      | Standard        |       550.00 |
  |        101 | SESS-A2      | VIP             |      1320.00 |
  |        102 | SESS-B1      | Standard        |       350.00 |
  |        103 | SESS-A1      | Student         |       250.00 |
  |        104 | SESS-C1      | Standard        |       350.00 |
  |        105 | SESS-D1      | VIP             |      1650.00 |
  |        106 | SESS-D2      | Standard        |       660.00 |
  +------------+--------------+-----------------+--------------+
  ```

### Safe Change Loop: DELETE of `V-TEMP`
- **Step 1 (Preview Rows):**
  ```sql
  INSERT INTO venues (venue_code, venue_name, venue_city, venue_capacity)
  VALUES ('V-TEMP', 'Temporary Annex Pavilion', 'Makati', 50);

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
  ```text
  +------------+------------------------------+-------------+----------------+
  | venue_code | venue_name                   | venue_city  | venue_capacity |
  +------------+------------------------------+-------------+----------------+
  | V-BAY      | Bayview Convention Hall      | Manila      |            150 |
  | V-CAMPUS   | University Amphitheater      | Quezon City |            500 |
  | V-METRO    | Metro Tech Auditorium        | Quezon City |            300 |
  | V-PARK     | Greenfield Innovation Center | Pasig       |             80 |
  +------------+------------------------------+-------------+----------------+
  ```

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

The primary key (`venue_code = 'V-TEMP'`) is guaranteed unique and unchanging, ensuring the `DELETE` touches at most one exact row. Targeting by `venue_name` risks deleting multiple rows if two venues share a similar name, or deleting zero rows if spelling or whitespace differs.

---

## Task 4: Filtering, Functions & Aggregate Analytics

### Approach
All four analytical queries are saved in [task4_analytics.sql](task4_analytics.sql) and run against the post-Task 3 normalized database. I grouped the `OR` condition inside parentheses in Query 1 so `booking_date BETWEEN '2025-04-10' AND '2025-04-20'` applies to both branches, formatted `contact_card` with `CONCAT` and elapsed days with `DATEDIFF` in Query 2, filtered venue cities with `LIKE '%City'` and `LIKE 'M%'` in Query 3, and aggregated ticket volume and revenue by `ticket_category` with `HAVING SUM(tickets_booked) >= 5` in Query 4.

### Query 1: Compound Logical Filtering with Precedence
**SQL Query:**
```sql
SELECT b.booking_id,
       bs.session_code,
       b.booking_date,
       bs.ticket_category,
       bs.ticket_price
FROM bookings AS b
INNER JOIN booking_sessions AS bs ON b.booking_id = bs.booking_id
WHERE b.booking_date BETWEEN '2025-04-10' AND '2025-04-20'
  AND (bs.ticket_category = 'VIP' OR bs.ticket_price > 500.00)
ORDER BY b.booking_date, b.booking_id, bs.session_code;
```
**Output:**
```text
+------------+--------------+--------------+-----------------+--------------+
| booking_id | session_code | booking_date | ticket_category | ticket_price |
+------------+--------------+--------------+-----------------+--------------+
|        101 | SESS-A1      | 2025-04-10   | Standard        |       550.00 |
|        101 | SESS-A2      | 2025-04-10   | VIP             |      1320.00 |
|        105 | SESS-D1      | 2025-04-20   | VIP             |      1650.00 |
+------------+--------------+--------------+-----------------+--------------+
```
*(Without parentheses, `AND` binds tighter than `OR`, which would wrongly include `(106, 'SESS-D2')` from `2025-04-22` just because its price `660.00` exceeds `500.00`.)*

### Query 2: Scalar String & Date Functions
**SQL Query:**
```sql
SELECT b.booking_id,
       b.event_title,
       CONCAT(o.organizer_name, ' <', o.organizer_email, '>') AS contact_card,
       b.booking_date,
       DATEDIFF('2025-05-01', b.booking_date) AS days_before_may1
FROM bookings AS b
INNER JOIN organizers AS o ON b.organizer_id = o.organizer_id
ORDER BY b.booking_date, b.booking_id;
```
**Output:**
```text
+------------+-----------------------------+-------------------------------------------------+--------------+------------------+
| booking_id | event_title                 | contact_card                                    | booking_date | days_before_may1 |
+------------+-----------------------------+-------------------------------------------------+--------------+------------------+
|        101 | Modern Web & DB Summit      | Tech Forward PH <info@techforward.ph>           | 2025-04-10   |               21 |
|        102 | Urban Ecology Seminar       | Green Earth Initiative <contact@greenearth.org> | 2025-04-12   |               19 |
|        103 | AI & Cloud Infrastructure   | Innovate Campus Lab <lead@innovatecampus.edu>   | 2025-04-15   |               16 |
|        104 | Community Climate Action    | Green Earth Initiative <contact@greenearth.org> | 2025-04-18   |               13 |
|        105 | Health Informatics 2025     | Digital Health Alliance <care@digitalhealth.ph> | 2025-04-20   |               11 |
|        106 | Telemedicine Implementation | Digital Health Alliance <care@digitalhealth.ph> | 2025-04-22   |                9 |
+------------+-----------------------------+-------------------------------------------------+--------------+------------------+
```

### Query 3: Pattern Matching with LIKE Wildcards
**SQL Query:**
```sql
SELECT venue_code, venue_name, venue_city, venue_capacity
FROM venues
WHERE venue_city LIKE '%City'
   OR venue_city LIKE 'M%'
ORDER BY venue_code;
```
**Output:**
```text
+------------+-------------------------+-------------+----------------+
| venue_code | venue_name              | venue_city  | venue_capacity |
+------------+-------------------------+-------------+----------------+
| V-BAY      | Bayview Convention Hall | Manila      |            150 |
| V-CAMPUS   | University Amphitheater | Quezon City |            500 |
| V-METRO    | Metro Tech Auditorium   | Quezon City |            300 |
+------------+-------------------------+-------------+----------------+
```

### Query 4: GROUP BY and HAVING Summary
**SQL Query:**
```sql
SELECT ticket_category,
       SUM(tickets_booked) AS total_tickets_booked,
       SUM(tickets_booked * ticket_price) AS gross_revenue
FROM booking_sessions
GROUP BY ticket_category
HAVING SUM(tickets_booked) >= 5
ORDER BY gross_revenue DESC;
```
**Output:**
```text
+-----------------+----------------------+---------------+
| ticket_category | total_tickets_booked | gross_revenue |
+-----------------+----------------------+---------------+
| Standard        |                   18 |       8960.00 |
| Student         |                   10 |       2500.00 |
+-----------------+----------------------+---------------+
```

### Reflection
Why does Query 4 filter with `HAVING` instead of `WHERE`?

In SQL's execution order, `WHERE` filters individual rows before `GROUP BY` runs, so aggregate values like `SUM(tickets_booked)` do not exist yet and cannot be evaluated in `WHERE`. `HAVING` executes after `GROUP BY` aggregates each `ticket_category`, cleanly filtering out `VIP` (which has only `3` total tickets booked) while retaining `Standard` (`18`) and `Student` (`10`).

---

## Task 5: Multi-Table Joins & Outer Join Diagnostics

### Approach
All join queries are stored in [task5_joins.sql](task5_joins.sql). For the lossless report, I joined `bookings` (`b`) to `organizers` (`o`) on `b.organizer_id = o.organizer_id`, `venues` (`v`) on `b.venue_code = v.venue_code`, and `booking_sessions` (`bs`) on `b.booking_id = bs.booking_id`. For outer-join diagnostics, I started from `venues` (`v`) and `LEFT JOIN`ed `bookings` (`b`) on `v.venue_code = b.venue_code` to find unbooked venues (`V-CAMPUS`) and contrast Version A (`WHERE bs.ticket_category = 'VIP'`) against Version B (`AND bs.ticket_category = 'VIP'` inside `ON`).

### 1. Multi-Table INNER JOIN
**SQL Query:**
```sql
SELECT b.event_title,
       o.organizer_name,
       v.venue_name,
       bs.ticket_category,
       bs.tickets_booked,
       bs.tickets_booked * bs.ticket_price AS total_price
FROM bookings AS b
INNER JOIN organizers AS o ON b.organizer_id = o.organizer_id
INNER JOIN venues AS v ON b.venue_code = v.venue_code
INNER JOIN booking_sessions AS bs ON b.booking_id = bs.booking_id
ORDER BY b.booking_id, bs.session_code;
```
**Output:**
```text
+-----------------------------+-------------------------+------------------------------+-----------------+----------------+-------------+
| event_title                 | organizer_name          | venue_name                   | ticket_category | tickets_booked | total_price |
+-----------------------------+-------------------------+------------------------------+-----------------+----------------+-------------+
| Modern Web & DB Summit      | Tech Forward PH         | Metro Tech Auditorium        | Standard        |              4 |     2200.00 |
| Modern Web & DB Summit      | Tech Forward PH         | Metro Tech Auditorium        | VIP             |              2 |     2640.00 |
| Urban Ecology Seminar       | Green Earth Initiative  | Bayview Convention Hall      | Standard        |              5 |     1750.00 |
| AI & Cloud Infrastructure   | Innovate Campus Lab     | Metro Tech Auditorium        | Student         |             10 |     2500.00 |
| Community Climate Action    | Green Earth Initiative  | Bayview Convention Hall      | Standard        |              3 |     1050.00 |
| Health Informatics 2025     | Digital Health Alliance | Greenfield Innovation Center | VIP             |              1 |     1650.00 |
| Telemedicine Implementation | Digital Health Alliance | Greenfield Innovation Center | Standard        |              6 |     3960.00 |
+-----------------------------+-------------------------+------------------------------+-----------------+----------------+-------------+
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
+------------+-------------------------+-------------+----------------+
| venue_code | venue_name              | venue_city  | venue_capacity |
+------------+-------------------------+-------------+----------------+
| V-CAMPUS   | University Amphitheater | Quezon City |            500 |
+------------+-------------------------+-------------+----------------+
```

### 3. The "Silent Inner Join" Trap Comparison
- **Version A (Flawed WHERE filter):**
  ```sql
  SELECT v.venue_code, v.venue_name, b.booking_id,
         bs.session_code, bs.ticket_category, bs.ticket_price
  FROM venues AS v
  LEFT JOIN bookings AS b ON v.venue_code = b.venue_code
  LEFT JOIN booking_sessions AS bs ON b.booking_id = bs.booking_id
  WHERE bs.ticket_category = 'VIP'
  ORDER BY v.venue_code, b.booking_id;
  ```
  *Result / Behavior:* Returns only **2 rows** (`V-METRO` `101/SESS-A2` and `V-PARK` `105/SESS-D1`), silently dropping unbooked `V-CAMPUS` and non-VIP `V-BAY`.

- **Version B (Correct ON condition):**
  ```sql
  SELECT v.venue_code, v.venue_name, b.booking_id,
         bs.session_code, bs.ticket_category, bs.ticket_price
  FROM venues AS v
  LEFT JOIN bookings AS b ON v.venue_code = b.venue_code
  LEFT JOIN booking_sessions AS bs
    ON b.booking_id = bs.booking_id
   AND bs.ticket_category = 'VIP'
  ORDER BY v.venue_code, b.booking_id;
  ```
  *Result / Behavior:* Returns **7 rows** preserving **all 4 venues** (`V-BAY`, `V-CAMPUS`, `V-METRO`, and `V-PARK`), showing `VIP` session details where present and `NULL` where a venue or booking has no VIP session.

- **Technical Explanation:**
  Because `WHERE` executes **after** the `LEFT JOIN` finishes padding unmatched rows with `NULL`, checking `WHERE bs.ticket_category = 'VIP'` evaluates `NULL = 'VIP'` as `UNKNOWN` and discards every venue without a VIP session (`V-CAMPUS` and `V-BAY`), silently turning the `LEFT JOIN` into an `INNER JOIN`. Placing `AND bs.ticket_category = 'VIP'` directly in the `ON` clause filters which right-side rows qualify to match during the join while keeping every venue on the left.

### Reflection
Why is `= NULL` the wrong way to find unbooked venues, and what is the correct test?

In SQL's three-valued logic, `NULL` represents an unknown/missing value rather than a comparable value, so `b.booking_id = NULL` always evaluates to `UNKNOWN` (never `TRUE`) and returns zero rows. The correct test is `WHERE b.booking_id IS NULL`.

---

## Task 6: Schema Evolution & Cross-Week Synthesis

### Approach
In [task6_synthesis.sql](task6_synthesis.sql), I evolved `venues` via `ALTER TABLE` to add `venue_status VARCHAR(20) NOT NULL DEFAULT 'ACTIVE'` and a named `CHECK` constraint restricting values to `'ACTIVE'`, `'RENOVATION'`, and `'INACTIVE'`. I updated `V-PARK` to `'RENOVATION'` using its primary key, confirmed that setting an invalid status (`'CLOSED'`) raises MySQL `ERROR 3819`, and wrote the integrated synthesis report joining `venues`, `bookings`, and `booking_sessions` for `'ACTIVE'` venues with `HAVING AVG(bs.ticket_price) > 300.00` ordered by `total_revenue DESC`.

### 1. ALTER TABLE Statement & Status Constraint
```sql
ALTER TABLE venues
ADD COLUMN venue_status VARCHAR(20) NOT NULL DEFAULT 'ACTIVE',
ADD CONSTRAINT chk_venue_status
    CHECK (venue_status IN ('ACTIVE', 'RENOVATION', 'INACTIVE'));
```

### 2. Targeted Primary-Key UPDATE
```sql
UPDATE venues
SET venue_status = 'RENOVATION'
WHERE venue_code = 'V-PARK';
```

### 3. Constraint Test (invalid status)
- **Invalid SQL Statement:**
  ```sql
  UPDATE venues
  SET venue_status = 'CLOSED'
  WHERE venue_code = 'V-PARK';
  ```
- **MySQL Error Message Received:**
  ```text
  ERROR 3819 (HY000) at line 1: Check constraint 'chk_venue_status' is violated.
  ```

### 4. Integrated Synthesis Report Query
**SQL Query:**
```sql
SELECT v.venue_name,
       v.venue_city,
       COUNT(DISTINCT b.booking_id) AS total_bookings,
       SUM(bs.tickets_booked) AS total_attendees,
       ROUND(AVG(bs.ticket_price), 2) AS avg_ticket_price,
       SUM(bs.tickets_booked * bs.ticket_price) AS total_revenue
FROM venues AS v
INNER JOIN bookings AS b ON v.venue_code = b.venue_code
INNER JOIN booking_sessions AS bs ON b.booking_id = bs.booking_id
WHERE v.venue_status = 'ACTIVE'
GROUP BY v.venue_name, v.venue_city
HAVING AVG(bs.ticket_price) > 300.00
ORDER BY total_revenue DESC;
```
**Output:**
```text
+-------------------------+-------------+----------------+-----------------+------------------+---------------+
| venue_name              | venue_city  | total_bookings | total_attendees | avg_ticket_price | total_revenue |
+-------------------------+-------------+----------------+-----------------+------------------+---------------+
| Metro Tech Auditorium   | Quezon City |              2 |              16 |           706.67 |       7340.00 |
| Bayview Convention Hall | Manila      |              2 |               8 |           350.00 |       2800.00 |
+-------------------------+-------------+----------------+-----------------+------------------+---------------+
```

### Reflection
Why does adding `NOT NULL DEFAULT 'ACTIVE'` succeed on a table that already holds rows?

Because `DEFAULT 'ACTIVE'` tells MySQL what valid value to backfill into all existing rows (`V-BAY`, `V-CAMPUS`, `V-METRO`, `V-PARK`) during the `ALTER TABLE` operation. Every existing row immediately receives `'ACTIVE'`, satisfying both `NOT NULL` and `CHECK (venue_status IN ('ACTIVE', 'RENOVATION', 'INACTIVE'))` without error.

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

   The most significant challenge was noticing in Task 1 that `session_code` (`SESS-A1`) is reused across bookings `101` and `103` with different ticket categories (`Standard` vs. `Student`), prices (`500.00` vs. `250.00`), and speaker lists (`Dr. Perez, Engr. Cruz` vs. `Dr. Perez, Ms. Lim`). Keeping `(booking_id, session_code)` as the composite key of `booking_sessions` while extracting `bookings`, `organizers`, `venues`, `speakers`, and `session_speakers` preserved every relationship cleanly. Separating entities immediately eliminated all three anomalies: `V-CAMPUS` could be inserted in Task 3 without fake bookings, updating `V-PARK` to `'RENOVATION'` in Task 6 touched a single row, and `CHECK`/`UNIQUE`/`NOT NULL` constraints blocked negative prices (`-100.00`) and invalid statuses (`'CLOSED'`) at the database layer.

2. What are the practical performance tradeoffs between keeping a single flat table versus querying multiple normalized tables using `JOIN`s in a high-traffic production environment?

   A single flat table avoids runtime `JOIN` cost for simple read scans, but it wastes storage, bloats indexes with duplicated strings, slows down updates because changing one venue or organizer locks and rewrites many rows, and risks data corruption under concurrent writes. A normalized 3NF schema (like the 6-table `eventhub_midterm` design) keeps writes fast, atomic, and anomaly-free, at the cost of joining 3–4 tables for reports like Tasks 5 and 6—a read tradeoff that production databases handle efficiently with primary/foreign-key indexes, read replicas, or selective materialized summary views for analytics dashboards.
