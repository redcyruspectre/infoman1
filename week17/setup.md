# INFOMAN1 Week 17 (F5) — Setup, Operations, and User Handoff Guide

**Student:** Red Cyrus Oloresisimo (2510818) — BSIT-II  
**Project:** Veterinary Clinic Management System (`vetclinic_final`)  
**Release Bundle:** `week17/release/` | **Application:** `app/` (`app/src/VetClinicApp.java`, `app/public/index.html`)

---

## 1. Prerequisites and Verified Versions

| Component | Required | Verified Version |
|---|---|---|
| MySQL Server (`InnoDB`, enforced `CHECK`) | 8.0.16+ | MySQL Community Server **9.7.2** (`127.0.0.1:3307`) |
| MySQL CLI & `mysqldump` | Matching server | `mysql` & `mysqldump` **Ver 9.7.2** |
| Java JDK (`javac` / `java`) | 17+ | JDK **25.0.1 LTS** |
| MySQL JDBC Driver | Connector/J 8.0+ | `app/lib/mysql-connector-j-9.2.0.jar` (place locally; gitignored) |

---

## 2. Clean Database Installation (Maintainer)

Run the `week17/release/` files in exact order against a **new empty database** using your local maintainer account (`root@localhost`). Never run destructive resets against an existing working database.

```powershell
# 1. Create a clean empty database (supply password interactively or via temporary $env:MYSQL_PWD)
$env:MYSQL_PWD = '<ADMIN_PASSWORD>'
mysql -h 127.0.0.1 -P 3307 -u root -e "CREATE DATABASE IF NOT EXISTS vetclinic_final CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;"

# 2. Install schema, fictional seed data, and views in parent-before-child order
Get-Content -Raw week17/release/schema.sql | mysql -h 127.0.0.1 -P 3307 -u root -D vetclinic_final
Get-Content -Raw week17/release/seed.sql   | mysql -h 127.0.0.1 -P 3307 -u root -D vetclinic_final
Get-Content -Raw week17/release/views.sql  | mysql -h 127.0.0.1 -P 3307 -u root -D vetclinic_final

# 3. Provision least-privilege runtime and report accounts from a local gitignored copy
Copy-Item week17/release/access_control.sql week17/release/access_control.local.sql
# Edit access_control.local.sql locally to replace <LOCAL_APP_PASSWORD> and <LOCAL_REPORT_PASSWORD>
Get-Content -Raw week17/release/access_control.local.sql | mysql -h 127.0.0.1 -P 3307 -u root
Remove-Item week17/release/access_control.local.sql
Remove-Item Env:MYSQL_PWD
```

---

## 3. Application Configuration, Build, and Smoke Test

### Configuration (Environment Variable Names Only — Never Commit Real Secrets)
Copy `app/.env.example` to gitignored `app/.env` and fill in your local values:

| Variable | Description | Example / Default |
|---|---|---|
| `DB_HOST` | MySQL server loopback host | `127.0.0.1` |
| `DB_PORT` | MySQL TCP port | `3307` |
| `DB_NAME` | Target project database | `vetclinic_final` |
| `DB_USER` | Least-privilege runtime account (never `root`) | `vetclinic_app` |
| `DB_PASSWORD` | Runtime account password | *(local secret only; never committed)* |
| `APP_PORT` | Local HTTP listener port | `8085` |

### Compile, Start, and Smoke-Test
```powershell
javac -d app/build app/src/VetClinicApp.java
java -cp "app/build;app/lib/mysql-connector-j-9.2.0.jar" VetClinicApp

# In a second terminal, verify core read endpoints (smoke test)
curl.exe -s http://127.0.0.1:8085/api/appointments
curl.exe -s http://127.0.0.1:8085/api/vaccines
curl.exe -s http://127.0.0.1:8085/api/owners
```
Open `http://127.0.0.1:8085` in a browser to use the interactive interface (`app/public/index.html`).

---

## 4. Backup and Safe New-Target Restore Procedure

Freeze schema changes during backup so `--single-transaction` produces a consistent InnoDB snapshot. Never grant backup/restore privileges to `vetclinic_app` and never import over the live source database.

```powershell
# 1. Export ONLY project tables/views using a scoped backup identity (SELECT, SHOW VIEW, LOCK TABLES)
mysqldump -h 127.0.0.1 -P 3307 -u vetclinic_backup -p `
  --single-transaction --no-tablespaces --set-gtid-purged=OFF --skip-add-locks `
  vetclinic_f5_source > backup_f5.local.sql

# 2. Inspect dump before importing: confirm 0 CREATE DATABASE/USE, 0 mysql.* tables, and check DEFINER= lines
Select-String -Path backup_f5.local.sql -Pattern 'CREATE DATABASE|^USE |DEFINER='

# 3. Strip source-specific view DEFINER for portable import by a non-root restore identity
(Get-Content -Raw backup_f5.local.sql) -replace '/\*!50013 DEFINER=[^*]+\*/', '/*!50013 SQL SECURITY DEFINER */' |
  Set-Content -Path backup_portable.local.sql -Encoding UTF8

# 4. Create a NEW EMPTY target database and import as scoped vetclinic_restore
mysql -h 127.0.0.1 -P 3307 -u root -p -e "CREATE DATABASE vetclinic_f5_restore_check CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;"
Get-Content -Raw backup_portable.local.sql | mysql -h 127.0.0.1 -P 3307 -u vetclinic_restore -p -D vetclinic_f5_restore_check

# 5. Re-apply release/views.sql as target maintainer and provision least-privilege grants from access_control.sql
Get-Content -Raw week17/release/views.sql | mysql -h 127.0.0.1 -P 3307 -u root -p -D vetclinic_f5_restore_check

# 6. Point a separate app instance at the restore target and verify before deleting local dump files
$env:DB_NAME = 'vetclinic_f5_restore_check'; $env:DB_USER = 'vetclinic_restore_app'; $env:APP_PORT = '8088'
java -cp "app/build;app/lib/mysql-connector-j-9.2.0.jar" VetClinicApp
```

---

## 5. User Workflows, Validation Behavior, and Troubleshooting

### Supported Workflows (`http://127.0.0.1:8085`)
- **Owners & Pets CRUD:** Create, view, update, and delete owners (`/api/owners`) and pets (`/api/pets`). Required fields, email syntax (`name@domain.tld`), positive numeric path IDs, and pet age range (`0–40`) return `400 Bad Request` on invalid input; duplicate phone/email returns `409 Conflict`.
- **Delete Policy (`ON DELETE RESTRICT`):** Deleting an owner who still has pets, or a pet with appointments/vaccination history, is intentionally blocked (`409 Conflict` / MySQL `ERROR 1451`) to preserve clinical history.
- **Appointment Schedule & Vaccine Usage Reports:** Read live join views (`v_appointment_schedule` with optional `?status=SCHEDULED|COMPLETED|CANCELLED` filter, and `v_vaccine_inventory_usage`).
- **Atomic Vaccination Administration (`POST /api/vaccinations/administer`):** Locks the vaccine row (`FOR UPDATE`), decrements `doses_available` conditionally (`> 0`), and inserts into `vaccination_record` in one transaction. Invalid dates fail fast (`400`); out-of-stock or duplicate PK (`409`) and invalid FK (`400`) roll back cleanly with zero partial change.

### Common Troubleshooting
- **Startup error `Database credentials are not configured`:** Ensure `app/.env` exists (copied from `app/.env.example`) or `DB_USER`/`DB_PASSWORD` are exported in the shell.
- **`ERROR 1142` (`SELECT command denied` on a view):** Confirm `access_control.local.sql` granted `SELECT` on both `v_appointment_schedule` and `v_vaccine_inventory_usage` in addition to the 5 base tables.
- **`ERROR 1227` during restore (`Access denied; SUPER or SET_USER_ID privilege`):** The raw dump still contains source `DEFINER=` clauses; run step 3 above to strip `DEFINER=` and re-apply `week17/release/views.sql` as target maintainer.
- **App connected to wrong database during testing:** Remember `System.getenv("DB_NAME")` overrides `app/.env`; check active `DB_NAME` and kill any stale `java VetClinicApp` process holding the port.
