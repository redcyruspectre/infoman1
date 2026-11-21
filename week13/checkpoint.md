# INFOMAN1 Week 13 (F1) — Checkpoint Verification Log

**Student:** Red Cyrus Oloresisimo | **Student ID:** 2510818 | **Section:** BSIT-II  
**Track:** INFOMAN1-only  
**Repository:** https://github.com/redcyruspectre/infoman1  
**Weekly Folder:** `week13/`  
**Cumulative Application Path:** `app/` (`app/src/VetClinicApp.java`, `app/public/index.html`, `app/.env.example`, `app/README.md`)

---

## 1. Environment & Schema Ownership

- **Database Server:** MySQL Community Server **`9.7.2`** (InnoDB default storage engine; enforces `CHECK` constraints natively).
- **Application Runtime:** Java **`25.0.1 LTS`** (`javac 25.0.1`) + MySQL Connector/J **`9.2.0`** (`app/lib/mysql-connector-j-9.2.0.jar`, excluded from Git via `.gitignore`).
- **Schema Ownership:** Plain version-controlled SQL scripts (`week13/schema.sql`, `week13/seed.sql`, `week13/views.sql`) own all DDL and views. No ORM auto-DDL (`hibernate.ddl-auto`) is used, so manually defined `CHECK`, `UNIQUE`, and `VIEW` objects cannot be overwritten silently.

---

## 2. Configuration Variables (Secrets Excluded from Git)

All runtime settings are loaded from environment variables or local gitignored `app/.env` (template in [app/.env.example](../app/.env.example)):

| Variable | Purpose | Placeholder Example |
|---|---|---|
| `DB_HOST` | MySQL server host | `127.0.0.1` |
| `DB_PORT` | MySQL TCP port | `3307` |
| `DB_NAME` | Dedicated project database | `vetclinic_final` |
| `DB_USER` | Dedicated non-root runtime account | `vetclinic_app` |
| `DB_PASSWORD` | Runtime account password (local only) | `CHANGE_ME` |
| `APP_PORT` | Local HTTP read interface port | `8085` |

---

## 3. Prerequisite Files & Exact Execution Order

Run these commands from the repository root (`infoman1/`) in order:

```powershell
# 1. Create dedicated database and scoped runtime account (no DROP DATABASE in schema.sql)
mysql -h 127.0.0.1 -P 3307 -u root -p -e "CREATE DATABASE IF NOT EXISTS vetclinic_final CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;"
mysql -h 127.0.0.1 -P 3307 -u root -p -e "CREATE USER IF NOT EXISTS 'vetclinic_app'@'127.0.0.1' IDENTIFIED BY '<LOCAL_PASSWORD>'; GRANT SELECT, INSERT, UPDATE, DELETE ON vetclinic_final.* TO 'vetclinic_app'@'127.0.0.1'; FLUSH PRIVILEGES;"

# 2. Build schema, deterministic seed data, and reporting views in parent-before-child order
Get-Content -Raw week13/schema.sql | mysql -h 127.0.0.1 -P 3307 -u root -p -D vetclinic_final
Get-Content -Raw week13/seed.sql   | mysql -h 127.0.0.1 -P 3307 -u root -p -D vetclinic_final
Get-Content -Raw week13/views.sql  | mysql -h 127.0.0.1 -P 3307 -u root -p -D vetclinic_final

# 3. Configure local app/.env (never committed), download JDBC driver, compile, and run
Copy-Item app/.env.example app/.env
Invoke-WebRequest -Uri "https://repo1.maven.org/maven2/com/mysql/mysql-connector-j/9.2.0/mysql-connector-j-9.2.0.jar" -OutFile "app/lib/mysql-connector-j-9.2.0.jar"
New-Item -ItemType Directory -Path app/build -Force | Out-Null
javac -d app/build app/src/VetClinicApp.java

# 4. Run CLI read verification or start the browser read interface at http://127.0.0.1:8085
java -cp "app/build;app/lib/mysql-connector-j-9.2.0.jar" VetClinicApp --cli
java -cp "app/build;app/lib/mysql-connector-j-9.2.0.jar" VetClinicApp
```

---

## 4. Requirement → Feature/File → Test/Evidence Table

| Req / Milestone Item | Feature & Source File(s) | Test & Evidence Artifact | Status |
|---|---|---|---|
| **R1** Client & pet registry (`UNIQUE` email/phone, `FK`, `CHECK age <= 40`) | `owner`, `pet` tables in [schema.sql](schema.sql), [seed.sql](seed.sql), [erd_diagram.png](evidence/erd_diagram.png) | `SHOW CREATE TABLE` in [schema_verification.txt](evidence/schema_verification.txt); duplicate email (`ERROR 1062`) & invalid FK `owner_id=999` (`ERROR 1452`) in [constraint_rejection_tests.txt](evidence/constraint_rejection_tests.txt) | **Pass** |
| **R2** Veterinarian directory (`UNIQUE license_no`) | `veterinarian` table in [schema.sql](schema.sql), [seed.sql](seed.sql) | Duplicate license (`ERROR 1062`) rejected in [constraint_rejection_tests.txt](evidence/constraint_rejection_tests.txt) | **Pass** |
| **R3** Joined appointment schedule view & status filter | `v_appointment_schedule` in [views.sql](views.sql); `VetClinicApp.queryAppointments()` in [VetClinicApp.java](../app/src/VetClinicApp.java) | Live before/after update (`appointment_id=3` `SCHEDULED -> COMPLETED`) in [view_before_after.txt](evidence/view_before_after.txt); CLI + HTTP `/api/appointments` match SQL in [app_read_verification.txt](evidence/app_read_verification.txt) | **Pass** |
| **R4** Vaccine inventory & live administered usage (`CHECK >= 0`) | `vaccine`, `vaccination_record` in [schema.sql](schema.sql); `v_vaccine_inventory_usage` in [views.sql](views.sql) | Negative stock `-5` rejected (`ERROR 3819`) in [constraint_rejection_tests.txt](evidence/constraint_rejection_tests.txt); `WHERE`/`HAVING` aggregate output in [view_before_after.txt](evidence/view_before_after.txt); `/api/vaccines` match in [app_read_verification.txt](evidence/app_read_verification.txt) | **Pass** |
| **R5** Atomic vaccination + stock decrement workflow | Schema foundation (`vaccine.doses_available CHECK >= 0` + `vaccination_record`) ready in [schema.sql](schema.sql) | Deferred to **Week 14 (F2)** per milestone roadmap (`START TRANSACTION`, `SAVEPOINT`, `ROLLBACK`) | **Planned (F2)** |
| **R6** Secret-free config & non-root JDBC connection | [.gitignore](../.gitignore), [app/.env.example](../app/.env.example), [VetClinicApp.java](../app/src/VetClinicApp.java), [index.html](../app/public/index.html) | Wrong-password test returns redacted `SQLState=28000, ErrorCode=1045` with no credential leak in [app_read_verification.txt](evidence/app_read_verification.txt) | **Pass** |

---

## 5. Actual vs. Expected Test Results

| Test Case | Expected Result | Actual Result | Evidence File |
|---|---|---|---|
| Clean rebuild (`schema.sql` → `seed.sql` → `views.sql`) | 6 `BASE TABLE`s + 2 `VIEW`s created; 4 owners, 3 vets, 5 pets, 4 vaccines, 5 appointments, 4 vaccination records loaded with 0 errors | All 6 tables and 2 views created on MySQL `9.7.2` with exact row counts and 0 errors | [schema_verification.txt](evidence/schema_verification.txt) |
| Duplicate `owner.email` insert (`maria.santos@example.com`) | Rejected by `uq_owner_email` | `ERROR 1062 (23000): Duplicate entry 'maria.santos@example.com' for key 'owner.uq_owner_email'` | [constraint_rejection_tests.txt](evidence/constraint_rejection_tests.txt) |
| Duplicate `veterinarian.license_no` insert (`PRC-VET-2019-011`) | Rejected by `uq_vet_license` | `ERROR 1062 (23000): Duplicate entry 'PRC-VET-2019-011' for key 'veterinarian.uq_vet_license'` | [constraint_rejection_tests.txt](evidence/constraint_rejection_tests.txt) |
| Invalid `pet.owner_id = 999` insert | Rejected by `fk_pet_owner` | `ERROR 1452 (23000): Cannot add or update a child row: a foreign key constraint fails` | [constraint_rejection_tests.txt](evidence/constraint_rejection_tests.txt) |
| Negative `vaccine.doses_available = -5` insert | Rejected by `chk_vaccine_doses` | `ERROR 3819 (HY000): Check constraint 'chk_vaccine_doses' is violated.` | [constraint_rejection_tests.txt](evidence/constraint_rejection_tests.txt) |
| Base-table `UPDATE appointment SET status='COMPLETED' WHERE appointment_id=3` | `v_appointment_schedule` reflects `COMPLETED` without recreating the view | `appointment_id=3` changed from `SCHEDULED` to `COMPLETED` immediately on next `SELECT` | [view_before_after.txt](evidence/view_before_after.txt) |
| Java/JDBC `--cli`, `--status=SCHEDULED`, and HTTP `/api/appointments?status=COMPLETED` + `/api/vaccines` | Live rows match direct MySQL `SELECT` row-for-row | 5 total appointments, 3 `SCHEDULED`, 2 `COMPLETED`, 4 vaccines returned matching SQL ground truth exactly | [app_read_verification.txt](evidence/app_read_verification.txt) |
| Wrong password (`DB_PASSWORD=WRONG_PASS_TEST`) | Connection fails cleanly without printing password or JDBC URL | `ExitCode=1`, stderr printed only `SQLState=28000, ErrorCode=1045` | [app_read_verification.txt](evidence/app_read_verification.txt) |

---

## 6. Known Defects & Next Milestone Plan

- **Read-only UI in F1:** `app/public/index.html` and `VetClinicApp.java` currently implement read-only endpoints (`/api/appointments`, `/api/vaccines`) per F1 scope. Full browser CRUD and the atomic vaccination + vaccine stock transaction (`SAVEPOINT` / `ROLLBACK`) will be added in **Week 14 (F2)**.
- **Privilege scoping preview:** `vetclinic_app` currently holds `SELECT, INSERT, UPDATE, DELETE` on `vetclinic_final.*`; Week 15 (F3) will formalize least-privilege `GRANT`/`REVOKE` testing and document privilege boundaries explicitly.

---

## 7. Change Log

- **2026-11-21 — Schema & Seed Foundation:** Extended Weeks 3–5 Veterinary Clinic schema into `vetclinic_final` (`week13/schema.sql`, `week13/seed.sql`) with `vaccine` inventory, `UNIQUE`, `DEFAULT`, and `CHECK` constraints; created dark-theme Crow's Foot ERD (`week13/evidence/erd_diagram.png`, `.drawio`).
- **2026-11-21 — Reporting Views & Rejection Proof:** Added `v_appointment_schedule` and `v_vaccine_inventory_usage` (`week13/views.sql`) and verified live view updates and `UNIQUE`/`FK`/`CHECK` rejection errors in disposable `vetclinic_f1_test`.
- **2026-11-21 — Connected Java/JDBC Application:** Built cumulative `app/` (`VetClinicApp.java`, `public/index.html`, `.env.example`, `README.md`, `.gitignore`) connecting via dedicated `vetclinic_app` user and verified CLI + HTTP reads against MySQL `9.7.2`.
