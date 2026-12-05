# INFOMAN1 Week 18 — Final Technical Defense & Lecture Explanation

**Student:** Red Cyrus Oloresisimo (2510818) — BSIT-II  
**Project:** Veterinary Clinic Management System (`vetclinic_final`)  
**Frozen Release:** `week18/release/` + `app/src/VetClinicApp.java` (MySQL **9.7.2** InnoDB, JDK **25.0.1**)  
**Walkthrough Reference:** See `week18/submission.md` §2 (Chapters 1–8)

---

## 1. Problem, Relational Design, and 3NF Normalization Defense *(Ch. 1–2)*

A veterinary clinic tracks pet owners, licensed veterinarians, registered pets, vaccine inventory, scheduled appointments, and administered immunizations without duplicating contact details or allowing negative vaccine stock. Six InnoDB tables in `week18/release/schema.sql` (diagrammed in `week13/erd.png`) satisfy all six core requirements:

- **Relationships and cardinalities:**
  - `owner (1) ── (0..*) pet` via `pet.owner_id -> owner.owner_id` (`fk_pet_owner`, `NOT NULL`, `ON DELETE RESTRICT`).
  - `pet (1) ── (0..*) appointment` and `veterinarian (1) ── (0..*) appointment` via `fk_appointment_pet` and `fk_appointment_vet`.
  - `pet (0..*) ── (0..*) vaccine` resolved by `vaccination_record` with composite PK `(pet_id, vaccine_id, vaccination_date)` plus `fk_vacc_pet`, `fk_vacc_vaccine`, and `fk_vacc_vet` (preserving which vet administered each dose and allowing booster doses on later dates while blocking same-day duplicates).
- **Functional dependency & prevented anomaly (3NF):** In `pet`, `owner_id -> first_name, last_name, phone_number, email` belongs exclusively in `owner` rather than inside `pet` or `appointment`. Keeping owner attributes in `owner` removes transitive dependencies (`pet_id -> owner_id -> email`) and prevents update anomalies (changing Maria Santos's phone number touches 1 row in `owner`, not every appointment for Bantay and Muning), insertion anomalies (registering an owner before adding a pet), and deletion anomalies (removing a pet does not erase its owner). Repeated `owner_id` values in `pet` are required foreign keys, not normalization violations.
- **Integrity & deletion policy choices:** Exact `DECIMAL(8,2)` stores fees without floating-point drift; `UNIQUE` enforces `uq_owner_phone`, `uq_owner_email`, `uq_vet_license`, and `uq_vaccine_name`; `CHECK` enforces `age <= 40` (`TINYINT UNSIGNED` ensures `>= 0`), `doses_available >= 0`, `unit_fee >= 0.00`, `consultation_fee >= 0.00`, and valid appointment status enum values. `ON DELETE RESTRICT` prevents cascading away historical clinical records (verified live in `week18/evidence/02_final_app_crud_and_tx.txt`: `DELETE /api/owners/1` → `409 Conflict` / MySQL `ERROR 1451`).

---

## 2. SQL View, Aggregate Report, and Query-Plan Interpretation *(Ch. 4)*

Both reporting views live in `week18/release/views.sql`:

- **`v_appointment_schedule`:** Joins `appointment`, `pet`, `owner`, and `veterinarian` into a single 5-row operational schedule exposing formatted names, phone, specialization, status, and fee. Filtering by `?status=CANCELLED` returns `200 OK` `[]` (valid empty result), while `?status=SCHEDULED` returns 3 rows (`Rocky`, `Snowball`, `Luna`).
- **`v_vaccine_inventory_usage`:** Uses `vaccine LEFT JOIN vaccination_record` with `COUNT(vr.pet_id) AS doses_administered`. On the seeded baseline (`evidence/01_final_clean_install_and_views.txt`), `Anti-Rabies 1-Year` shows `25` available / `2` administered and zero-record fixture `Bordetella Oral` shows `8` available / `0` administered. As proved in `week16/evidence/01_verification_sql_run.txt`, using `COUNT(*)` instead of `COUNT(vr.pet_id)` would falsely report `1` for `Bordetella Oral`, and putting a child date filter inside `WHERE` instead of `ON` silently drops unvaccinated pets (`Snowball`, `Luna`: 3 rows instead of 5).
- **Live base-data reflection (views are queries, not snapshots):** Updating `vaccine_id = 4` (`doses_available = 12`) immediately changed `v_vaccine_inventory_usage` to `12` without recreating the view, and rolling back returned it to `8` (`evidence/01_final_clean_install_and_views.txt`). Similarly, committing a real vaccination through `VetClinicApp` updated `GET /api/vaccines` live to `doses_available: 7, doses_administered: 1` (`evidence/02_final_app_crud_and_tx.txt`).
- **Query plan (`EXPLAIN`, `week16/evidence/01_verification_sql_run.txt`):** On MySQL `9.7.2`, the 4-table filtered schedule query scans `appointment.PRIMARY` (5 rows, `cost=0.75`), filters `status = 'SCHEDULED'`, and resolves `veterinarian`, `pet`, and `owner` via `Single-row index lookup` on each `PRIMARY` key (`cost=0.35` each; total `1.8`). At production scale, a composite index `idx_appointment_status_date (status, appointment_date)` is the right candidate, trading modest write/storage overhead on status updates for avoiding historical scans.

---

## 3. Transaction Boundaries, ACID, Savepoints, and Concurrency *(Ch. 5)*

**Business invariant:** `vaccine.doses_available` must never go negative, and every stock decrement must have exactly one matching `vaccination_record` row.

- **Application boundary (`app/src/VetClinicApp.java`, `handleAdministerVaccination`, lines 655–765):**
  1. Validates required fields, integer IDs, and ISO `LocalDate` **before** opening a connection.
  2. Opens **one** JDBC `Connection` and sets `conn.setAutoCommit(false)` so both mutations share one transaction.
  3. Locks the target row with `SELECT vaccine_name, doses_available FROM vaccine WHERE vaccine_id = ? FOR UPDATE`, executes conditional `UPDATE vaccine SET doses_available = doses_available - 1 WHERE vaccine_id = ? AND doses_available > 0`, and verifies `changed == 1`.
  4. Inserts the `vaccination_record` row on the **same `Connection`**.
  5. Calls `conn.commit()` only after both succeed; any `SQLException` executes `conn.rollback()` inside `catch` and restores `setAutoCommit(true)` in `finally`.
- **ACID in action:** **Atomicity** is proved when `pet_id=999` fails `fk_vacc_pet` (`ERROR 1452` → `400`) after stock decrement and rolls back completely (`Anti-Rabies` stays `25`, `evidence/02_final_app_crud_and_tx.txt`); **Consistency** is enforced by `chk_vaccine_doses`, PK, and FKs; **Isolation** is protected against competing last-dose requests by `SELECT ... FOR UPDATE` + conditional `WHERE doses_available > 0` (eliminating the read-then-decrement race); **Durability** is ensured by InnoDB redo logging after `commit()` (confirmed on separate MySQL connections).
- **Partial vs. full rollback (`SAVEPOINT`):** In `evidence/01_final_clean_install_and_views.txt` (and `week14/transactions.sql`), decrementing `5-in-1 DHPPiL` (`14 -> 13`), setting `SAVEPOINT after_stock_decrement`, inserting a mistaken record (`4 -> 5`), and running `ROLLBACK TO SAVEPOINT after_stock_decrement` undoes *only* the post-savepoint insert (`13` doses, `4` records) while keeping the transaction open; the subsequent full `ROLLBACK` restores the pre-transaction state (`14` doses, `4` records).

---

## 4. Privilege Separation, Integration Hygiene, and Recovery Rationale *(Ch. 6–7)*

- **Identity separation:** End users interact only with HTTP endpoints (`app/public/index.html` holds zero DB credentials). Backend requests run exclusively as `'vetclinic_app'@'127.0.0.1'` with 7 exact object-level grants (CRUD on `owner`/`pet`, `SELECT`/`UPDATE` on `vaccine`, `SELECT`/`INSERT` on `vaccination_record`, `SELECT` on `veterinarian` and both views — zero DDL and no `DELETE` on clinical history). Reporting uses `'vetclinic_report'@'127.0.0.1'` with `SELECT` solely on `v_appointment_schedule`; because the view runs under `SQL SECURITY DEFINER`, the report account reads all 5 curated rows while MySQL denies `INSERT INTO pet` and direct `SELECT FROM owner` with `ERROR 1142` (`evidence/03_final_privileges_and_restore.txt`). Admin `REVOKE` immediately blocks a fresh report session (`ERROR 1142`), and restoring only the view grant re-enables reporting.
- **Safe setup & separate-target recovery:** `mysqldump --single-transaction --no-tablespaces --set-gtid-purged=OFF --skip-add-locks` runs under a dedicated backup account (never the app user) against a frozen schema so InnoDB exports a consistent snapshot with `0` `CREATE DATABASE`/`USE` statements and `0` `mysql.*` system tables. Because raw `mysqldump 9.7.2` emits view `DEFINER=` clauses that trigger `ERROR 1227` for non-root restore accounts, we strip source-specific `DEFINER=` clauses before importing into a **new empty target** (`vetclinic_final_restore`) and re-apply `week18/release/views.sql` as the target maintainer, then provision grants from `access_control.sql`. Independent verification (`evidence/03_final_privileges_and_restore.txt` and `week17/restore_report.md`) confirmed identical table counts, working constraints, and complete source/target isolation.

---

## 5. Individual Ownership and Cross-Layer Defect Diagnosis *(Ch. 7–8)*

As an individual INFOMAN1-only project, I designed and verified every component end-to-end. Two real cross-layer defects caught during Week 16 integration testing illustrate how bugs were diagnosed and fixed at the responsible layer (`week16/defects.md`, `week16/evidence/04_defects_before_after.txt`):

1. **Malformed date (`2026-13-45`) in `POST /api/vaccinations/administer`:** Previously passed `isBlank()`, locked and decremented `vaccine` inside a transaction, hit MySQL `ERROR 1292 (22007)`, rolled back, and returned `HTTP 500`. Fixed in `VetClinicApp.java` (`handleAdministerVaccination`) by parsing `LocalDate.parse()` **before** opening any connection (`HTTP 400`) plus mapping `ErrorCode == 1292` to `400` in `catch` while keeping MySQL's `DATE` enforcement intact.
2. **Non-numeric path IDs (`/api/owners/abc`) and invalid owner emails (`not-an-email`):** Previously returned `HTTP 405` (because `parsePathId()` swallowed `NumberFormatException`) and saved `"not-an-email"` with `HTTP 201`. Fixed via `hasInvalidPathId()` (line 211) and `isValidEmail()` (line 219) in `handleOwners` (line 338) and `handlePets` (line 507), returning `HTTP 400` with `0` invalid rows stored, followed by full regression verification across all 14+ test cases.
