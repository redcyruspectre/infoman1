# INFOMAN1 Week 14 (F2) - Checkpoint

**Student:** Red Cyrus Oloresisimo (2510818) — BSIT-II  
**Track:** INFOMAN1-only  
**Project:** Veterinary Clinic Management System (`vetclinic_final`) — continuing F1 without replacing the domain.

**This folder:** https://github.com/redcyruspectre/infoman1/tree/main/week14  
**Prerequisite F1 folder:** https://github.com/redcyruspectre/infoman1/tree/main/week13  
**Cumulative application:** https://github.com/redcyruspectre/infoman1/tree/main/app  
- Location: `app/` at the repository root (`app/src/VetClinicApp.java`, `app/public/index.html`, `app/.env.example`, `app/README.md`).

## 1. Prerequisites & Execution Order

No destructive schema changes were required for F2; `week14/` builds directly on the F1 scripts on **MySQL Server 9.7.2** (`InnoDB`):

```powershell
# 1. Initialize a clean disposable database using F1 scripts in order
mysql -h 127.0.0.1 -P 3307 -u root -p -e "CREATE DATABASE IF NOT EXISTS vetclinic_f2_test CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;"
Get-Content -Raw week13/schema.sql | mysql -h 127.0.0.1 -P 3307 -u root -p -D vetclinic_f2_test
Get-Content -Raw week13/seed.sql   | mysql -h 127.0.0.1 -P 3307 -u root -p -D vetclinic_f2_test
Get-Content -Raw week13/views.sql  | mysql -h 127.0.0.1 -P 3307 -u root -p -D vetclinic_f2_test

# 2. Run F2 SQL transaction scenarios (commit, post-write rollback, savepoint)
mysql -h 127.0.0.1 -P 3307 -u root -p -t -vvv --force vetclinic_f2_test < week14/transactions.sql

# 3. Compile and start the updated F2 Java/JDBC application (app/)
javac -d app/build app/src/VetClinicApp.java
java -cp "app/build;app/lib/mysql-connector-j-9.2.0.jar" VetClinicApp
```

## 2. Application CRUD & Delete Policy (`app/`)

- **Resource 1 — Owners (`/api/owners`, `/api/owners/{id}`):** Persisted `POST`, `GET` (list & detail), `PUT`, and `DELETE` via `PreparedStatement`. Validates required fields (`400`), surfaces unique email/phone conflicts (`409`), verifies record existence & affected row count (`affected == 1`, else `404`), and blocks deleting owners still linked to pets (`ERROR 1451 -> 409 Conflict`).
- **Resource 2 — Pets (`/api/pets`, `/api/pets/{id}`):** Persisted `POST`, `GET` (list with owner join & detail), `PUT`, and `DELETE` via `PreparedStatement`. Validates required fields and `0 <= age <= 40` (`400`), rejects nonexistent `owner_id` FK (`ERROR 1452 -> 400`), verifies `affected == 1` (`404` on missing ID), and blocks deleting pets with clinical history (`ERROR 1451 -> 409 Conflict`).
- **Atomic Business Workflow (`POST /api/vaccinations/administer`):** Opens one JDBC `Connection` (`setAutoCommit(false)`), locks `vaccine` with `SELECT ... FOR UPDATE`, runs conditional `UPDATE vaccine SET doses_available = doses_available - 1 WHERE vaccine_id = ? AND doses_available > 0` checking `changed == 1`, inserts into `vaccination_record` on the same connection, commits only if both succeed, and rolls back on any error.

## 3. Requirements, Source Files & Evidence

| # | Requirement / F2 Goal | Where it lives (SQL / app file) | Evidence file | Expected vs. actual result |
|---|---|---|---|---|
| CRUD-1 | Persisted Owners CRUD + invalid inputs + FK delete policy | `app/src/VetClinicApp.java` (`handleOwners`), `app/public/index.html` | `evidence/02_app_crud_owners.txt` | **Expected:** Create #5, Read #5, Update #5, reject blank email (`400`), dup email (`409`), missing #999 (`404`), block delete #1 (`409`), delete #5 (`200`), all matching MySQL. **Actual:** All passed and verified against `SELECT * FROM owner`. |
| CRUD-2 | Persisted Pets CRUD + relationship FK + delete policy | `app/src/VetClinicApp.java` (`handlePets`), `app/public/index.html` | `evidence/03_app_crud_pets.txt` | **Expected:** Create #6, Read #6, Update #6, reject FK `999` (`400`), `age=99` (`400`), missing #999 (`404`), block delete #1 (`409`), delete #6 (`200`), matching MySQL. **Actual:** All passed and verified against `SELECT * FROM pet`. |
| TX-1 | Successful atomic application workflow (2 records committed) | `app/src/VetClinicApp.java` (`handleAdministerVaccination`) | `evidence/04_app_tx_commit.txt` | **Expected:** `POST /api/vaccinations/administer` commits stock decrement (`8 -> 7`) + new `vaccination_record` (`4 -> 5`) visible on separate connection. **Actual:** `HTTP 201`, separate MySQL `SELECT` confirmed `doses_available = 7`, `5` records, and `v_vaccine_inventory_usage` showing `1` administered. |
| TX-2 | Controlled post-write application failure rolls back completely | `app/src/VetClinicApp.java` (`conn.rollback()`) | `evidence/05_app_tx_rollback.txt` | **Expected:** Invalid `pet_id=999` (`400`) and duplicate PK (`409`) after stock decrement leave zero partial change. **Actual:** Separate MySQL `SELECT` confirmed `vaccine_id=1` still `25`, `vaccine_id=3` still `10`, and `total_vacc_records` unchanged at `5`. |
| TX-3 | SQL Commit, Post-Write Rollback & Savepoint Partial vs. Full Rollback | `week14/transactions.sql` | `evidence/01_sql_transactions.txt` | **Expected:** Scenario 1 commits `8 -> 7`; Scenario 2 rolls back `10 -> 9 -> 10` on `ERROR 1452`; Scenario 3 `ROLLBACK TO SAVEPOINT` keeps `13` while undoing mistaken insert (`6 -> 5`), then full `ROLLBACK` restores `14`. **Actual:** Every stage matched exact row counts and separate-connection state. |

## 4. Application Transaction Code Path

`POST /api/vaccinations/administer` (`app/src/VetClinicApp.java`, line 833) → `handleAdministerVaccination(exchange, cfg)` (lines **622–737**):
1. Opens one JDBC `Connection` via `try (Connection conn = openConnection(cfg))` and disables autocommit (`conn.setAutoCommit(false)`, line **650**).
2. Locks the target vaccine row with `SELECT vaccine_name, doses_available FROM vaccine WHERE vaccine_id = ? FOR UPDATE` (line **655**); rolls back (`line 660`) and returns `404` if not found.
3. Executes conditional stock decrement `UPDATE vaccine SET doses_available = doses_available - 1 WHERE vaccine_id = ? AND doses_available > 0` and verifies `changed == 1`; if `0`, rolls back (`line 676`) and returns `409 Conflict`.
4. Executes `INSERT INTO vaccination_record (pet_id, vaccine_id, vet_id, vaccination_date, notes) VALUES (?, ?, ?, ?, ?)` on the **same `Connection`** and verifies `inserted == 1`.
5. Calls `conn.commit()` (line **704**) only after both writes succeed; any `SQLException` (`1452` FK / `1062` duplicate PK) enters `catch`, calls `conn.rollback()` (line **718**), and restores `conn.setAutoCommit(true)` in `finally` (line **730**).

## 5. Actual vs. Expected Summary

- **Owners & Pets CRUD:** Every Create, Read, Update, and Delete persisted to MySQL `9.7.2` and verified on a separate connection; all invalid inputs (`400`, `404`, `409`) returned structured JSON errors with 0 corrupted rows.
- **Application Atomic Commit:** `Bordetella Oral` stock moved `8 -> 7` atomically with `vaccination_record (5, 4, 3, '2026-11-22')` (`HTTP 201`).
- **Application Atomic Rollback:** Post-write FK (`ERROR 1452 -> HTTP 400`) and duplicate PK (`ERROR 1062 -> HTTP 409`) rolled back stock decrements completely (`25` and `10` untouched).
- **SQL Savepoint Proof:** Partial rollback undid only post-savepoint `INSERT` while keeping `doses_available = 13`; full `ROLLBACK` restored `14`.

## 6. Known Issues & Next Milestone Plan

- **No authentication/roles yet:** All endpoints are open on local `127.0.0.1` for F2; authentication, password hashing, and formal least-privilege `GRANT`/`REVOKE` verification on MySQL will be implemented in **Week 15 (F3)**.
- **Auto-increment ID gaps on failed inserts:** InnoDB consumes an auto-increment value even when an invalid `INSERT` fails a `UNIQUE` or `CHECK` constraint; this is expected InnoDB behavior and does not affect relational integrity.
- **Single-session concurrency proof:** The last-dose race condition and `SELECT ... FOR UPDATE` + conditional `UPDATE` guard are implemented in `VetClinicApp.java` and analyzed in `lecture.md`; multi-session stress testing is planned for Week 16 (F4).

## 7. Change Log (Week 13 to Week 14)

- Upgraded `app/src/VetClinicApp.java` and `app/public/index.html` from read-only (F1) to full persisted CRUD for **Owners** and **Pets** plus the atomic **Vaccination Administration** workflow (`POST /api/vaccinations/administer`) with `SELECT ... FOR UPDATE` and single-connection `commit()`/`rollback()`.
- Added `week14/transactions.sql` demonstrating commit, post-write failure full rollback, and savepoint partial vs. full rollback.
- Captured live SQL and HTTP/MySQL verification evidence in `week14/evidence/` (`01_`–`05_` + `README.md`) and wrote `week14/lecture.md` and `week14/checkpoint.md`.
