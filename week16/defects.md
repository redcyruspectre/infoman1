# INFOMAN1 Week 16 (F4) — Defects Fixed and Tested Risks

**Student:** Red Cyrus Oloresisimo (2510818) — BSIT-II  
**Project:** Veterinary Clinic Management System (`vetclinic_final`)  
**Application Source:** `app/src/VetClinicApp.java`

---

## 1. Fixed Cross-Layer Defects

### Defect 1 — Malformed `vaccination_date` in `POST /api/vaccinations/administer` acquired row lock, mutated stock, and returned `HTTP 500` (`ERROR 1292`)
- **Symptom:** Submitting an invalid calendar date (`vaccination_date=2026-13-45`) returned `HTTP 500 Internal Server Error` (`SQLState=22001, ErrorCode=1292`) instead of a client validation error (`400`), after needlessly locking and decrementing the `vaccine` row before rolling back.
- **Reproduction:**
  ```powershell
  curl.exe -s -X POST -H "Content-Type: application/x-www-form-urlencoded" `
    --data "pet_id=5&vaccine_id=4&vet_id=3&vaccination_date=2026-13-45&notes=bad+date" `
    http://127.0.0.1:8087/api/vaccinations/administer
  ```
- **Expected vs. Actual (Before Fix):** Expected `HTTP 400 Bad Request` before opening a DB transaction. Actual output (`evidence/04_defects_before_after.txt`): `HTTP 500` with `Database operation failed (SQLState=22001, ErrorCode=1292)... Transaction rolled back.`
- **Root Cause:** `handleAdministerVaccination()` checked only `isBlank(dateStr)` and passed the unvalidated string directly into `insStmt.setString(4, dateStr.trim())` after running `SELECT ... FOR UPDATE` and `UPDATE vaccine SET doses_available = doses_available - 1`. In addition, the `SQLException` handler only mapped error codes `1062` and `1452`, letting `1292` fall through to `500`.
- **Fix (`app/src/VetClinicApp.java`):**
  1. Parsed `LocalDate.parse(dateStr.trim())` up front in `handleAdministerVaccination()`, returning `400 Bad Request` (`"Invalid vaccination_date: expected valid YYYY-MM-DD date."`) before opening any JDBC connection or lock.
  2. Added `ex.getErrorCode() == 1292` handling inside the transaction `catch (SQLException ex)` block as defense-in-depth, keeping all MySQL `DATE` type enforcement intact.
- **Retest & Regression:** Retesting `2026-13-45` returned `HTTP 400` (`evidence/04_defects_before_after.txt`), while valid atomic commit (`T9`, `2026-11-28`) and post-write failure rollbacks (`T10`, `pet_id=999` and duplicate PK) all passed (`evidence/03_app_integration_matrix.txt`).

---

### Defect 2 — Non-numeric path IDs returned `HTTP 405` instead of `400`, and malformed owner emails bypassed validation
- **Symptom:**
  1. Requesting `GET /api/owners/abc` or `GET /api/pets/abc` returned `HTTP 405 Method or path not supported.` instead of `HTTP 400 Bad Request`.
  2. Sending `POST /api/owners` with `email=not-an-email` persisted `"not-an-email"` directly into `owner` and returned `HTTP 201 Created`.
- **Reproduction:**
  ```powershell
  curl.exe -s http://127.0.0.1:8087/api/owners/abc
  curl.exe -s -X POST -H "Content-Type: application/x-www-form-urlencoded" `
    --data "first_name=Bad&last_name=Email&phone_number=0917-555-8888&email=not-an-email" `
    http://127.0.0.1:8087/api/owners
  ```
- **Expected vs. Actual (Before Fix):** Expected `HTTP 400 Bad Request` for both invalid path IDs and malformed emails, with `0` invalid rows stored. Actual output (`evidence/04_defects_before_after.txt`): `HTTP 405` on `/api/owners/abc` and `HTTP 201` inserting `owner_id=5` with `"not-an-email"`.
- **Root Cause:** `parsePathId()` caught `NumberFormatException` and returned `null`, causing `handleOwners()` and `handlePets()` to treat invalid IDs identically to unsupported routes (`405`). Meanwhile, `handleOwners()` checked only `isBlank(email)` without checking email syntax or mapping MySQL `ERROR 1406` (data too long) to `400`.
- **Fix (`app/src/VetClinicApp.java`):**
  1. Added `hasInvalidPathId()` and enforced positive integer IDs in `parsePathId()`, returning `400 Bad Request` (`"Invalid owner/pet ID: must be a positive integer."`) at the top of `handleOwners()` and `handlePets()`.
  2. Added `isValidEmail()` validation in `handleOwners()` (`POST` and `PUT`), returning `400 Bad Request` (`"Invalid email format: expected name@domain.tld."`), plus mapped MySQL `ErrorCode == 1406` to `400` in both handlers.
- **Retest & Regression:** Retesting `/api/owners/abc`, `/api/pets/abc`, and `email=not-an-email` all returned `HTTP 400` with `bad_email_rows = 0` in MySQL (`evidence/04_defects_before_after.txt`), while valid Owners/Pets CRUD (`T1`–`T4`), duplicate unique email (`T6`), and missing ID `9999` (`T13` → `404`) all passed (`evidence/03_app_integration_matrix.txt`).

---

## 2. Additional Tested Risks and Honest Limitations

1. **Multi-session concurrency under load:** `handleAdministerVaccination()` uses `SELECT ... FOR UPDATE` plus a conditional `UPDATE vaccine SET doses_available = doses_available - 1 WHERE vaccine_id = ? AND doses_available > 0` inside a single non-autocommit JDBC connection, structurally preventing the last-dose race condition. However, testing in F4 was executed sequentially rather than under a multi-threaded load harness.
2. **Test-sequence auto-increment coupling (observed during test harness run):** Running a failed `UNIQUE` `INSERT` before `T1` on the same disposable database consumed `AUTO_INCREMENT = 5` in InnoDB, shifting the next valid owner ID to `6`. Isolating the app matrix (`03_app_integration_matrix.txt`) onto a fresh re-seeded `vetclinic_f4_test` eliminated order-dependent ID drift.
3. **Small-dataset query plan scope:** `EXPLAIN` was captured on the 5-row seed dataset; secondary index benefits (such as `idx_appointment_status_date`) are analyzed analytically in `lecture.md` rather than benchmarked on tens of thousands of synthetic rows.
