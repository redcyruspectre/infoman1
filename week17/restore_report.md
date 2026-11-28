# INFOMAN1 Week 17 (F5) — Backup and Restore Verification Report

**Student:** Red Cyrus Oloresisimo (2510818) — BSIT-II  
**Date:** 28 November 2026  
**Tools Verified:** `mysql.exe` Ver **9.7.2** and `mysqldump.exe` Ver **9.7.2** (Win64 x86_64, MySQL Community Server - GPL)  
**Full Transcript:** `evidence/01_restore_verification.txt` and `evidence/02_uat_acceptance_run.txt`  
**Sanitized Sample Dump:** `release/backup_sample.sql` (generated from the fictional seed; zero secrets, zero `mysql.*` tables)

---

## 1. Source and Target Identifiers (Strict Isolation)

| Role | Database | MySQL Account Used | Scope |
|---|---|---|---|
| Working project DB | `vetclinic_final` | *(untouched)* | Never overwritten or modified during rehearsal |
| Disposable backup source | `vetclinic_f5_source` | `vetclinic_backup@127.0.0.1` (`SELECT, SHOW VIEW, LOCK TABLES` on source only) | Installed cleanly from `week17/release/` bundle |
| Brand-new empty restore target | `vetclinic_f5_restore_check` | `vetclinic_restore@127.0.0.1` (DDL + DML on target only) | Import destination for restored backup |
| Post-restore app runtime | `vetclinic_f5_restore_check` | `vetclinic_restore_app@127.0.0.1` (exact 7 object-level grants, no DDL) | Proves `VetClinicApp` operates least-privilege on restored data |

---

## 2. Redacted Commands and Pre-Import Dump Inspection

```powershell
# 1. Logical snapshot export of project database only (passwords supplied via env/prompt, never CLI args)
mysqldump -h 127.0.0.1 -P 3307 -u vetclinic_backup -p `
  --single-transaction --no-tablespaces --set-gtid-purged=OFF --skip-add-locks `
  vetclinic_f5_source > backup_f5.local.sql

# 2. Pre-import inspection results (evidence/01_restore_verification.txt):
#    - Dump size: 12,950 bytes | Exit code: 0 | Stderr: empty
#    - CREATE DATABASE / USE statements: 0
#    - mysql.* system table references: 0
#    - View DEFINER= clauses found: 2 (v_appointment_schedule, v_vaccine_inventory_usage)

# 3. Portability handling: stripped source-specific /*!50013 DEFINER=... */ into backup_sample.sql
#    and imported cleanly into EMPTY vetclinic_f5_restore_check via vetclinic_restore@127.0.0.1 (0 errors).
Get-Content -Raw week17/release/backup_sample.sql | mysql -h 127.0.0.1 -P 3307 -u vetclinic_restore -p -D vetclinic_f5_restore_check

# 4. Re-applied week17/release/views.sql as target maintainer and provisioned vetclinic_restore_app grants.
```

---

## 3. Row Counts, Business Rows, Views, and Constraint Verification

### Table Row Counts (Pre-Restore Source vs. Post-Restore Target)
| Table | `vetclinic_f5_source` | `vetclinic_f5_restore_check` | Match? |
|---|---:|---:|---|
| `owner` | 4 | 4 | Exact |
| `veterinarian` | 3 | 3 | Exact |
| `pet` | 5 | 5 | Exact |
| `vaccine` | 4 | 4 | Exact |
| `appointment` | 5 | 5 | Exact |
| `vaccination_record` | 4 | 4 | Exact |

### Restored Views and Selected Business Rows (`vetclinic_restore_app@127.0.0.1`)
- **`v_appointment_schedule` (5 rows):** Confirmed `appointment_id` 1–5 (`Bantay` / `Maria Santos` / `Dr. Hannah Cruz` `500.00` `COMPLETED` through `Luna` / `Paolo Villanueva` / `Dr. Clara Navarro` `550.00` `SCHEDULED`).
- **`v_vaccine_inventory_usage` (4 rows):** Confirmed `Anti-Rabies 1-Year` (`25` avail / `2` admin), `5-in-1 DHPPiL` (`14` / `1`), `4-in-1 FVRCP` (`10` / `1`), and zero-row fixture `Bordetella Oral` (`8` / `0`).

### Restored Constraints and Post-Restore Privilege Checks (`vetclinic_restore_app@127.0.0.1`)
- `SHOW GRANTS` confirmed only `USAGE` + the 7 exact object-level grants on `vetclinic_f5_restore_check` (zero DDL, zero grants on `vetclinic_final` or `vetclinic_f5_source`).
- Duplicate `uq_owner_email` → **`ERROR 1062 (23000)`** rejected.
- Invalid parent `fk_pet_owner` (`owner_id=999`) → **`ERROR 1452 (23000)`** rejected.
- Delete referenced parent `owner_id=1` (`ON DELETE RESTRICT`) → **`ERROR 1451 (23000)`** rejected.
- Negative stock `chk_vaccine_doses` (`doses_available = -5`) → **`ERROR 3819 (HY000)`** rejected.
- Unauthorized DDL `CREATE TABLE zz_restore_denied` → **`ERROR 1142 (42000)`** rejected.
- Unauthorized `DELETE FROM vaccination_record` → **`ERROR 1142 (42000)`** rejected.

---

## 4. Application Connection to the Restore Target (Isolation Proof)

`VetClinicApp` was started on port `8088` with `DB_NAME=vetclinic_f5_restore_check` and `DB_USER=vetclinic_restore_app` (`evidence/02_uat_acceptance_run.txt`). All 6 acceptance workflows ran directly against the restored database, culminating in an atomic vaccination commit (`Bordetella Oral`, `pet_id=5`, `vet_id=3`) plus a failed rollback (`pet_id=999` → `400`). Comparing source vs. target immediately afterward proved total isolation:

| Database Role | `bordetella_doses` | `rabies_doses` | `vacc_records` |
|---|---:|---:|---:|
| `vetclinic_f5_source` (untouched source) | **8** | **25** | **4** |
| `vetclinic_f5_restore_check` (app restore target) | **7** | **25** | **5** |

All temporary rehearsal databases (`vetclinic_f5_source`, `vetclinic_f5_restore_check`), temporary accounts (`vetclinic_backup`, `vetclinic_restore`, `vetclinic_restore_app`), and local dump files were cleaned up afterward, leaving `vetclinic_final` spotless.
