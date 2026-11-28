# INFOMAN1 Week 17 (F5) — Lecture Notes: Reproducible Database Release and Handoff

**Student:** Red Cyrus Oloresisimo (2510818) — BSIT-II  
**Project:** Veterinary Clinic Management System (`vetclinic_final`)  
**Track:** INFOMAN1-only (`app/` — Java 25 HTTP server + MySQL Connector/J 9.2.0)  
**Database Server:** MySQL Community Server **9.7.2** (`127.0.0.1:3307`, InnoDB)

---

## 1. Release Architecture, Data Flow, and Schema Ownership

A reproducible release pairs one frozen application revision (`app/src/VetClinicApp.java` + `app/public/index.html`) with one reviewed, execution-ordered database bundle (`week17/release/`) so another person can rebuild the entire system on a fresh machine without hidden local state.

```text
Browser UI (app/public/index.html)
   │  HTTP JSON / form requests (zero DB credentials in frontend)
   ▼
Java 25 Backend (app/src/VetClinicApp.java, port 8085)
   │  Reads DB_* vars from gitignored app/.env or shell environment
   │  Parameterized JDBC PreparedStatement + explicit transaction boundaries
   │  Connects ONLY as least-privilege 'vetclinic_app'@'127.0.0.1'
   ▼
MySQL Community Server 9.7.2 (127.0.0.1:3307, InnoDB, vetclinic_final)
   ├── 6 3NF base tables: owner, veterinarian, pet, vaccine, appointment, vaccination_record
   └── 2 SQL SECURITY DEFINER views: v_appointment_schedule, v_vaccine_inventory_usage
```

- **Strict schema/application agreement:** `VetClinicApp.java` never runs auto-DDL (`CREATE`/`ALTER`/`DROP`). All schema definitions (`schema.sql`), deterministic fictional seed rows (`seed.sql`), views (`views.sql`), and sanitized grants (`access_control.sql`) live exclusively in `week17/release/` and are installed in parent-before-child order by the maintainer (`root@localhost`). Because schema ownership is separated from runtime execution, the running app and submitted SQL cannot silently diverge.

---

## 2. Backup Consistency, Source/Target Safety, and Verification Limits

An untested backup is only an assumption. Our F5 rehearsal (`week17/restore_report.md`, `evidence/01_restore_verification.txt`) proved restore viability without ever risking `vetclinic_final`:

1. **Snapshot consistency with `--single-transaction`:** Because all 6 tables use **InnoDB**, running `mysqldump --single-transaction --no-tablespaces --set-gtid-purged=OFF --skip-add-locks` opens a single `REPEATABLE READ` snapshot so cross-table parent/child rows (`owner`, `pet`, `vaccine`, `vaccination_record`) remain consistent with each other without blocking concurrent reads/writes. However, `--single-transaction` does **not** protect against concurrent DDL (`ALTER TABLE`, `DROP TABLE`, `RENAME TABLE`), which can invalidate the snapshot; therefore, schema changes must be frozen during backup execution.
2. **Source vs. brand-new empty target safety:** Exporting from disposable `vetclinic_f5_source` without `--databases` produces `0` `CREATE DATABASE` and `0` `USE` statements (verified before import: `12,950` bytes, `0` `mysql.*` references). Importing into a brand-new empty `vetclinic_f5_restore_check` ensures the original database is never overwritten. Running live `VetClinicApp` writes on the restore target afterward confirmed `vetclinic_f5_restore_check` moved to `bordetella_doses = 7` / `vacc_records = 5` while `vetclinic_f5_source` stayed at `8` / `4` (`evidence/02_uat_acceptance_run.txt`).
3. **Why ordinary dumps do not verify everything (verification limits):**
   - A logical schema dump excludes MySQL user accounts and grants stored in the `mysql` system schema; least-privilege identities must always be re-provisioned from `release/access_control.sql` and verified via `SHOW GRANTS` and denial tests.
   - Logical `mysqldump` provides a point-in-time snapshot only (no continuous binary-log PITR or off-host redundancy). Restoring successfully still requires verifying row counts, view queries, constraint enforcement (`1062`/`1452`/`1451`/`3819`), and a live application transaction on the restore target.

---

## 3. Portability and Security Decisions

- **Handling view `DEFINER` portability cleanly:** Raw `mysqldump 9.7.2` output embedded 2 `/*!50013 DEFINER='root'@'localhost' SQL SECURITY DEFINER */` clauses. If imported directly by a non-root scoped restore user (`vetclinic_restore@127.0.0.1`), MySQL rejects `DEFINER` clauses with `ERROR 1227`. Instead of granting `SUPER` or embedding admin passwords in scripts, we strip the source-specific `DEFINER=` clause during pre-import inspection (shown in `release/backup_sample.sql`) and re-apply `release/views.sql` as the target maintainer so view security context remains clean and portable.
- **Scoped accounts without root runtime access:** Four distinct database identities separate duties cleanly:
  1. `vetclinic_app@127.0.0.1` — exact 7 object-level runtime grants (no DDL, no backup/restore privileges).
  2. `vetclinic_report@127.0.0.1` — `SELECT` on `v_appointment_schedule` only (zero base-table access).
  3. `vetclinic_backup@127.0.0.1` — `SELECT, SHOW VIEW, LOCK TABLES` on the backup source only.
  4. `vetclinic_restore@127.0.0.1` — DDL/DML on the empty restore target only (never on the source or `vetclinic_final`).
- **Zero-secret repository hygiene:** Every SQL template uses `<LOCAL_*_PASSWORD>` placeholders; `.gitignore` blocks `app/.env`, `.env`, and `*.local.sql`; passwords are supplied interactively or via short-lived shell env vars (`$env:MYSQL_PWD`) and removed immediately after execution.

---

## 4. UAT Finding Analysis and Final Defense Preparation

- **Real finding caught during clean-install/restore UAT:** During our restore rehearsal, pre-import dump inspection caught the 2 `DEFINER='root'@'localhost'` view clauses that would block a non-root `vetclinic_restore` import with `ERROR 1227`. Documenting the exact PowerShell inspection + `DEFINER` strip + `release/views.sql` re-application in `week17/setup.md` §4 and verifying the import with `0` errors turned a real handoff pitfall into a repeatable runbook step. A second operational finding was that running the `UNIQUE` (`1062`) probe before `A1` advanced InnoDB's `AUTO_INCREMENT` to `6`, reinforcing why UAT assertions should reference returned primary keys dynamically rather than hardcoding IDs.
- **Week 18 final walkthrough readiness:** Scope is now frozen. The draft recording sequence in `week17/checkpoint.md` §4 covers all required defense segments (requirements → ERD/3NF → views/`EXPLAIN` → CRUD & delete policy → atomic transaction commit & rollback → least-privilege `SHOW GRANTS`/denials → backup/restore isolation → honest limitations) with exact fictional test fixtures prepared for each segment before recording in Week 18.
