# INFOMAN1 Week 17 (F5) — User Acceptance Testing (UAT)

**Student / Tester:** Red Cyrus Oloresisimo (2510818) — BSIT-II  
**Date:** 28 November 2026  
**System Under Test:** `app/src/VetClinicApp.java` (F4/F5 frozen build) + `week17/release/` installed into `vetclinic_f5_source`, backed up via `mysqldump`, and restored into `vetclinic_f5_restore_check` (`DB_USER=vetclinic_restore_app`, port `8088`).  
**Evidence:** `evidence/02_uat_acceptance_run.txt` and `evidence/01_restore_verification.txt`

---

## 1. Acceptance Scenarios (6 Executed)

| ID | Scenario | Exact Input / Steps | Expected Outcome | Actual Outcome | Result |
|---|---|---|---|---|---|
| **A1** | Create & Read | `POST /api/owners` (`Nora Aquino`, `nora.aquino@example.com`), `POST /api/pets` (`Biscuit`, `Dog`, `age=3`), `GET /api/pets/6` | `201 Created` for both, followed by `200 OK` returning identical fields with joined `owner_name` | Owner `#6` (`201`) and Pet `#6` (`201`) created and read back field-for-field (`200`) | **PASS** |
| **A2** | Update | `PUT /api/pets/6` updating `age` from `3` to `4`, followed by independent MySQL `SELECT` | `200 OK` with `age: 4`; MySQL row confirms `age = 4` | Returned `HTTP 200` (`age: 4`); independent MySQL `SELECT` confirmed `pet_id=6, Biscuit, age=4` | **PASS** |
| **A3** | Deliberate Delete Policy | `DELETE /api/owners/1` (has pets), then clean `DELETE /api/pets/6` and `DELETE /api/owners/6` | Owner `#1` blocked (`409 Conflict`, preserved in MySQL); unreferenced Pet `#6` and Owner `#6` deleted (`200`, count `0`) | `DELETE /api/owners/1` returned `409` (`owner1_intact=1`); Pet `#6` & Owner `#6` returned `200` (`temp_owner_remaining=0`) | **PASS** |
| **A4** | Joined & Aggregate Reports | `GET /api/appointments?status=SCHEDULED` and `GET /api/vaccines` against restored target | 3 `SCHEDULED` appointments (`Rocky`, `Snowball`, `Luna`) and 4 vaccines (`Anti-Rabies=2`, `Bordetella=0`) | Both endpoints returned `HTTP 200` with exact expected rows and totals | **PASS** |
| **A5** | Atomic Workflow + Rollback + Isolation | `POST /api/vaccinations/administer` (`pet=5, vac=4, vet=3, 2026-11-28`), then invalid `pet_id=999` (`vac=1`) and bad date `2026-13-45` | Valid commits (`8 -> 7`, records `4 -> 5`); invalid FK (`400`) & bad date (`400`) leave `Anti-Rabies=25`; source DB stays `8`/`4` | Valid returned `201` (`7`, `5` records); invalid FK & bad date returned `400` (`Rabies=25`); source DB remained untouched (`8`, `4`) | **PASS** |
| **A6** | Restricted Runtime After Restore | `SHOW GRANTS`, `CREATE TABLE zz_restore_denied`, `DELETE FROM vaccination_record` as `vetclinic_restore_app@127.0.0.1` | Only 7 object-level grants on restore target; both unauthorized statements fail with `ERROR 1142` | `SHOW GRANTS` exact; both statements rejected with `ERROR 1142 (42000)` | **PASS** |

---

## 2. Findings and Fixes Applied During Rehearsal

1. **Portability finding — raw `mysqldump` view `DEFINER=` clause:** Inspecting `backup_f5.local.sql` before import revealed 2 `/*!50013 DEFINER='root'@'localhost' SQL SECURITY DEFINER */` clauses emitted by `mysqldump 9.7.2` for `v_appointment_schedule` and `v_vaccine_inventory_usage`. Importing the raw dump using a non-root scoped restore user (`vetclinic_restore@127.0.0.1`) would fail with `ERROR 1227` (`SUPER` or `SET_USER_ID` privilege required). **Fix applied:** Added the explicit pre-import inspection & `DEFINER=` stripping step plus maintainer re-application of `week17/release/views.sql` to `week17/setup.md` §4 and generated the portable `week17/release/backup_sample.sql`.
2. **Test-isolation note (auto-increment gap after constraint probe):** Running the `UNIQUE` violation probe (`ERROR 1062`) in `01_restore_verification.txt` before `A1` consumed `owner_id = 5` in InnoDB, so `A1` created `owner_id = 6`. Our UAT script parses the returned ID dynamically rather than assuming sequential IDs after constraint tests.

---

## 3. Known Limitations (Honest Scope Boundary)

- **Manual logical backups only:** Backup and restore are documented manual `mysqldump` procedures on one local host; scheduled backups, binary-log point-in-time recovery (PITR), and off-host replication are out of scope.
- **No end-user login/RBAC UI:** As an INFOMAN1-only project, security enforcement focuses on MySQL least-privilege account separation (`vetclinic_app`, `vetclinic_report`, scoped backup/restore accounts) rather than browser user login/sessions.
- **Hard `ON DELETE RESTRICT` policy:** Owners with pets and pets with appointments/vaccinations cannot be deleted until dependent history is explicitly handled; soft deletion is intentionally omitted to avoid orphaned clinical records.
- **Local rehearsal only:** No public internet hosting is required or configured; MySQL listens on loopback `127.0.0.1:3307`.
