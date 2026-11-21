# INFOMAN1 Week 15 (F3) — Checkpoint

**Student:** Red Cyrus Oloresisimo (2510818) — BSIT-II  
**Track:** INFOMAN1-only  
**Project:** Veterinary Clinic Management System (`vetclinic_final`) — continuing F1 and F2 without replacing the domain.

**This folder:** https://github.com/redcyruspectre/infoman1/tree/main/week15  
**Prior SQL folders:** https://github.com/redcyruspectre/infoman1/tree/main/week13 | https://github.com/redcyruspectre/infoman1/tree/main/week14  
**Cumulative application:** https://github.com/redcyruspectre/infoman1/tree/main/app (`app/src/VetClinicApp.java`, `app/public/index.html`, `app/.env.example`)

---

## 1. Environment

| Item | Value |
|---|---|
| Database server | MySQL Community Server **9.7.2** (InnoDB) |
| Host / port | `127.0.0.1:3307` (loopback only; no wildcard `'%'` accounts) |
| Project database | `vetclinic_final` (disposable `vetclinic_f3_test` used for DDL denial & runtime CRUD tests, then dropped) |
| Application stack | Java **25.0.1 LTS** (`com.sun.net.httpserver.HttpServer`) + MySQL Connector/J **9.2.0** (JDBC `PreparedStatement`) |
| Accounts provisioned | `'vetclinic_app'@'127.0.0.1'` (runtime), `'vetclinic_report'@'127.0.0.1'` (read-only view report); `'root'@'localhost'` (local admin/maintainer only) |

---

## 2. Runtime Configuration (Variable Names Only)

`app/src/VetClinicApp.java` (`loadConfig()`, lines 25–53) reads local settings from gitignored `app/.env` (with environment-variable overrides) and never hardcodes credentials or exposes them to `app/public/index.html`. Template: `app/.env.example`.

| Variable Name | Purpose | Committed? |
|---|---|---|
| `DB_HOST` | MySQL host (`127.0.0.1`) | Template only (`app/.env.example`) |
| `DB_PORT` | MySQL port (`3307`) | Template only (`app/.env.example`) |
| `DB_NAME` | Target schema (`vetclinic_final`) | Template only (`app/.env.example`) |
| `DB_USER` | Least-privilege runtime account (`vetclinic_app`) | Template only (`app/.env.example`) |
| `DB_PASSWORD` | Runtime account password | **Never committed** (placeholder `CHANGE_ME` in template; real value only in gitignored `app/.env`) |
| `APP_PORT` | Local HTTP listener port (`8085`) | Template only (`app/.env.example`) |

`.gitignore` excludes `app/.env`, `.env`, and `*.local.sql` so neither runtime credentials nor substituted copies of `week15/access_control.sql` can enter Git.

---

## 3. Schema and Migration Ownership

- **Schema & view ownership:** All DDL (`week13/schema.sql`, `week13/views.sql`) and account provisioning (`week15/access_control.sql` via local copy) are executed exclusively by the local maintainer (`root@localhost`).
- **Runtime startup discipline:** `VetClinicApp.java` uses explicit JDBC `PreparedStatement` queries with zero ORM auto-DDL (`CREATE`/`ALTER`/`DROP`). It starts cleanly and completes all F1/F2 workflows using `'vetclinic_app'@'127.0.0.1'` with no DDL privileges.
- **View security:** Both views in `week13/views.sql` run with `DEFINER='root'@'localhost'` and `SQL SECURITY DEFINER` (`evidence/03_show_create_view.txt`), enabling `vetclinic_report` to read `v_appointment_schedule` while holding zero base-table grants.

---

## 4. Prior SQL Dependencies and Execution Order

Execute in order as the local maintainer (`root@localhost`):

1. `week13/schema.sql` — creates the 6 InnoDB 3NF tables (`owner`, `veterinarian`, `pet`, `vaccine`, `appointment`, `vaccination_record`) with all PK/FK/UNIQUE/CHECK constraints.
2. `week13/seed.sql` — loads deterministic fictional seed rows in parent-before-child order.
3. `week13/views.sql` — creates `v_appointment_schedule` and `v_vaccine_inventory_usage` (`SQL SECURITY DEFINER`).
4. Local substituted copy of `week15/access_control.sql` — creates `'vetclinic_app'@'127.0.0.1'` and `'vetclinic_report'@'127.0.0.1'` with `CREATE USER IF NOT EXISTS` and applies exact object-level grants.

---

## 5. Permission Matrix (Summary)

| Object | `vetclinic_app@127.0.0.1` | `vetclinic_report@127.0.0.1` | `root@localhost` |
|---|---|---|---|
| `owner`, `pet` | `SELECT, INSERT, UPDATE, DELETE` | None | Full admin |
| `vaccine` | `SELECT, UPDATE` | None | Full admin |
| `vaccination_record` | `SELECT, INSERT` | None | Full admin |
| `veterinarian` | `SELECT` | None | Full admin |
| `appointment` | None (read via view) | None (read via view) | Full admin |
| `v_appointment_schedule` | `SELECT` | `SELECT` | Full admin |
| `v_vaccine_inventory_usage` | `SELECT` | None | Full admin |
| DDL (`CREATE`, `ALTER`, `DROP`, `GRANT`) | Denied | Denied | Allowed |

---

## 6. Evidence Table (Allowed and Denied Operations)

| ID | Identity (`CURRENT_USER()`) | Input / Operation | Expected Result | Actual Result | Evidence File |
|---|---|---|---|---|---|
| E1 | `vetclinic_app@127.0.0.1` | Fresh session `VERSION()`, `USER()`, `CURRENT_USER()`, `DATABASE()`, `SHOW GRANTS` | Matches `vetclinic_app@127.0.0.1` with only 7 object-level grants (no DDL, no `db.*`) | Matched `9.7.2`, `vetclinic_app@127.0.0.1`, exact 7 table/view grants + `USAGE` | `evidence/01_show_grants_app.txt` |
| E2 | `vetclinic_report@127.0.0.1` | Fresh session `USER()`, `CURRENT_USER()`, `DATABASE()`, `SHOW GRANTS` | Matches `vetclinic_report@127.0.0.1` with `SELECT` only on `v_appointment_schedule` | Matched `vetclinic_report@127.0.0.1`, only `USAGE` + `SELECT` on `v_appointment_schedule` | `evidence/02_show_grants_report.txt` |
| E3 | `root@localhost` | `information_schema.VIEWS` + `SHOW CREATE VIEW` on both views | Confirms `DEFINER=root@localhost`, `SQL SECURITY DEFINER` | Confirmed `DEFINER=root@localhost` and `SQL SECURITY DEFINER` on both views | `evidence/03_show_create_view.txt` |
| E4 | `vetclinic_app@127.0.0.1` (via `VetClinicApp`) | `GET /api/appointments`, `GET /api/vaccines`, full CRUD on `/api/owners` & `/api/pets`, and atomic `POST /api/vaccinations/administer` on disposable `vetclinic_f3_test` | All endpoints succeed (`200`/`201`) and atomic transaction commits (`doses_available 8 -> 7` + new record) | All HTTP calls returned `200`/`201`; separate MySQL query confirmed `vaccine_id=4` at `7` doses and record `(5,4,3)` committed | `evidence/04_runtime_app_crud.txt` |
| E5 | `vetclinic_app@127.0.0.1` | Disposable DB `CREATE TABLE zz_denied_test`, `DELETE FROM vaccination_record`, `INSERT INTO veterinarian` | All three denied with `ERROR 1142`; `zz_denied_test` does not exist (`0`) | All three failed with `ERROR 1142 (42000)`; `zz_denied_test_exists = 0` | `evidence/05_runtime_ddl_denied.txt` |
| E6 | `vetclinic_report@127.0.0.1` | Fresh session `SELECT ... FROM v_appointment_schedule ORDER BY appointment_id` | Returns all 5 schedule rows without base-table grants | Returned all 5 schedule rows (`appointment_id` 1–5) | `evidence/06_report_select_ok.txt` |
| E7 | `vetclinic_report@127.0.0.1` | Fresh session `INSERT INTO pet (...)` and direct `SELECT ... FROM owner` | Both denied with `ERROR 1142 (42000)` | `INSERT` denied (`ERROR 1142`) and direct `SELECT` on `owner` denied (`ERROR 1142`) | `evidence/07_report_write_denied.txt` |
| E8 | Admin `REVOKE` → fresh `vetclinic_report@127.0.0.1` | Admin runs `REVOKE SELECT ON vetclinic_final.v_appointment_schedule`; fresh report session runs `SHOW GRANTS` and retries `SELECT` | `SHOW GRANTS` shows only `USAGE`; `SELECT` fails with `ERROR 1142` | Confirmed `GRANT USAGE ON *.*` only; `SELECT` failed with `ERROR 1142 (42000)` | `evidence/08_revoke_then_denied.txt` |
| E9 | Admin restore `GRANT` → fresh `vetclinic_report@127.0.0.1` | Admin restores `GRANT SELECT ON vetclinic_final.v_appointment_schedule`; fresh report session checks `SHOW GRANTS` and runs `SELECT` | Only approved view `SELECT` restored; 5 rows return again | Confirmed single view grant restored and all 5 schedule rows returned | `evidence/09_restore_then_ok.txt` |

---

## 7. Reproduce It

```powershell
# 1. Create a local gitignored copy of the sanitized template and substitute strong passwords
Copy-Item week15/access_control.sql week15/access_control.local.sql
# Edit week15/access_control.local.sql locally to replace <LOCAL_APP_PASSWORD> and <LOCAL_REPORT_PASSWORD>

# 2. Run provisioning as local maintainer (password supplied via env var, never in command history)
$env:MYSQL_PWD = '<ADMIN_PASSWORD>'
Get-Content -Raw week15/access_control.local.sql | mysql -h 127.0.0.1 -P 3307 -u root
Remove-Item Env:MYSQL_PWD
Remove-Item week15/access_control.local.sql

# 3. Verify fresh sessions for runtime and report identities
$env:MYSQL_PWD = '<LOCAL_APP_PASSWORD>'
mysql -h 127.0.0.1 -P 3307 -u vetclinic_app -t -D vetclinic_final -e "SELECT USER(), CURRENT_USER(), DATABASE(); SHOW GRANTS;"
Remove-Item Env:MYSQL_PWD

$env:MYSQL_PWD = '<LOCAL_REPORT_PASSWORD>'
mysql -h 127.0.0.1 -P 3307 -u vetclinic_report -t -D vetclinic_final -e "SELECT USER(), CURRENT_USER(), DATABASE(); SHOW GRANTS; SELECT appointment_id, pet_name, owner_name FROM v_appointment_schedule;"
Remove-Item Env:MYSQL_PWD

# 4. Run VetClinicApp using least-privilege credentials stored in gitignored app/.env
javac -d app/build app/src/VetClinicApp.java
java -cp "app/build;app/lib/mysql-connector-j-9.2.0.jar" VetClinicApp
```

---

## 8. Issue Found and Fixed

During initial `SHOW GRANTS` auditing, `'vetclinic_app'@'127.0.0.1'` still held stale broad grants (`SELECT, INSERT, UPDATE, DELETE ON vetclinic_final.*` and `ON vetclinic_f2_test.*`) from F1/F2 setup. Those broad grants allowed unneeded destructive operations (`DELETE FROM vaccination_record`, writes to `veterinarian`) and would mask narrow table-level revokes. Tightening required running `REVOKE ALL PRIVILEGES, GRANT OPTION` first and then explicitly granting `SELECT` on `v_appointment_schedule` and `v_vaccine_inventory_usage` alongside the 5 base tables so `/api/appointments` and `/api/vaccines` continued working without `ERROR 1142`.

---

## 9. Limits and Change Log

- **Known limits:** Application-level end-user login/logout and role authorization are outside the INFOMAN1-only F3 scope (MySQL enforces data-layer privilege separation here); full integration test matrices and backup/restore rehearsals follow in **Week 16 (F4)** and **Week 17 (F5)**.
- **Change log (Week 14 → Week 15):**
  - Added `*.local.sql` to `.gitignore` to protect local substituted provisioning scripts.
  - Created sanitized provisioning/verification template `week15/access_control.sql` with `<LOCAL_APP_PASSWORD>` and `<LOCAL_REPORT_PASSWORD>` placeholders.
  - Tightened `'vetclinic_app'@'127.0.0.1'` from broad `vetclinic_final.*` grants to 7 exact object-level grants and provisioned read-only `'vetclinic_report'@'127.0.0.1'` on `v_appointment_schedule` only.
  - Captured and indexed 9 live redacted verification files in `week15/evidence/` (`01_`–`09_` + `README.md`) and completed `week15/lecture.md` and `week15/checkpoint.md`.
