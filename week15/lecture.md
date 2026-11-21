# INFOMAN1 Week 15 (F3) — Lecture Notes: Database Accounts and Least Privilege

**Student:** Red Cyrus Oloresisimo (2510818) — BSIT-II  
**Project:** Veterinary Clinic Management System (`vetclinic_final`)  
**Track:** INFOMAN1-only (`app/` — Java 25 HTTP server + MySQL Connector/J 9.2.0)  
**Database Server:** MySQL Community Server 9.7.2 (`127.0.0.1:3307`, InnoDB)

---

## 1. Separating End Users, Application Runtime, Reporting, and Administration

A relational database enforces **data-layer access control**, while the application enforces **business-level user authorization**. Confusing the two creates major security gaps:

| Layer / Identity | Who or What It Represents | Responsibility | What It Must Never Do |
|---|---|---|---|
| **Application end user** (e.g., clinic receptionist or veterinarian) | A human using the web UI (`app/public/index.html`) | Authenticated and authorized by backend application logic to perform permitted clinic workflows | Never holds a personal MySQL login; never receives MySQL credentials in browser JavaScript |
| **Runtime DB identity** (`'vetclinic_app'@'127.0.0.1'`) | The backend JDBC connection used by `VetClinicApp.java` | Executes only the exact table DML and view `SELECT` queries required by the live application | Never runs as `root`; holds no DDL (`CREATE`, `ALTER`, `DROP`), no `GRANT OPTION`, and no unnecessary `DELETE` on clinical history |
| **Reporting DB identity** (`'vetclinic_report'@'127.0.0.1'`) | A read-only reporting or audit connection | Queries only the approved reporting view (`v_appointment_schedule`) | Never writes to any table; never reads unapproved base tables directly |
| **Schema maintainer / admin** (`'root'@'localhost'`) | Local database administrator running controlled setup scripts | Runs `week13/schema.sql`, `week13/seed.sql`, `week13/views.sql`, and local `week15/access_control.local.sql` | Never configured in `app/.env` or exposed to normal HTTP request paths |

Hiding or disabling a Delete button in the browser is **neither backend authorization nor database access control**: any client can still send `DELETE /api/owners/1` with `curl`, and any compromised backend running as `root` could drop tables or alter schemas. Enforcing least privilege in MySQL ensures that even if an application bug or unauthorized query path is triggered, the database engine itself rejects disallowed statements (such as `CREATE TABLE`, `DROP`, or `DELETE FROM vaccination_record`).

---

## 2. Permission Matrix (`vetclinic_final`)

Every account is scoped explicitly by **object** and **operation** before issuing grants:

| Database Object | Type | `root@localhost` (Maintainer) | `vetclinic_app@127.0.0.1` (Runtime) | `vetclinic_report@127.0.0.1` (Report) | Rationale |
|---|---|---|---|---|---|
| `owner` | Table | Full admin / DDL + DML | `SELECT, INSERT, UPDATE, DELETE` | None | Principal CRUD resource #1 (`/api/owners`) |
| `pet` | Table | Full admin / DDL + DML | `SELECT, INSERT, UPDATE, DELETE` | None | Principal CRUD resource #2 (`/api/pets`) |
| `vaccine` | Table | Full admin / DDL + DML | `SELECT, UPDATE` | None | Locked with `FOR UPDATE` and decremented in atomic vaccination workflow; runtime never creates/deletes catalog items |
| `vaccination_record` | Table | Full admin / DDL + DML | `SELECT, INSERT` | None | Append-only clinical immunization history; runtime cannot alter or erase past records |
| `veterinarian` | Table | Full admin / DDL + DML | `SELECT` | None | Read-only dropdown lookup (`/api/vets`) |
| `appointment` | Table | Full admin / DDL + DML | None (read via view) | None (read via view) | Schedule data is read through `v_appointment_schedule` |
| `v_appointment_schedule` | View (`DEFINER`) | Full admin | `SELECT` | `SELECT` | Approved clinic schedule report exposing curated columns without raw base-table access |
| `v_vaccine_inventory_usage` | View (`DEFINER`) | Full admin | `SELECT` | None | Inventory usage summary read by `/api/vaccines` |
| Schema DDL (`CREATE`, `ALTER`, `DROP`, `GRANT`) | Administrative | Allowed | Denied (`ERROR 1142`) | Denied (`ERROR 1142`) | Prevents runtime or reporting sessions from mutating schema structure or escalating privileges |

---

## 3. Rationale for Least Privilege, Host Restriction, and Migration Separation

1. **Object-level least privilege over `db.*`:** Granting `SELECT, INSERT, UPDATE, DELETE ON vetclinic_final.*` is convenient during early prototyping (F1/F2) but unnecessarily allows the runtime connection to delete `vaccination_record` rows or overwrite `veterinarian` licenses. Narrowing grants to exact tables and views limits blast radius without breaking any valid application workflow (verified in `evidence/04_runtime_app_crud.txt` and `evidence/05_runtime_ddl_denied.txt`).
2. **Host-restricted identities (`'127.0.0.1'` vs. `'%'`):** In MySQL, `'vetclinic_app'@'127.0.0.1'` and `'vetclinic_app'@'%'` are completely separate account entries. Binding both restricted accounts strictly to loopback `'127.0.0.1'` prevents remote hosts on the network from authenticating with those credentials. In `evidence/01_show_grants_app.txt` and `02_show_grants_report.txt`, `SELECT USER(), CURRENT_USER()` returns `vetclinic_app@localhost` for the connecting client and `vetclinic_app@127.0.0.1` for the matched privilege account, proving that testing was executed under the restricted identity rather than `root`.
3. **Separating schema migrations from runtime startup:** `VetClinicApp.java` executes only parameterized JDBC `PreparedStatement` queries and never runs auto-DDL at startup (the equivalent of setting `spring.jpa.hibernate.ddl-auto=validate` instead of `update` in Spring Boot). All `CREATE TABLE`, `ALTER TABLE`, and `CREATE VIEW` statements remain strictly in maintainer-owned scripts (`week13/schema.sql`, `week13/views.sql`). If a framework ever failed at startup because it demanded `ALTER` privileges, the correct fix is to disable runtime auto-DDL—never to grant `ALL PRIVILEGES` to the application user.
4. **No direct system-table edits or `FLUSH PRIVILEGES`:** In MySQL 8.0+ / 9.7.2, `CREATE USER IF NOT EXISTS`, `GRANT`, and `REVOKE` update in-memory privilege caches atomically. `week15/access_control.sql` uses `CREATE USER IF NOT EXISTS` so existing accounts are never silently dropped or overwritten, and avoids unnecessary `FLUSH PRIVILEGES`.

---

## 4. `GRANT`/`REVOKE` Semantics and View Security Context

Inspecting `evidence/03_show_create_view.txt` (`SHOW CREATE VIEW vetclinic_final.v_appointment_schedule`) shows:

```sql
CREATE ALGORITHM=UNDEFINED DEFINER=`root`@`localhost` SQL SECURITY DEFINER VIEW `v_appointment_schedule` AS ...
```

- **`SQL SECURITY DEFINER` (chosen for `v_appointment_schedule`):** When `vetclinic_report@127.0.0.1` runs `SELECT ... FROM v_appointment_schedule`, MySQL verifies two things: (1) the caller (`vetclinic_report`) has `SELECT` on the view itself, and (2) the view's `DEFINER` (`root@localhost`) has `SELECT` on the underlying tables (`appointment`, `pet`, `owner`, `veterinarian`). Because `vetclinic_report` holds **zero** base-table privileges (`evidence/02_show_grants_report.txt`), it can still read all 5 curated schedule rows (`evidence/06_report_select_ok.txt`), while MySQL denies both `INSERT INTO pet` and direct `SELECT ... FROM owner` with `ERROR 1142` (`evidence/07_report_write_denied.txt`). Sensitive or out-of-scope columns such as `owner.email` and `veterinarian.license_no` remain inaccessible to the report user.
- **Why `SQL SECURITY INVOKER` was not chosen here:** Under `INVOKER` security, MySQL checks underlying base-table privileges against the *caller*. To let `vetclinic_report` query `v_appointment_schedule` under `INVOKER`, we would have to grant base-table `SELECT` on `appointment`, `pet`, `owner`, and `veterinarian`—which would immediately allow direct `SELECT * FROM owner` and defeat the view's column-scoping boundary.
- **How `REVOKE` behaves and why `SHOW GRANTS` matters:** In `evidence/08_revoke_then_denied.txt`, revoking `SELECT ON vetclinic_final.v_appointment_schedule` leaves only `GRANT USAGE ON *.*` for `vetclinic_report@127.0.0.1`, so a fresh session immediately receives `ERROR 1142` on the same `SELECT`. Crucially, `REVOKE` removes only the specific grant named; if a broader grant (such as `GRANT SELECT ON vetclinic_final.*`) or a role still existed, the user would still be able to read the view. Checking `SHOW GRANTS` after every change confirms no hidden broader grant remains. Restoring only the view grant (`evidence/09_restore_then_ok.txt`) returns report access without exposing any base table.

---

## 5. Diagnosis of a Real Privilege and Configuration Issue

**Observed issue during F3 hardening:** When inspecting `SHOW GRANTS FOR 'vetclinic_app'@'127.0.0.1'` at the start of Week 15, the runtime account still carried two broad database-level grants left over from F1 and F2 testing:

```sql
GRANT SELECT, INSERT, UPDATE, DELETE ON `vetclinic_final`.* TO `vetclinic_app`@`127.0.0.1`
GRANT SELECT, INSERT, UPDATE, DELETE ON `vetclinic_f2_test`.* TO `vetclinic_app`@`127.0.0.1`
```

**Why this mattered (two-sided risk):**
1. **Over-privilege & masked revokes:** Because `vetclinic_final.*` covered every table in the schema, `vetclinic_app` could execute `DELETE FROM vaccination_record` or `UPDATE veterinarian` even though `VetClinicApp.java` never needs those operations. Attempting a narrow table-level `REVOKE` without first removing the `vetclinic_final.*` grant would also have failed silently or left access intact.
2. **View-grant trap after tightening:** Once `vetclinic_final.*` is revoked in favor of explicit base-table grants, `VetClinicApp.java` queries `v_appointment_schedule` (`/api/appointments`, line 219) and `v_vaccine_inventory_usage` (`/api/vaccines`, line 252). Omitting explicit `GRANT SELECT` on those two views causes both endpoints to fail immediately with `ERROR 1142 (42000): SELECT command denied to user 'vetclinic_app'@'127.0.0.1' for table 'v_appointment_schedule'`.

**Fix and verification:**
1. Executed `REVOKE ALL PRIVILEGES, GRANT OPTION FROM 'vetclinic_app'@'127.0.0.1'` as maintainer to clear both stale `.*` grants.
2. Applied only the 7 exact object-level grants (5 base tables + 2 views) documented in `week15/access_control.sql`.
3. Verified `SHOW GRANTS` in a fresh `vetclinic_app` session (`evidence/01_show_grants_app.txt`), re-ran all CRUD and atomic vaccination endpoints through `VetClinicApp` (`evidence/04_runtime_app_crud.txt`), and confirmed that `CREATE TABLE`, `DELETE FROM vaccination_record`, and `INSERT INTO veterinarian` all fail with `ERROR 1142` (`evidence/05_runtime_ddl_denied.txt`).
4. Protected credentials by keeping real passwords exclusively in gitignored `app/.env` and temporary `*.local.sql` files (added to `.gitignore`), while committing only `<LOCAL_APP_PASSWORD>` and `<LOCAL_REPORT_PASSWORD>` placeholders in `week15/access_control.sql`.
