# INFOMAN1 Week 14 (F2) — Lecture Analysis: CRUD and Reliable Transactions

**Student:** Red Cyrus Oloresisimo | **Student ID:** 2510818 | **Section:** BSIT-II  
**Track:** INFOMAN1-only (cumulative application in `app/`)  
**Project Domain:** Veterinary Clinic Management System (`vetclinic_final`)

---

## 1. Business Invariant & Transaction Boundary

### Business Workflow & Invariant
The core multi-record workflow in `VetClinicApp` is **Administering a Vaccine Dose** (`POST /api/vaccinations/administer` in `app/src/VetClinicApp.java`, mirrored in `week14/transactions.sql`).

**Business Invariant:**
> `vaccine.doses_available` must never become negative, and every single dose decrement in `vaccine` must have exactly one corresponding committed row in `vaccination_record` (and vice versa).

Under MySQL's default `autocommit = 1` mode, running two standalone statements (`UPDATE vaccine ...` followed by `INSERT INTO vaccination_record ...`) creates two separate transactions. If the first `UPDATE` succeeds and the second `INSERT` fails (for example, an invalid `pet_id` foreign key or a duplicate `(pet_id, vaccine_id, vaccination_date)` entry), the vaccine dose is permanently lost without any matching medical record—breaking inventory accuracy and clinical auditability.

### Exact Transaction Boundary (`VetClinicApp.handleAdministerVaccination`)
All statements execute on **one single JDBC `Connection`** after calling `conn.setAutoCommit(false)`:
1. **Start:** `conn.setAutoCommit(false)` begins the transaction (equivalent to `START TRANSACTION`).
2. **Row Lock & Availability Check:** `SELECT vaccine_name, doses_available FROM vaccine WHERE vaccine_id = ? FOR UPDATE` locks the target vaccine row until the transaction ends.
3. **Conditional First Mutation:** `UPDATE vaccine SET doses_available = doses_available - 1 WHERE vaccine_id = ? AND doses_available > 0`. The application checks `changed == 1`; if `0`, it immediately executes `conn.rollback()` and returns `409 Conflict`.
4. **Second Mutation:** `INSERT INTO vaccination_record (pet_id, vaccine_id, vet_id, vaccination_date, notes) VALUES (?, ?, ?, ?, ?)` executes on the **same `Connection`**.
5. **Commit Point:** Only after both writes succeed and return `1` affected row does `conn.commit()` run.
6. **Rollback Point:** Any `SQLException` (such as `ERROR 1452` invalid FK or `ERROR 1062` duplicate composite PK) enters the `catch` block, runs `conn.rollback()`, and returns a structured HTTP `400`/`409` error—leaving zero partial change. A `finally` block restores `conn.setAutoCommit(true)` and `try-with-resources` closes the connection cleanly.

---

## 2. ACID Properties in Our Implementation

- **Atomicity:** Wrapping both `UPDATE vaccine` and `INSERT INTO vaccination_record` inside one InnoDB transaction on one JDBC connection guarantees all-or-nothing execution. In `evidence/05_app_tx_rollback.txt`, when `pet_id = 999` failed with `ERROR 1452` after `UPDATE vaccine` had already decremented `vaccine_id = 3` from `10` to `9`, `conn.rollback()` undid the decrement so `doses_available` remained `10` with `5` total vaccination records.
- **Consistency:** Database constraints (`PRIMARY KEY`, `FOREIGN KEY`, `UNIQUE`, `CHECK (doses_available >= 0)`) combined with the transactional boundary ensure the database transitions only from one valid state to another. Transactions do not replace constraints—if `chk_vaccine_doses` or `fk_vacc_pet` were missing, a transaction alone could still commit bad data. Because DDL statements (`CREATE TABLE`, `ALTER TABLE`) cause an implicit commit in MySQL, all DDL stays strictly in `week13/schema.sql` and is never mixed into rollback flows.
- **Isolation:** InnoDB's default `REPEATABLE READ` isolation combined with `SELECT ... FOR UPDATE` prevents a second concurrent transaction from reading stale stock or double-spending the last dose while the first transaction is still uncommitted. Separate connections see either the complete before-state (`8` doses, `4` records) or the complete after-state (`7` doses, `5` records), never an uncommitted intermediate state (`evidence/04_app_tx_commit.txt`).
- **Durability:** Once `conn.commit()` succeeds on InnoDB tables, redo logs flush the committed changes to disk so both the decremented stock (`Bordetella Oral = 7`) and the new `vaccination_record` row `(5, 4, '2026-11-22')` survive normal server restarts and are immediately visible from separate connections (`evidence/04_app_tx_commit.txt`).

---

## 3. Commit, Full Rollback, and Savepoint Partial Rollback

Using `week14/transactions.sql` against disposable `vetclinic_f2_test` (`evidence/01_sql_transactions.txt`):

1. **Full Commit (Scenario 1):** `vaccine_id = 4` (`Bordetella Oral`) started at `8` doses and `vaccination_record` had `4` rows. After `UPDATE` (`ROW_COUNT() = 1`), `INSERT` for `(pet_id=4, vaccine_id=4, '2026-11-18')`, and `COMMIT`, a separate connection confirmed `doses_available = 7` and `5` vaccination records persisted permanently.
2. **Post-Write Failure & Full Rollback (Scenario 2):** `vaccine_id = 3` (`4-in-1 FVRCP`) started at `10` doses. Inside the transaction, `UPDATE` decremented it to `intermediate_doses = 9` (`ROW_COUNT() = 1`). Next, inserting `pet_id = 999` triggered `ERROR 1452` (`fk_vacc_pet`). Executing `ROLLBACK` undid the stock decrement completely, restoring `doses_after_rollback = 10` and keeping `vaccination_record` at `5` rows.
3. **Savepoint Partial Rollback vs. Full Rollback (Scenario 3):** `vaccine_id = 2` (`5-in-1 DHPPiL`) started at `14` doses (`5` vaccination records).
   - Mutation 1 decremented `vaccine_id = 2` from `14` to `13`, followed by `SAVEPOINT after_stock_decrement`.
   - Mutation 2 (after the savepoint) inserted a mistaken canine vaccine record on cat `pet_id = 5` (`records_before_sp_rollback = 6`).
   - Executing `ROLLBACK TO SAVEPOINT after_stock_decrement` undid **only Mutation 2**: `records_after_sp_rollback` dropped back to `5`, while `doses_after_sp_rollback` **stayed `13`** because rolling back to a savepoint neither commits prior work nor ends the transaction.
   - Executing the final `ROLLBACK` then undid Mutation 1 as well, restoring `doses_after_full_rollback = 14`.

---

## 4. Concurrency Control & Safe CRUD Decisions

### Concurrency Race Analysis & Control
**The Race:** Suppose `vaccine_id = 4` has `doses_available = 1` remaining. If two clinic terminals execute a plain `SELECT doses_available` outside a locking transaction, both read `1`, both pass an application-side `if (doses > 0)` check, and both run an unconditional `UPDATE vaccine SET doses_available = doses_available - 1`. Without locking or a conditional predicate, one request would violate `CHECK (doses_available >= 0)` or double-book the last dose.

**Chosen Control:** `VetClinicApp.handleAdministerVaccination()` uses **both** `SELECT ... FOR UPDATE` inside a short-lived single-connection transaction **and** a conditional `UPDATE vaccine SET doses_available = doses_available - 1 WHERE vaccine_id = ? AND doses_available > 0` with an affected-row check (`changed == 1`). The second concurrent request blocks briefly on the row lock until the first commits (setting stock to `0`) or rolls back; when unblocked, its conditional `UPDATE` affects `0` rows and cleanly rolls back with `409 Conflict`. Transactions never wait for user form input, keeping lock hold times to milliseconds.

### Safe CRUD, Delete Policy & Parameter Binding
- **Locate-before-modify & affected-row checks:** Every `PUT` and `DELETE` on `/api/owners/{id}` and `/api/pets/{id}` first locates the target by primary key (`getOwnerById` / `getPetById`), returns `404 Not Found` if absent, executes a primary-key-scoped `PreparedStatement`, and verifies `affected == 1` rather than claiming success when 0 rows changed (`evidence/02_app_crud_owners.txt`, `03_app_crud_pets.txt`).
- **Deliberate Delete Policy:** Foreign key checks are never disabled. Deleting a referenced `owner` (Owner #1, who owns Bantay and Muning) or a referenced `pet` (Pet #1, who has appointments and vaccination records) is blocked by MySQL `ERROR 1451` and mapped to a clear `409 Conflict` message explaining that dependent clinical history exists, while unreferenced records (Owner #5, Pet #6) delete cleanly with `200 OK`.
- **Parameter Binding:** Every single SQL query across `VetClinicApp.java` uses `PreparedStatement` `?` placeholders (`stmt.setInt`, `stmt.setString`), never concatenating request inputs into SQL strings.
