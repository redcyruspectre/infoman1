# Week 16 (F4) — Evidence Index

All outputs below were captured live against **MySQL Community Server 9.7.2** (`127.0.0.1:3307`) on a dedicated disposable test database (`vetclinic_f4_test`, initialized from `week13/schema.sql`, `seed.sql`, `views.sql` and cleaned up afterward) and the cumulative `VetClinicApp` (`app/src/VetClinicApp.java`), with all credentials redacted.

| File | Scope | What It Proves |
|---|---|---|
| `01_verification_sql_run.txt` | `week16/verification.sql` | Verified `v_appointment_schedule` (5 rows), `v_vaccine_inventory_usage` (4 rows incl. 0-row Bordetella), `COUNT(*)` vs `COUNT(vr.pet_id)`, `WHERE` vs `ON` outer-join preservation (3 vs 5 pets), InnoDB SQL rollback (`14 -> 13 -> 14`), and real MySQL 9.7.2 `EXPLAIN` plans. |
| `02_constraints_and_privileges.txt` | `vetclinic_app@127.0.0.1` & `vetclinic_report@127.0.0.1` | Real MySQL rejections for `UNIQUE` (`1062`), FK insert (`1452`), FK delete (`1451`), `CHECK` age & doses (`3819`), runtime DDL/unneeded-DML denial (`1142`), and report view read vs base write/read denial (`1142`). |
| `03_app_integration_matrix.txt` | `VetClinicApp` HTTP + independent MySQL checks | All 14 integration test cases (`T1`–`T14`) running under least-privilege `vetclinic_app@127.0.0.1`: CRUD, validation, duplicate unique, FK checks, views, atomic commit (`8 -> 7`), post-write failure rollback (`25` unchanged), `404`/`400` path IDs, and valid empty filter `[]`. |
| `04_defects_before_after.txt` | Defect 1 & Defect 2 | Side-by-side BEFORE-FIX failure captures (`HTTP 500` on `2026-13-45`, `HTTP 405` on `/api/owners/abc`, `HTTP 201` on `not-an-email`) and AFTER-FIX retest passes (`HTTP 400`, `0` bad rows persisted). |
