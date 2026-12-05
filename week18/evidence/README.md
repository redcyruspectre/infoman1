# Week 18 (Final Exam) — Evidence Index

All outputs below were executed live on **MySQL Community Server 9.7.2** (`127.0.0.1:3307`) strictly from the frozen `week18/release/` SQL bundle and `app/src/VetClinicApp.java`, using disposable audit/restore databases (`vetclinic_final_audit` and `vetclinic_final_restore`, cleaned up afterward) with all credentials redacted.

| File | What It Proves |
|---|---|
| `01_final_clean_install_and_views.txt` | Clean installation of all 6 base tables + 2 views from `week18/release/`, live base-row update reflection in `v_vaccine_inventory_usage` (`8 -> 12 -> 8`), and SQL `SAVEPOINT` partial vs. full rollback (`13/5 -> 13/4 -> 14/4`). |
| `02_final_app_crud_and_tx.txt` | Frozen `VetClinicApp` connected as least-privilege runtime identity verifying Owners/Pets CRUD, validation (`400`), duplicate unique (`409`), `ON DELETE RESTRICT` (`409`), atomic commit (`Bordetella 8 -> 7` reflected live in `/api/vaccines`), post-write rollback (`Anti-Rabies` stays `25`), and empty filter `[]`. |
| `03_final_privileges_and_restore.txt` | Least-privilege `SHOW GRANTS`, runtime DDL & clinical-history `DELETE` denials (`ERROR 1142`), report view read (`5` rows) vs. base write/read denials (`ERROR 1142`), `REVOKE` → denied → restore → allowed cycle, and `mysqldump --single-transaction` restore into `vetclinic_final_restore` with clean isolation. |
| Prior milestone evidence referenced | `week13/erd.png` (ERD), `week14/transactions.sql` (savepoint script), `week15/evidence/` (`01_`–`09_`), `week16/evidence/01_verification_sql_run.txt` (`EXPLAIN` + `COUNT(*)` vs `COUNT(vr.pet_id)` + `WHERE` vs `ON`) & `04_defects_before_after.txt`, `week17/restore_report.md` & `week17/uat.md`. |
