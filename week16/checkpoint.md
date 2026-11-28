# INFOMAN1 Week 16 (F4) — Checkpoint: Verified Database Integration

**Student:** Red Cyrus Oloresisimo (2510818) — BSIT-II  
**Track:** INFOMAN1-only  
**Project:** Veterinary Clinic Management System (`vetclinic_final`) — continuing F1–F3 without replacing the domain.

**This folder:** https://github.com/redcyruspectre/infoman1/tree/main/week16  
**Prior SQL folders:** https://github.com/redcyruspectre/infoman1/tree/main/week13 | https://github.com/redcyruspectre/infoman1/tree/main/week14 | https://github.com/redcyruspectre/infoman1/tree/main/week15  
**Cumulative application:** https://github.com/redcyruspectre/infoman1/tree/main/app (`app/src/VetClinicApp.java`, `app/public/index.html`, `app/.env.example`)

---

## 1. Environment and Accounts

| Item | Value |
|---|---|
| Database server | MySQL Community Server **9.7.2** (`127.0.0.1:3307`, InnoDB) |
| Development database | `vetclinic_final` (untouched by failure tests) |
| Disposable test database | `vetclinic_f4_test` (created from `week13/schema.sql`, `seed.sql`, `views.sql`; dropped after capture) |
| Restricted accounts | `vetclinic_app@127.0.0.1` (object-level runtime DML + view `SELECT`), `vetclinic_report@127.0.0.1` (`SELECT` on `v_appointment_schedule` only) |
| Application runtime | Java **25.0.1 LTS** + MySQL Connector/J **9.2.0** (`VetClinicApp.java`, zero auto-DDL) |

---

## 2. Feature-Complete Requirement Checklist

- [x] **Schema & constraints (`week13/schema.sql`):** All 6 InnoDB tables, PKs, `UNIQUE` (`uq_owner_phone`, `uq_owner_email`, `uq_vet_license`, `uq_vaccine_name`), FKs (`ON DELETE RESTRICT`), and `CHECK` constraints (`chk_pet_age`, `chk_vaccine_doses`, `chk_vaccine_fee`, `chk_appointment_fee`) verified live on MySQL 9.7.2 (`evidence/02_constraints_and_privileges.txt`).
- [x] **Persisted CRUD on two principal resources (`app/src/VetClinicApp.java`):** Owners (`/api/owners`) and Pets (`/api/pets`) Create, Read, Update, Delete, validation (`400`), duplicate unique (`409`), FK checks (`400`/`409`), and missing ID (`404`) all passed and independently verified in MySQL (`evidence/03_app_integration_matrix.txt`).
- [x] **Joined & aggregate view reports (`week13/views.sql`, `week16/verification.sql`):** Hand-verified 5 schedule rows in `v_appointment_schedule`, 4 vaccine rows in `v_vaccine_inventory_usage` (incl. 0-row `Bordetella Oral`), `COUNT(*)` vs `COUNT(vr.pet_id)`, `WHERE` vs `ON` outer-join preservation (3 vs 5 pets), and valid empty filter `status=CANCELLED -> []` (`evidence/01_verification_sql_run.txt`, `03_app_integration_matrix.txt`).
- [x] **Atomic multi-record transaction & rollback (`handleAdministerVaccination`):** Verified atomic commit (`Bordetella 8 -> 7` + record `4 -> 5`, `T9`), post-write failure rollback (`pet_id=999` and duplicate PK `(3,1,2026-10-20)` leaving `Anti-Rabies` at `25` and records at `5`, `T10`), and SQL `START TRANSACTION`/`ROLLBACK` (`14 -> 13 -> 14`).
- [x] **Least-privilege database access (`week15/access_control.sql`):** Full app suite ran under `vetclinic_app@127.0.0.1`; `CREATE TABLE` and `DELETE FROM vaccination_record` failed with `ERROR 1142` (`T11`); `vetclinic_report@127.0.0.1` read `v_appointment_schedule` while failing `INSERT INTO pet` and `SELECT FROM owner` (`T12`, `evidence/02_constraints_and_privileges.txt`).
- [x] **Cross-layer defects fixed & retested (`week16/defects.md`):** Fixed Defect 1 (malformed `vaccination_date` `500 -> 400` pre-transaction) and Defect 2 (non-numeric path IDs `405 -> 400` and malformed owner email `201 -> 400`) with before/after proof (`evidence/04_defects_before_after.txt`).
- [x] **Query plan (`EXPLAIN`):** Captured and analyzed real MySQL 9.7.2 nested-loop `EXPLAIN` output and `idx_appointment_status_date` write/storage tradeoff (`evidence/01_verification_sql_run.txt`, `week16/lecture.md`).

---

## 3. Reproduce Verification Safely

```powershell
# 1. Create and seed disposable test database vetclinic_f4_test (as local maintainer)
$env:MYSQL_PWD = '<ADMIN_PASSWORD>'
mysql -h 127.0.0.1 -P 3307 -u root -e "DROP DATABASE IF EXISTS vetclinic_f4_test; CREATE DATABASE vetclinic_f4_test CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;"
Get-Content -Raw week13/schema.sql | mysql -h 127.0.0.1 -P 3307 -u root -D vetclinic_f4_test
Get-Content -Raw week13/seed.sql   | mysql -h 127.0.0.1 -P 3307 -u root -D vetclinic_f4_test
Get-Content -Raw week13/views.sql  | mysql -h 127.0.0.1 -P 3307 -u root -D vetclinic_f4_test

# 2. Run SQL verification, outer-join checks, rollback proof, and EXPLAIN
Get-Content -Raw week16/verification.sql | mysql -h 127.0.0.1 -P 3307 -u root -t -D vetclinic_f4_test
Remove-Item Env:MYSQL_PWD

# 3. Compile and start the F4 hardened application against vetclinic_f4_test as vetclinic_app
javac -d app/build app/src/VetClinicApp.java
$env:DB_NAME = 'vetclinic_f4_test'; $env:APP_PORT = '8087'
java -cp "app/build;app/lib/mysql-connector-j-9.2.0.jar" VetClinicApp
```

---

## 4. Remaining Limitations and Change Log

- **Remaining limitations:**
  1. Multi-thread concurrent last-dose stress testing was not executed; locking relies on `SELECT ... FOR UPDATE` + conditional `UPDATE` verified sequentially.
  2. `EXPLAIN` was captured on the 5-row baseline; production index gains for `idx_appointment_status_date` apply only at larger row counts.
  3. End-to-end clean reconstruction, `mysqldump` backup/restore rehearsal, and release handoff documentation will be completed in **Week 17 (F5)**.
- **Change log (Week 15 → Week 16):**
  - Hardened `app/src/VetClinicApp.java` to fix Defect 1 (`LocalDate.parse` validation before transaction + `ERROR 1292 -> 400`) and Defect 2 (`hasInvalidPathId` returning `400` instead of `405`, `isValidEmail` validation on Owners `POST`/`PUT`, and `ERROR 1406 -> 400`).
  - Created `week16/verification.sql`, `week16/test_matrix.md` (14 cases `T1`–`T14`), `week16/defects.md`, `week16/lecture.md`, `week16/checkpoint.md`, and live redacted evidence in `week16/evidence/` (`01_`–`04_` + `README.md`).
