# Video Walkthrough Script — INFOMAN1 Prelim Lab Exam (3–5 Minutes)

Use this checklist while recording your screen and voice. Open **draw.io** (or the PNGs), **VS Code / GitHub**, and **Windows Terminal (`mysql -h 127.0.0.1 -P 3307 -u root -p toolshare_prelim`)** before hitting Record.

---

## 1. Introduction (20 seconds)
- **Show:** `prelim/prelim_exam.md`
- **Say:** "Hi, I'm Red Cyrus Oloresisimo, BSIT-II, Student ID 2510818. This is my INFOMAN1 Prelim Lab Exam for the ToolShare community tool library database, `toolshare_prelim`."

## 2. Conceptual & Logical ERD + Relational Schema (60 seconds)
- **Show:** `conceptual_erd.png` (or open `conceptual_erd.drawio` in draw.io), then `logical_erd.png` (or `logical_erd.drawio`).
- **Say:**
  - "In the Conceptual ERD, I identified four core entities: `storage_location`, `tool`, `member`, and `certification`."
  - "One storage location stores zero or many tools, while every tool must belong to exactly one storage location (`||` to `o<`)."
  - "There are three many-to-many relationships: tools require certifications, members earn certifications with a `completion_date`, and members borrow tools with a `borrow_date` and an optional `return_date`."
  - "In the Logical ERD, I resolved all three M:N relationships into junction tables: `tool_requirement` with composite key `(tool_id, cert_id)`, `member_certification` with composite key `(member_id, cert_id)` plus `completion_date`, and `borrowing` with a surrogate primary key `borrow_id` so the same member can borrow the same tool on multiple dates."

## 3. MySQL DDL Implementation & Verification (45 seconds)
- **Show:** `prelim/schema.sql`, then switch to Windows Terminal connected to MySQL.
- **Run in terminal:**
  ```sql
  USE toolshare_prelim;
  SHOW TABLES;
  DESCRIBE tool;
  DESCRIBE borrowing;
  ```
- **Say:**
  - "In `schema.sql`, I created the parent tables first (`storage_location`, `member`, `certification`), then `tool`, and finally the three junction tables so all seven foreign key constraints are enforced cleanly without turning off foreign key checks."
  - "Running `SHOW TABLES;` confirms all seven tables exist, and `DESCRIBE` confirms the primary keys, foreign key indexes (`MUL`), and nullable `return_date`."

## 4. SELECT & WHERE Queries (60 seconds)
- **Show:** Windows Terminal running the queries from `prelim/queries.sql`:
  ```sql
  SELECT tool_id, tool_name, category, location_code FROM tool WHERE category = 'Power Tools';
  SELECT tool_id, tool_name, category, purchase_date FROM tool WHERE purchase_date < '2024-01-01';
  SELECT member_id, member_name, join_date FROM member WHERE join_date > '2025-01-01';
  SELECT borrow_id, member_id, tool_id, borrow_date, return_date FROM borrowing WHERE return_date IS NULL;
  ```
- **Say:**
  - "Here I filter `tool` by equality (`category = 'Power Tools'`, 3 rows) and by relational operator (`purchase_date < '2024-01-01'`, 3 rows)."
  - "Next, filtering `member` by `join_date > '2025-01-01'` returns 4 members, and checking `return_date IS NULL` on `borrowing` returns the 2 tools currently on loan (`borrow_id` 2 and 3)."
  - "Notice that `SELECT` is read-only DQL, so we can explore the tables freely without risking changes to data or structure."

## 5. Schema-to-Query Mismatch, Diagnosis, and Fix (60 seconds)
- **Run in terminal:**
  ```sql
  SELECT member_id, member_name, phone FROM member WHERE phone LIKE '0917%';
  ALTER TABLE member MODIFY phone BIGINT NULL;
  SELECT member_id, member_name, phone FROM member WHERE phone LIKE '0917%';
  DESCRIBE member;
  SELECT member_id, member_name, phone FROM member;
  ALTER TABLE member MODIFY phone VARCHAR(20) NULL;
  UPDATE member SET phone = CONCAT('0', phone) WHERE phone IS NOT NULL AND phone NOT LIKE '0%';
  SELECT member_id, member_name, phone FROM member WHERE phone LIKE '0917%';
  ```
- **Say:**
  - "Finally, to demonstrate a mismatch spanning schema design and query behavior, our baseline query `WHERE phone LIKE '0917%'` returns all 6 members."
  - "When I deliberately change `member.phone` from `VARCHAR(20)` to `BIGINT`, MySQL succeeds with zero warnings, yet the exact same `SELECT` query suddenly returns `Empty set`."
  - "Using `DESCRIBE member;` and an unfiltered `SELECT`, I diagnosed that `BIGINT` stripped the leading zero from every phone number (`9171234567`)."
  - "I fixed the schema back to `VARCHAR(20)`, restored the leading zero with `UPDATE`, and verified all 6 rows return again. Thank you!"
