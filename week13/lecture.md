# INFOMAN1 Week 13 (F1) — Lecture Analysis: Connected Database Foundation and Views

**Student:** Red Cyrus Oloresisimo | **Student ID:** 2510818 | **Section:** BSIT-II  
**Track:** INFOMAN1-only (cumulative application in `app/`)  
**Project Domain:** Veterinary Clinic Management System (`vetclinic_final`, continuing Weeks 3–5 `infoman1_vetclinic`)

---

## 1. Requirements & Honest Baseline Analysis

### Checkable Project Requirements (F1–F5 Scope)
1. **R1 — Client & Pet Registry:** Clinic staff can register and retrieve owners (with unique phone numbers and email addresses) and their linked pets, rejecting duplicate owner contacts and invalid pet ages (`age > 40`).
2. **R2 — Veterinarian Directory:** Clinic staff can maintain veterinarian profiles with unique PRC license numbers (`license_no`) and specializations.
3. **R3 — Appointment Scheduling View:** Staff can read a joined appointment schedule showing date, status, pet, owner, veterinarian, reason, and consultation fee, and filter appointments by status (`SCHEDULED`, `COMPLETED`, `CANCELLED`).
4. **R4 — Vaccine Inventory Tracking:** Clinic staff can view each vaccine's unit fee, current available doses (`doses_available >= 0`), and total administered doses computed live from vaccination records.
5. **R5 — Atomic Vaccination & Stock Workflow (Planned for F2):** Recording a pet's vaccination in `vaccination_record` and decrementing `vaccine.doses_available` by 1 must execute inside a single atomic transaction with rollback if stock is exhausted.
6. **R6 — Controlled Runtime Access & Safe Configuration (F1 Foundation, Hardened in F3):** The application connects to MySQL using a dedicated non-root runtime account (`vetclinic_app`) configured outside Git (`app/.env`), using parameterized JDBC queries without exposing secrets in source code or UI errors.

### Baseline Audit of Prior Coursework (Weeks 3–5)

| Existing Artifact / Capability | Status | File Reference | Gaps & F1 Repair Plan |
|---|---|---|---|
| Conceptual/logical Veterinary Clinic ERD (`owner`, `pet`, `veterinarian`, `appointment`, `vaccination_record`) | **Incomplete** | `week3/answers.md`, `week3/erd_diagram.png` | Lacked `vaccine` inventory entity, `email`/`license_no` unique rules, `status`/`consultation_fee`, and `CHECK` guardrails. Updated in `week13/erd.png`. |
| Base DDL script for 5 tables | **Incomplete** | `week4/vetclinic.sql` | Included `CREATE DATABASE` inline and lacked `InnoDB` enforcement notes, `UNIQUE` keys, `DEFAULT` values, and `CHECK` constraints. Rebuilt cleanly in `week13/schema.sql` without unconditional `DROP DATABASE`. |
| Basic single-table `SELECT` queries | **Working** | `week5/queries.sql` | Validated early reads on `pet` and `appointment`, but had no reusable SQL views or deterministic standalone `seed.sql`. Added `week13/seed.sql` and `week13/views.sql`. |
| Reusable join-based reporting views (`v_appointment_schedule`, `v_vaccine_inventory_usage`) | **Missing** | — | Built and verified live in `week13/views.sql` with before/after base-table update proof. |
| Dedicated non-root runtime DB user & secret-free config | **Missing** | — | Created `vetclinic_app` scoped to `vetclinic_final.*`, added `.gitignore` + `app/.env.example`. |
| Running MySQL-backed application interface | **Missing** | — | Built cumulative Java 25 + JDBC application (`app/src/VetClinicApp.java` + `app/public/index.html`) supporting both CLI and local HTTP read modes. |

---

## 2. Relational Design Reasoning (ERD, Dependencies & Normalization)

![VetClinic Final Project Logical ERD](erd.png)

*(Editable diagram source: [erd.drawio](erd.drawio))*

### Entities, Cardinality & Nullability
- **`owner` (1) → `pet` (0..*):** One owner may register zero or more pets; every pet requires exactly one owner (`pet.owner_id NOT NULL`). Non-identifying relationship.
- **`pet` (1) → `appointment` (0..*) and `veterinarian` (1) → `appointment` (0..*):** Each appointment requires one pet (`pet_id NOT NULL`) and one attending veterinarian (`vet_id NOT NULL`). `consultation_fee` uses `DECIMAL(8,2) NOT NULL DEFAULT 500.00` for exact currency math and `status` uses `DEFAULT 'SCHEDULED'` with `CHECK (status IN ('SCHEDULED', 'COMPLETED', 'CANCELLED'))`.
- **`pet` (1) → `vaccination_record` (0..*) and `vaccine` (1) → `vaccination_record` (0..*):** Identifying relationships forming composite primary key `(pet_id, vaccine_id, vaccination_date)` so a pet can receive different vaccines on the same day or the same vaccine on different dates, without allowing duplicate entries for the same vaccine on the same date.
- **`veterinarian` (1) → `vaccination_record` (0..*):** Tracks which licensed vet administered the dose (`vet_id NOT NULL`). Only `vaccination_record.notes` is nullable (`NULL`) because routine boosters do not always require clinical notes.
- No artificial many-to-many tables were invented: `owner → pet` is strictly `1:N`, while `vaccination_record` is a genuine domain event naturally linking `pet`, `vaccine`, and `veterinarian`.

### Functional Dependencies & Prevented Anomalies
- `owner_id -> first_name, last_name, phone_number, email`
- `vet_id -> first_name, last_name, license_no, specialization`
- `pet_id -> owner_id, pet_name, species, age`
- `vaccine_id -> vaccine_name, unit_fee, doses_available`
- `appointment_id -> pet_id, vet_id, appointment_date, reason_for_visit, consultation_fee, status`
- `(pet_id, vaccine_id, vaccination_date) -> vet_id, notes`

Repeating `owner_id` across Maria Santos's two pets (`Bantay` and `Muning`) or `vaccine_id = 1` across multiple `vaccination_record` rows is expected foreign-key referencing, not a normalization violation. Because every non-key attribute depends directly and solely on its own table's primary key, the schema satisfies 3NF.

**Anomalies prevented:**
- **Update anomaly prevented:** Because `owner.phone_number` and `owner.email` live only in `owner` (not repeated in every `pet` or `appointment`), updating Maria Santos's phone number changes one single row with zero risk of conflicting phone numbers across appointments.
- **Insert & delete anomalies prevented:** Extracting `vaccine` out of `vaccination_record` allows the clinic to stock a new vaccine like `Bordetella Oral` (8 doses available, 0 administered) before any pet receives it, and deleting a vaccination record never erases `vaccine.unit_fee` or inventory stock.
- **Constraint scope note:** Foreign keys verify that referenced parent rows exist (verified by `ERROR 1452` when inserting `owner_id = 999`), but they do not enforce stock sufficiency or workflow atomicity—`CHECK (doses_available >= 0)` blocks negative stock at the row level (`ERROR 3819`), while F2 will pair that guardrail with an atomic transaction.

---

## 3. View Reasoning (Views vs. Base Tables)

A standard SQL view (`CREATE VIEW`) stores only a named `SELECT` query definition—it does not copy rows into a separate table or create a materialized snapshot. Every time a client queries the view, MySQL executes the underlying query against current base-table data.

### Our Two Views (`week13/views.sql`)
1. **`v_appointment_schedule`:** Joins `appointment`, `pet`, `owner`, and `veterinarian` using explicit column lists and clean aliases (`owner_name`, `owner_phone`, `vet_name`) so clinic receptionists and the Java app can read a complete schedule without duplicating join logic.
2. **`v_vaccine_inventory_usage`:** Uses `vaccine LEFT JOIN vaccination_record` with `GROUP BY vac.vaccine_id, vac.vaccine_name, vac.unit_fee, vac.doses_available` to compute `COUNT(vr.pet_id) AS doses_administered`. Using `LEFT JOIN` keeps unused stock (`Bordetella Oral`, `0` administered) visible. When querying this view with `WHERE doses_available > 0 HAVING doses_administered >= 1`, `WHERE` filters base/projected rows before post-grouping conditions, whereas `HAVING` filters grouped aggregate results (returning `Anti-Rabies 1-Year` [2], `5-in-1 DHPPiL` [1], and `4-in-1 FVRCP` [1] while excluding `Bordetella Oral` [0]).

### Live View Behavior Proof (`evidence/02_view_before_after.txt`)
In disposable test database `vetclinic_f1_test` (wrapped in `START TRANSACTION ... ROLLBACK` so the test is repeatable):
1. Querying `v_appointment_schedule` showed `appointment_id = 3` (`Rocky`, `Carlos Mendoza`, `Dr. Miguel Bautista`) with `status = 'SCHEDULED'`, and `v_vaccine_inventory_usage` showed `Anti-Rabies 1-Year` with `2` doses administered.
2. Executing `UPDATE appointment SET status = 'COMPLETED' WHERE appointment_id = 3;` and inserting a test `vaccination_record` for `Snowball` (`vaccine_id = 1`)—**without recreating either view**—immediately changed `v_appointment_schedule` to `COMPLETED` and incremented `Anti-Rabies 1-Year` `doses_administered` from `2` to `3` on the very next `SELECT`.

### Update Limitations (`evidence/04_view_update_limits.txt`) & Security Boundary Note
Multi-table join views (`v_appointment_schedule`) and aggregate `GROUP BY` views (`v_vaccine_inventory_usage`) cannot be treated as general-purpose writable tables. Testing direct view writes live on MySQL `9.7.2` confirmed:
- `UPDATE v_vaccine_inventory_usage SET doses_available = 20 WHERE vaccine_id = 1;` failed with **`ERROR 1288 (HY000): The target table v_vaccine_inventory_usage of the UPDATE is not updatable`** because `GROUP BY` views are non-updatable.
- `INSERT INTO v_appointment_schedule (...)` failed with **`ERROR 1348 (HY000): Column 'owner_name' is not updatable`** because computed `CONCAT` columns cannot be written back to base tables.
- Updating the base table (`UPDATE vaccine SET doses_available = 24 WHERE vaccine_id = 1;`) succeeded and immediately appeared as `24` in `v_vaccine_inventory_usage`. All CRUD operations therefore target the normalized base tables directly. In addition, a view is not automatically a security boundary on its own—its `SQL SECURITY DEFINER/INVOKER` attribute and caller privileges govern access, which will be formally hardened with `GRANT`/`REVOKE` in Week 15 (F3).

---

## 4. Application Integration, Driver Role & Secret Handling

### End-to-End Application Read Trace
Tracing a real filtered read (`GET /api/appointments?status=COMPLETED`, verified in `evidence/05_sql_side.txt` and `evidence/06_app_api_response.json`):
1. **Interface (`app/public/index.html`):** User selects `COMPLETED` in the status dropdown; browser JavaScript calls `fetch('/api/appointments?status=COMPLETED')`. The browser holds zero database credentials.
2. **Backend Handler (`app/src/VetClinicApp.java`):** Java's `HttpServer` receives the request, extracts `status = "COMPLETED"`, and calls `queryAppointments(cfg, "COMPLETED")`.
3. **JDBC Driver (`mysql-connector-j-9.2.0.jar`):** `DriverManager.getConnection(...)` opens a TCP connection to `127.0.0.1:3307/vetclinic_final` as `vetclinic_app` using values loaded from local gitignored `app/.env` (or OS environment variables). Unlike an ORM that hides SQL generation, JDBC directly prepares `SELECT ... FROM v_appointment_schedule WHERE status = ? ORDER BY appointment_id` and binds parameter `1` via `stmt.setString(1, "COMPLETED")`, preventing SQL injection.
4. **MySQL Server (`9.7.2`):** Evaluates the view against live `InnoDB` tables and returns the 2 matching rows (`appointment_id = 1` Bantay, `appointment_id = 2` Muning).
5. **Cleanup & Response:** `try-with-resources` closes `ResultSet`, `PreparedStatement`, and `Connection` automatically; Java serializes the rows to JSON and returns HTTP `200 OK` to the browser (or prints formatted columns in `--cli` mode), matching direct MySQL `SELECT` output row-for-row.

### Why Connection Secrets Belong Outside Git
Committing database passwords, `.env` files, or JDBC URLs containing credentials permanently exposes them in Git history to anyone with repository access. To prevent secret leaks, `.gitignore` explicitly excludes `app/.env`, `app/.env.example` contains only `DB_PASSWORD=CHANGE_ME` placeholders, the app connects using a dedicated scoped account (`vetclinic_app`) rather than `root`, and browser JavaScript never touches MySQL directly.

### Diagnosed Connection Issue (Guide 4 Diagnostic Order)
Following the diagnostic chain (`server running -> host/port reachable -> database exists -> credentials accepted -> tables exist -> query/mapping correct`), I tested a credential mismatch by running `VetClinicApp --cli` with an overridden invalid password (`DB_PASSWORD=WRONG_PASS_TEST`, recorded in `evidence/07_app_cli_and_error.txt`). Because steps 1–3 succeeded (MySQL `9.7.2` reachable on `127.0.0.1:3307`, `vetclinic_final` present), the failure isolated cleanly at step 4 (`credentials accepted`): MySQL returned `SQLState=28000, ErrorCode=1045`, and `VetClinicApp.safeDbError()` reported only the SQLState/ErrorCode and remediation hint without leaking the password or full JDBC connection string.
