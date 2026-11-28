# INFOMAN1 Week 17 (F5) — Checkpoint: Reproducible Database Release and Handoff

**Student:** Red Cyrus Oloresisimo (2510818) — BSIT-II  
**Track:** INFOMAN1-only  
**Date:** 28 November 2026  
**This folder:** https://github.com/redcyruspectre/infoman1/tree/main/week17  
**Cumulative application:** https://github.com/redcyruspectre/infoman1/tree/main/app (`app/src/VetClinicApp.java`, `app/public/index.html`, `app/.env.example`)  
**Prior milestones:** `week13/` (F1) | `week14/` (F2) | `week15/` (F3) | `week16/` (F4)

---

## 1. Release Mapping (Application and Database Must Agree)

| Layer | Repository Path | Status / Revision Notes |
|---|---|---|
| Application backend & UI | `app/src/VetClinicApp.java`, `app/public/index.html` | Frozen F4/F5 release (JDK 25.0.1 + MySQL Connector/J 9.2.0, zero auto-DDL) |
| Config template | `app/.env.example` | Variable names only; real `app/.env` gitignored |
| Schema DDL | `week17/release/schema.sql` | 6 InnoDB 3NF tables with PK, FK (`RESTRICT`), `UNIQUE`, `CHECK`; no destructive `DROP DATABASE` |
| Fictional seed data | `week17/release/seed.sql` | Deterministic fictional rows (4 owners, 3 vets, 5 pets, 4 vaccines, 5 appointments, 4 records) |
| Report views | `week17/release/views.sql` | `v_appointment_schedule` and `v_vaccine_inventory_usage` (`SQL SECURITY DEFINER`) |
| Access control template | `week17/release/access_control.sql` | Sanitized placeholders only; loopback `127.0.0.1` least-privilege grants + scoped backup/restore section |
| Portable sample dump | `week17/release/backup_sample.sql` | Sanitized logical backup of fictional seed (`0` `CREATE DATABASE`/`USE`, `DEFINER=` stripped) |
| Execution order | `week17/release/README.md` | Step 0 (`CREATE DATABASE`) → `schema.sql` → `seed.sql` → `views.sql` → local `access_control.sql` |

---

## 2. F5 Requirement Matrix

| Requirement | Status | Evidence / Artifact |
|---|---|---|
| Fresh schema + app setup works using only submitted material | **PASS** | `week17/release/`, `week17/setup.md`, `evidence/01_restore_verification.txt` |
| Backup restored into a different empty DB without overwriting source | **PASS** | `week17/restore_report.md` (`vetclinic_f5_source` → `vetclinic_f5_restore_check`; `vetclinic_final` untouched) |
| Restored rows, views, constraints, and app workflow verified | **PASS** | `evidence/01_restore_verification.txt` (all 6 table counts match; `1062`/`1452`/`1451`/`3819` fire), `evidence/02_uat_acceptance_run.txt` |
| Runtime remains least-privilege after restore; zero secrets committed | **PASS** | `SHOW GRANTS` + `ERROR 1142` (`CREATE`, `DELETE vaccination_record`) in `evidence/01_restore_verification.txt`; sanitized templates only |
| At least 5 UAT scenarios executed with outcomes, fixes, and limitations | **PASS** | `week17/uat.md` — 6 scenarios (`A1`–`A6`), all **PASS**, 28 Nov 2026 |
| Maintainer + user handoff docs and draft Week 18 outline | **PASS** | `week17/setup.md`, `week17/lecture.md`, §4 below |

---

## 3. Evidence Paths

- `week17/release/` — `schema.sql`, `seed.sql`, `views.sql`, `access_control.sql`, `backup_sample.sql`, `README.md`
- `week17/setup.md` — clean install, env-var configuration, run, smoke test, backup, safe restore, user workflows, and troubleshooting
- `week17/restore_report.md` — source/target IDs, tool versions (`9.7.2`), redacted commands, dump inspection, counts/views/constraints, and app-on-target isolation proof
- `week17/uat.md` — 6 acceptance scenarios (`A1`–`A6`), rehearsal findings/fixes, and honest known limitations
- `week17/lecture.md` — release architecture/data flow, backup consistency, portability/security, and UAT finding analysis
- `week17/evidence/01_restore_verification.txt`, `02_uat_acceptance_run.txt`, `README.md`

---

## 4. Draft Week 18 Final Walkthrough Outline

Record in Week 18 against the pinned final revision (`infoman1@main`, `app/` + `week17/release/`):

| Segment | Target Time | What to Show & Exact Test Data |
|---|---|---|
| 1. Problem & Scope | 0:00–1:30 | Veterinary Clinic domain (`vetclinic_final`), F1–F5 milestones, frozen scope, and INFOMAN1-only `app/` architecture |
| 2. ERD & 3NF Schema | 1:30–3:00 | `week13/erd.png` + `week17/release/schema.sql`: 6 tables (`owner`, `veterinarian`, `pet`, `vaccine`, `appointment`, `vaccination_record`), PK/FK `RESTRICT`, `UNIQUE`, `CHECK` |
| 3. Joined Views & `EXPLAIN` | 3:00–4:30 | `v_appointment_schedule` (5 rows) and `v_vaccine_inventory_usage` (4 rows incl. 0-row `Bordetella Oral`); highlight `COUNT(*)` vs `COUNT(vr.pet_id)` and Week 16 `EXPLAIN` plan |
| 4. Live CRUD & Delete Policy | 4:30–6:30 | Create `Nora Aquino` + `Biscuit` (`age=3`), update `age -> 4`, show `400` on `not-an-email` & `/api/owners/abc`, show `409` `ON DELETE RESTRICT` on `owner_id=1`, then cleanly delete temp pet & owner |
| 5. Atomic Transaction & Rollback | 6:30–8:30 | `POST /api/vaccinations/administer` (`pet=5, vaccine=4 Bordetella, vet=3`) commits `8 -> 7` + record `4 -> 5`; then invalid `pet_id=999` (`400`) & bad date `2026-13-45` (`400`) leave `Anti-Rabies=25` unchanged in MySQL |
| 6. Least-Privilege Security | 8:30–10:30 | Fresh `SHOW GRANTS` for `vetclinic_app@127.0.0.1` and `vetclinic_report@127.0.0.1`; live `ERROR 1142` on `CREATE TABLE`, `DELETE vaccination_record`, and report `INSERT INTO pet` |
| 7. Backup & Separate-Target Restore | 10:30–12:30 | Walk through `restore_report.md` & `01_restore_verification.txt`: `mysqldump --single-transaction`, `DEFINER` portability fix, identical 6-table counts, and source (`8`/`4`) vs restore target (`7`/`5`) isolation |
| 8. Known Limitations & Close | 12:30–14:00 | Manual logical backups (no PITR), no end-user login UI (INFOMAN1-only track), hard `RESTRICT` delete policy, local loopback rehearsal |

---

## 5. Change Log (Week 16 → Week 17)

- Froze feature scope on `app/src/VetClinicApp.java` and packaged the canonical reviewed SQL release bundle in `week17/release/` (`schema.sql`, `seed.sql`, `views.sql`, `access_control.sql`, `backup_sample.sql`, `README.md`).
- Executed a full clean-install, `mysqldump --single-transaction` backup, separate-target restore (`vetclinic_f5_source` → `vetclinic_f5_restore_check`), constraint/privilege verification, and 6-scenario UAT against `VetClinicApp` pointed at the restored target.
- Completed `setup.md`, `restore_report.md`, `uat.md`, `lecture.md`, `checkpoint.md`, and live redacted evidence in `week17/evidence/`.
