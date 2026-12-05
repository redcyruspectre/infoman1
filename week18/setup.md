# INFOMAN1 Week 18 — Final Setup, Run, Smoke-Test, and Recovery Guide

**Student:** Red Cyrus Oloresisimo (2510818) — BSIT-II  
**Final Release Bundle:** `week18/release/` | **Frozen Application:** `app/`  
**Verified Versions:** MySQL Community Server **9.7.2** (`InnoDB`, `127.0.0.1:3307`), `mysql` & `mysqldump` **Ver 9.7.2**, JDK **25.0.1 LTS**, MySQL Connector/J **9.2.0**

---

## 1. Clean Installation From Submitted Files Only

Run all scripts in exact order as your local MySQL maintainer (`root@localhost`) against a **new empty database**. Never run destructive resets against an existing working database.

```powershell
# 1. Create a fresh empty database (supply admin password via temporary env var or interactive -p)
$env:MYSQL_PWD = '<ADMIN_PASSWORD>'
mysql -h 127.0.0.1 -P 3307 -u root -e "CREATE DATABASE IF NOT EXISTS vetclinic_final CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;"

# 2. Install schema, deterministic fictional seed, and SQL views in order
Get-Content -Raw week18/release/schema.sql | mysql -h 127.0.0.1 -P 3307 -u root -D vetclinic_final
Get-Content -Raw week18/release/seed.sql   | mysql -h 127.0.0.1 -P 3307 -u root -D vetclinic_final
Get-Content -Raw week18/release/views.sql  | mysql -h 127.0.0.1 -P 3307 -u root -D vetclinic_final

# 3. Provision least-privilege accounts from a local gitignored copy (never commit real passwords)
Copy-Item week18/release/access_control.sql week18/release/access_control.local.sql
# Replace <LOCAL_APP_PASSWORD> and <LOCAL_REPORT_PASSWORD> locally, then execute:
Get-Content -Raw week18/release/access_control.local.sql | mysql -h 127.0.0.1 -P 3307 -u root
Remove-Item week18/release/access_control.local.sql
Remove-Item Env:MYSQL_PWD
```

---

## 2. Configure, Build, Start, and Smoke-Test `VetClinicApp`

1. Place `mysql-connector-j-9.2.0.jar` in `app/lib/` (gitignored).
2. Copy `week18/release/.env.example` (or `app/.env.example`) to gitignored `app/.env` and set your local `DB_PASSWORD` for `vetclinic_app`:
   - Required variable names: `DB_HOST`, `DB_PORT`, `DB_NAME`, `DB_USER`, `DB_PASSWORD`, `APP_PORT`.
3. Compile and start the application (uses only `vetclinic_app`, never `root`):

```powershell
javac -d app/build app/src/VetClinicApp.java
java -cp "app/build;app/lib/mysql-connector-j-9.2.0.jar" VetClinicApp
```

4. Smoke-test from a second terminal (or open `http://127.0.0.1:8085` in a browser):

```powershell
curl.exe -s http://127.0.0.1:8085/api/appointments
curl.exe -s http://127.0.0.1:8085/api/vaccines
curl.exe -s http://127.0.0.1:8085/api/owners
curl.exe -s http://127.0.0.1:8085/api/pets
```

---

## 3. Safe Backup and Separate-Target Restore (Incorporating Week 17 `DEFINER` Fix)

Freeze schema changes during backup. Never grant backup/restore rights to `vetclinic_app` and never restore over the live source database.

```powershell
# 1. Export ONLY project objects/data using a scoped backup account (SELECT, SHOW VIEW, LOCK TABLES)
mysqldump -h 127.0.0.1 -P 3307 -u vetclinic_backup -p `
  --single-transaction --no-tablespaces --set-gtid-purged=OFF --skip-add-locks `
  vetclinic_final > backup.local.sql

# 2. Inspect before import: confirm 0 CREATE DATABASE/USE and strip source-specific view DEFINER= clauses
Select-String -Path backup.local.sql -Pattern 'CREATE DATABASE|^USE |DEFINER='
(Get-Content -Raw backup.local.sql) -replace '/\*!50013 DEFINER=[^*]+\*/', '/*!50013 SQL SECURITY DEFINER */' |
  Set-Content -Path backup_portable.local.sql -Encoding UTF8

# 3. Create a NEW EMPTY restore target and import via scoped restore account (or test with release/backup_sample.sql)
mysql -h 127.0.0.1 -P 3307 -u root -p -e "CREATE DATABASE vetclinic_final_restore CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;"
Get-Content -Raw backup_portable.local.sql | mysql -h 127.0.0.1 -P 3307 -u vetclinic_restore -p -D vetclinic_final_restore

# 4. Re-apply views as target maintainer (portable DEFINER) and provision least-privilege runtime grants from access_control.sql
Get-Content -Raw week18/release/views.sql | mysql -h 127.0.0.1 -P 3307 -u root -p -D vetclinic_final_restore

# 5. Start a separate app instance targeting the restored DB and verify counts/views/workflows
$env:DB_NAME = 'vetclinic_final_restore'; $env:DB_USER = 'vetclinic_restore_app'; $env:APP_PORT = '8088'
java -cp "app/build;app/lib/mysql-connector-j-9.2.0.jar" VetClinicApp
```

Delete temporary `*.local.sql` dump files after verification.
