# INFOMAN1 Week 13 (F1) - Checkpoint

**Student:** Red Cyrus Oloresisimo (2510818) — BSIT-II  
**Track:** INFOMAN1-only  
**Project:** Veterinary Clinic Management System (`vetclinic_final`), continuing my Weeks 3–5 Veterinary Clinic database for owners, pets, veterinarians, vaccines, appointments, and vaccination records.

**This folder:** https://github.com/redcyruspectre/infoman1/tree/main/week13  
**Cumulative application:** https://github.com/redcyruspectre/infoman1/tree/main/app  
- Location: `app/` at the repository root (`app/src/VetClinicApp.java`, `app/public/index.html`, `app/.env.example`, `app/README.md`).

Everything needed to reconstruct the database, inspect constraints and views, and verify the live JDBC application read is documented in this folder and `app/`.

## 1. MySQL version

I ran **MySQL Server 9.7.2** on `127.0.0.1:3307`, which is well above MySQL 8.0.16+ and enforces `CHECK` constraints natively. All six tables use `InnoDB`. The exact `SELECT VERSION()` output is recorded at the top of `evidence/01_schema_inspection.txt`. MySQL Server runs as the database engine, while the `mysql` CLI is used only as a client.

## 2. Files in this folder and execution order

| File | Purpose |
|---|---|
| `schema.sql` | Creates the 6 normalized tables (`owner`, `veterinarian`, `pet`, `vaccine`, `appointment`, `vaccination_record`) with PKs, FKs, `UNIQUE`, `DEFAULT`, and `CHECK` guardrails. Owns the schema. |
| `seed.sql` | Inserts deterministic fictional data: 4 owners, 3 veterinarians, 5 pets, 4 vaccines, 5 appointments, and 4 vaccination records. |
| `views.sql` | Creates 2 views: `v_appointment_schedule` (4-table join) and `v_vaccine_inventory_usage` (left-join aggregate). |
| `compare_queries.sql` | Read-only SQL queries run against `vetclinic_final` to compare directly with what the Java/JDBC app outputs. |
| `erd.png` / `erd.drawio` | Dark-theme Crow's Foot logical ERD showing all 6 entities, attributes, PKs, FKs, nullability, and cardinalities. |
| `lecture.md` | Written Week 13 lecture analysis (requirements, baseline audit, ERD/FD reasoning, views, JDBC trace, secret handling). |
| `evidence/` | Numbered SQL test scripts, live MySQL outputs, JSON API output, CLI output, and `evidence/README.md`. |

Run these commands from the repository root (`infoman1/`) in this order:

```powershell
mysql -h 127.0.0.1 -P 3307 -u root -p -e "CREATE DATABASE IF NOT EXISTS vetclinic_final CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;"
Get-Content -Raw week13/schema.sql | mysql -h 127.0.0.1 -P 3307 -u root -p -D vetclinic_final
Get-Content -Raw week13/seed.sql   | mysql -h 127.0.0.1 -P 3307 -u root -p -D vetclinic_final
Get-Content -Raw week13/views.sql  | mysql -h 127.0.0.1 -P 3307 -u root -p -D vetclinic_final
```

1. `schema.sql` runs first in parent-before-child order (`owner`, `veterinarian`, `pet`, `vaccine`, `appointment`, `vaccination_record`).
2. `seed.sql` runs second in that same parent-before-child order.
3. `views.sql` runs last using `CREATE OR REPLACE VIEW` so it can be re-executed safely.

None of the SQL files contain `DROP DATABASE` or a hardcoded database name. Disposable tests (`02`–`04`) were run against a separate temporary database (`vetclinic_f1_test`) built from the same three scripts.

**Who owns the schema:** `week13/schema.sql` and `week13/views.sql` own all DDL and views. No ORM auto-DDL runs at startup, so constraints and views are never silently overwritten.

## 3. How my application connects

My application in `app/` is a **Java 25.0.1 LTS + JDBC (`mysql-connector-j-9.2.0.jar`)** backend with a vanilla HTML/CSS/JavaScript read page (`app/public/index.html`) and a `--cli` verification mode. The browser only calls local HTTP endpoints (`/api/appointments`, `/api/vaccines`); only the Java backend connects to MySQL using `PreparedStatement` bound parameters and `try-with-resources`.

Configuration values live in a local gitignored `app/.env` file (template in `app/.env.example` with placeholders only). The variable names are:

`DB_HOST`, `DB_PORT`, `DB_NAME`, `DB_USER`, `DB_PASSWORD`, and `APP_PORT`.

The backend connects using a dedicated non-root runtime account (`vetclinic_app`) granted privileges only on `vetclinic_final.*`. Build and run commands (see `app/README.md`):

```powershell
Copy-Item app/.env.example app/.env
Invoke-WebRequest -Uri "https://repo1.maven.org/maven2/com/mysql/mysql-connector-j/9.2.0/mysql-connector-j-9.2.0.jar" -OutFile "app/lib/mysql-connector-j-9.2.0.jar"
New-Item -ItemType Directory -Path app/build -Force | Out-Null
javac -d app/build app/src/VetClinicApp.java
java -cp "app/build;app/lib/mysql-connector-j-9.2.0.jar" VetClinicApp --cli
java -cp "app/build;app/lib/mysql-connector-j-9.2.0.jar" VetClinicApp
```

## 4. Requirements, source files, and evidence

| # | Requirement | Where it lives (SQL / app file) | Test / Evidence file | Expected vs. actual result |
|---|---|---|---|---|
| R1 | Every pet has a valid owner; owner phone & email are unique | `schema.sql` (`fk_pet_owner`, `uq_owner_email`, `uq_owner_phone`, `chk_pet_age`) | `evidence/03_rejected_inputs.txt` (T1, T3, T4) | **Expected:** reject duplicate email (`1062`), missing owner `999` (`1452`), and deleting parent owner (`1451`). **Actual:** `ERROR 1062` (T1), `ERROR 1452` (T3), `ERROR 1451` (T4); 0 invalid rows added. |
| R2 | Veterinarian PRC license numbers are unique | `schema.sql` (`uq_vet_license`), `seed.sql` | `evidence/03_rejected_inputs.txt` (T2) | **Expected:** reject duplicate `'PRC-VET-2019-011'` (`1062`). **Actual:** `ERROR 1062`. |
| R3 | Joined appointment schedule view reflects live base data and filters by status | `views.sql` (`v_appointment_schedule`), `app/src/VetClinicApp.java` | `evidence/02_view_before_after.txt`, `05_sql_side.txt`, `06_app_api_response.json`, `07_app_cli_and_error.txt` | **Expected:** updating `appointment_id = 3` reflects immediately without recreating the view; app CLI & HTTP API match SQL (`5` total, `3` `SCHEDULED`, `2` `COMPLETED`). **Actual:** matched row-for-row, then reverted cleanly via `ROLLBACK`. |
| R4 | Vaccine inventory tracks non-negative stock and live administered counts | `schema.sql` (`chk_vaccine_doses`, `chk_vaccine_fee`), `views.sql` (`v_vaccine_inventory_usage`) | `evidence/03_rejected_inputs.txt` (T5, T6), `02_view_before_after.txt` | **Expected:** reject `doses_available = -5` and invalid status `'PENDING'` (`3819`); adding a vaccination record increments `doses_administered` live (`2 -> 3`). **Actual:** `ERROR 3819` twice; view updated `2 -> 3` immediately. |
| R4b | Views cannot be written through directly | `views.sql` (`GROUP BY` & multi-table `JOIN` views) | `evidence/04_view_update_limits.txt` (U1–U3) | **Expected:** `UPDATE` on aggregate view and `INSERT` on join view fail (`1288` / `1348`); base-table `UPDATE` reflects in view. **Actual:** `ERROR 1288` (U1), `ERROR 1348` (U2), and base-table stock `24` reflected in view (U3). |
| R5 | Atomic vaccination + stock decrement workflow | Schema ready (`vaccine`, `vaccination_record`) | Planned for **Week 14 (F2)** | **Planned:** `START TRANSACTION`, `SAVEPOINT`, and `ROLLBACK` evidence in `week14/`. |
| R6 | Secret-free config & redacted connection diagnostics | `.gitignore`, `app/.env.example`, `app/src/VetClinicApp.java` | `evidence/07_app_cli_and_error.txt` | **Expected:** wrong password fails cleanly without leaking credentials or JDBC URL. **Actual:** `ExitCode=1`, `SQLState=28000, ErrorCode=1045` with no password printed. |
| — | Schema and constraint inspection | `schema.sql`, `views.sql` | `evidence/01_schema_inspection.txt` | **Expected:** MySQL `9.7.2`, 6 InnoDB tables, 2 views, all PK/FK/UNIQUE/CHECK constraints. **Actual:** verified via `SHOW FULL TABLES`, `information_schema.TABLE_CONSTRAINTS`, `SHOW CREATE TABLE`, and `SHOW CREATE VIEW`. |

## 5. How I captured the evidence

Full details are in `evidence/README.md`. Summary of commands run from `week13/` (against `vetclinic_f1_test` for `02`–`04` and `vetclinic_final` for `01` & `05`–`07`):

```powershell
$env:MYSQL_PWD = "<LOCAL_PASSWORD>"
mysql -h 127.0.0.1 -P 3307 -u root -t --commands vetclinic_final < evidence/01_schema_inspection.sql > evidence/01_schema_inspection.txt
mysql -h 127.0.0.1 -P 3307 -u root -t -vvv vetclinic_f1_test < evidence/02_view_before_after.sql > evidence/02_view_before_after.txt
mysql -h 127.0.0.1 -P 3307 -u root -t -vvv --force vetclinic_f1_test < evidence/03_rejected_inputs.sql > evidence/03_rejected_inputs.txt
mysql -h 127.0.0.1 -P 3307 -u root -t -vvv --force vetclinic_f1_test < evidence/04_view_update_limits.sql > evidence/04_view_update_limits.txt
mysql -h 127.0.0.1 -P 3307 -u root -t -vvv vetclinic_final < compare_queries.sql > evidence/05_sql_side.txt
Remove-Item Env:MYSQL_PWD
```

`-vvv` logs every statement before its output, and `--force` lets the rejection and view-limit scripts continue through every expected error. `06_app_api_response.json` and `07_app_cli_and_error.txt` were captured live from `VetClinicApp` connected as `vetclinic_app`.

## 6. Known issues

- `app/public/index.html` and `VetClinicApp.java` implement read-only endpoints for F1; browser CRUD forms and the atomic vaccination + vaccine-stock transaction are scheduled for **Week 14 (F2)**.
- `CHECK (doses_available >= 0)` prevents negative inventory, but does not yet automatically decrement stock when a row is inserted into `vaccination_record`; Week 14 will wrap both statements in an atomic transaction.
- `pet.species` is currently free-text `VARCHAR(30)`, so `'Dog'` and `'dog'` are distinct values unless normalized or constrained in a later milestone.
- `vetclinic_app` currently has `SELECT, INSERT, UPDATE, DELETE` on `vetclinic_final.*`; formal least-privilege `GRANT`/`REVOKE` auditing and login/roles are scheduled for **Week 15 (F3)**.

## 7. Change log (Weeks 3–5 to Week 13)

- Extended my Weeks 3–5 Veterinary Clinic schema (`owner`, `veterinarian`, `pet`, `appointment`, `vaccination_record`) into `week13/schema.sql`, adding `vaccine` inventory, `UNIQUE` keys, `DEFAULT` values, and `CHECK` constraints without unconditional `DROP DATABASE`.
- Created deterministic `week13/seed.sql`, join/aggregate reporting views (`week13/views.sql`), `week13/compare_queries.sql`, and dark-theme Crow's Foot ERD (`week13/erd.png`, `week13/erd.drawio`).
- Built the cumulative Java 25 + JDBC application in `app/` (`VetClinicApp.java`, `public/index.html`, `.env.example`, `README.md`) with `.gitignore` excluding local secrets (`app/.env`).
- Captured numbered, reproducible SQL and live application verification evidence in `week13/evidence/` (`01_`–`07_` + `README.md`).
