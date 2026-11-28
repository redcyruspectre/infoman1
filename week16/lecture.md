# INFOMAN1 Week 16 (F4) — Lecture Notes: Verified Database Integration

**Student:** Red Cyrus Oloresisimo (2510818) — BSIT-II  
**Project:** Veterinary Clinic Management System (`vetclinic_final`)  
**Track:** INFOMAN1-only (`app/src/VetClinicApp.java` — Java 25 + MySQL Connector/J 9.2.0)  
**Database Server:** MySQL Community Server **9.7.2** (`127.0.0.1:3307`, InnoDB)

---

## 1. Three Meaningful Test Choices and Coverage Reasoning

Instead of writing vague assertions such as "CRUD works," the 14-case suite in `week16/test_matrix.md` maps each core requirement to concrete positive, boundary, and failure-path checks verified independently against MySQL:

1. **Input validation + DB constraint boundary (`T5`, `T6`, `T7`):** Testing valid creates (`T1`) alone cannot prove data integrity. `T5` exercises both application validation (`blank first_name`, `not-an-email`, `age=99`, `2026-13-45` → `HTTP 400`) and direct MySQL `CHECK` enforcement (`chk_pet_age`, `chk_vaccine_doses` → `ERROR 3819`), while `T6` and `T7` prove `uq_owner_email` (`ERROR 1062` → `409`), `fk_pet_owner` (`ERROR 1452` → `400`), and `ON DELETE RESTRICT` (`ERROR 1451` → `409`) leave existing parent rows intact. This verifies defense-in-depth across both application and database layers.
2. **Atomic commit vs. post-write failure rollback (`T9`, `T10`):** A rollback executed before any mutation proves nothing. `T10` deliberately triggers failure *after* `VetClinicApp` executes `UPDATE vaccine SET doses_available = doses_available - 1` inside the transaction — first via an invalid foreign key (`pet_id=999` → `ERROR 1452` → `400`) and second via a duplicate composite primary key (`(3, 1, '2026-10-20')` → `ERROR 1062` → `409`) — and then verifies on a separate MySQL connection that `Anti-Rabies 1-Year` remains at `25` doses and `total_vacc_records` stays `5`. Paired with `T9` (`Bordetella Oral` committing `8 -> 7` with record `5`), this proves the core business invariant holds on both success and failure paths.
3. **Least-privilege enforcement under real restricted sessions (`T11`, `T12`):** Running integration tests as `root` hides missing grants and over-privilege. Executing the entire `VetClinicApp` matrix (`T1`–`T14`) under `vetclinic_app@127.0.0.1` while proving `CREATE TABLE` and `DELETE FROM vaccination_record` fail with `ERROR 1142` (`T11`), and verifying `vetclinic_report@127.0.0.1` can read `v_appointment_schedule` while failing `INSERT INTO pet` and `SELECT FROM owner` (`T12`), confirms security and functionality hold together.

---

## 2. Independent Report Verification, Join Cardinality, and Empty Results

Every report in `week13/views.sql` was verified by hand against the deterministic `week13/seed.sql` baseline (4 owners, 5 pets, 4 vaccines, 5 appointments, 4 vaccination records) and then compared row-for-row against MySQL 9.7.2 (`evidence/01_verification_sql_run.txt`) and `VetClinicApp` (`evidence/03_app_integration_matrix.txt`):

| `vaccine_id` | `vaccine_name` | Hand-Calculated Records | `doses_available` | `COUNT(*)` (Wrong) | `COUNT(vr.pet_id)` (View) | `COUNT(DISTINCT vr.pet_id)` |
|---|---|---|---|---|---|---|
| 1 | Anti-Rabies 1-Year | 2 records (`Bantay`, `Rocky`) | 25 | 2 | **2** | 2 |
| 2 | 5-in-1 DHPPiL (Dog) | 1 record (`Bantay`) | 14 | 1 | **1** | 1 |
| 3 | 4-in-1 FVRCP (Cat) | 1 record (`Muning`) | 10 | 1 | **1** | 1 |
| 4 | Bordetella Oral | **0 records** (zero-row fixture) | 8 | **1 (wrong!)** | **0** | 0 |

- **Why `COUNT(*)` vs. `COUNT(vr.pet_id)` vs. `COUNT(DISTINCT vr.pet_id)` matters:** Because `v_vaccine_inventory_usage` uses `vaccine LEFT JOIN vaccination_record`, `Bordetella Oral` appears once with `NULL` child columns. `COUNT(*)` counts the preserved parent row itself and falsely reports `1` dose administered, whereas `COUNT(vr.pet_id)` ignores `NULL`s and accurately reports `0`. If one pet later receives two doses of the same vaccine on different dates, `COUNT(vr.pet_id)` counts total doses administered while `COUNT(DISTINCT vr.pet_id)` counts unique pets immunized.
- **Outer-join filter pitfall (`WHERE` vs. `ON`) and valid empty results (`T14`):** In `verification.sql` §1D, filtering `pet LEFT JOIN vaccination_record` with `WHERE vr.vaccination_date >= '2026-06-01'` rejects the `NULL` rows produced for unvaccinated pets (`Snowball` and `Luna`), silently turning the `LEFT JOIN` into an `INNER JOIN` and returning only **3** rows (`Bantay`, `Muning`, `Rocky`). Moving `AND vr.vaccination_date >= '2026-06-01'` into the `ON` clause preserves all **5** pets with `0` for `Snowball` and `Luna` (`evidence/01_verification_sql_run.txt`). Likewise, in `T14`, `GET /api/appointments?status=CANCELLED` legitimately returns `HTTP 200` with `[]` because 0 seeded appointments are cancelled, while `status=SCHEDULED` returns 3 rows — proving the empty array is a valid empty filter rather than a broken join.

---

## 3. Cross-Layer Root-Cause Diagnosis

During F4 integration testing, two genuine defects were reproduced before fixing, traced across every layer, patched at the responsible layer, and regression-tested (`week16/defects.md`, `evidence/04_defects_before_after.txt`):

- **Trace of Defect 1 (`HTTP` → `VetClinicApp` → `JDBC` → `MySQL 9.7.2` → `HTTP 500`):**
  1. **Request:** `POST /api/vaccinations/administer` with `vaccination_date=2026-13-45`.
  2. **Handler (`handleAdministerVaccination`):** Passed `isBlank(dateStr)`, opened a JDBC connection (`setAutoCommit(false)`), acquired `SELECT ... FOR UPDATE` on `vaccine_id=4`, and decremented `doses_available`.
  3. **MySQL:** Rejected `INSERT INTO vaccination_record` with `ERROR 1292 (22007): Incorrect date value` because month `13` / day `45` violates the `DATE` column type.
  4. **Response bug:** `VetClinicApp` rolled back the decrement cleanly, but because `1292` fell into the default `else` branch, it returned `HTTP 500` instead of `400` and wasted a row lock on malformed client input.
  5. **Fix at the responsible layer:** Added `LocalDate.parse(dateStr.trim())` validation *before* opening the DB connection (returning `400`) plus explicit `ErrorCode == 1292 -> 400` mapping in the transaction `catch` block, without touching or weakening MySQL's `DATE` column type.
- **Trace of Defect 2 (`parsePathId` & `handleOwners`):** Non-numeric path IDs (`/api/owners/abc`, `/api/pets/abc`) returned `HTTP 405` because `parsePathId()` swallowed `NumberFormatException` into `null`, and `POST /api/owners` persisted `email=not-an-email` with `201`. Adding `hasInvalidPathId()` and `isValidEmail()` converted all three cases to `HTTP 400` with `0` invalid rows stored, and rerunning the entire `T1`–`T14` matrix confirmed zero regressions.

---

## 4. `EXPLAIN` Query Plan Interpretation, Index Tradeoff, and Schema Evolution

Running `EXPLAIN` in MySQL **9.7.2** (`evidence/01_verification_sql_run.txt`) on the four-table filtered schedule query backing `GET /api/appointments?status=SCHEDULED`:

```text
-> Nested loop inner join  (cost=1.8 rows=1)
    -> Nested loop inner join  (cost=1.45 rows=1)
        -> Nested loop inner join  (cost=1.1 rows=1)
            -> Filter: (a.`status` = 'SCHEDULED')  (cost=0.75 rows=1)
                -> Index scan on a using PRIMARY  (cost=0.75 rows=5)
            -> Single-row index lookup on v using PRIMARY (vet_id = a.vet_id)  (cost=0.35 rows=1)
        -> Single-row index lookup on p using PRIMARY (pet_id = a.pet_id)  (cost=0.35 rows=1)
    -> Single-row index lookup on o using PRIMARY (owner_id = p.owner_id)  (cost=0.35 rows=1)
```

- **Plan interpretation:** MySQL drives the nested-loop join from `appointment` (`a`), performs a clustered `PRIMARY` index scan over all 5 rows (`cost=0.75`), filters `a.status = 'SCHEDULED'`, and resolves each joined parent (`veterinarian`, `pet`, `owner`) via an $O(\log n)$ `Single-row index lookup` on its `PRIMARY` key (`cost=0.35` each). Because `a` is already scanned in `PRIMARY` (`appointment_id`) order, `ORDER BY a.appointment_id` completes without a temporary table or filesort. Similarly, the `pet INNER JOIN owner WHERE p.species = 'Dog'` plan (`cost=1.1`) scans `pet.PRIMARY` (5 rows) and resolves `owner` via `PRIMARY`.
- **Why scanning is reasonable now and what index candidate fits scale:** On a 5-row development table (one InnoDB page), scanning `PRIMARY` is optimal — adding secondary indexes right now would not produce measurable speedup. At clinic production scale (e.g., 50,000 historical `COMPLETED` appointments and 300 active `SCHEDULED` ones), a composite index `CREATE INDEX idx_appointment_status_date ON appointment (status, appointment_date)` is the strongest candidate because it lets MySQL jump directly to `SCHEDULED` rows in chronological order. The tradeoff is additional B-tree disk/buffer-pool space and extra index-page updates on every appointment `INSERT` and every `UPDATE appointment SET status = 'COMPLETED'`. We intentionally do not index low-selectivity columns blindly.
- **Schema evolution ownership:** No additive migration was needed in Week 16 because `week13/schema.sql` already enforces all required PK, FK (`ON DELETE RESTRICT`), `UNIQUE`, `NOT NULL`, and `CHECK` rules on InnoDB. Any future additive change (such as adding `idx_appointment_status_date`) remains maintainer-owned via versioned SQL scripts rather than runtime application auto-DDL.
