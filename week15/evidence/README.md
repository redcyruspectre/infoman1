# Week 15 (F3) — Evidence Index

All files below were captured live against **MySQL Community Server 9.7.2** (`127.0.0.1:3307`) and `VetClinicApp` (JDK 25.0.1 + MySQL Connector/J 9.2.0), with all credentials redacted.

| File | Identity Tested | What It Proves |
|---|---|---|
| `01_show_grants_app.txt` | `vetclinic_app@127.0.0.1` | Fresh session `VERSION()`, `USER()`, `CURRENT_USER()`, `DATABASE()`, and exact object-level `SHOW GRANTS` (no DDL, no broad `db.*`). |
| `02_show_grants_report.txt` | `vetclinic_report@127.0.0.1` | Fresh session `USER()`, `CURRENT_USER()`, `DATABASE()`, and `SHOW GRANTS` showing `SELECT` only on `v_appointment_schedule`. |
| `03_show_create_view.txt` | `root@localhost` (admin) | `information_schema.VIEWS` and `SHOW CREATE VIEW` confirming `DEFINER=root@localhost` and `SQL SECURITY DEFINER`. |
| `04_runtime_app_crud.txt` | `vetclinic_app@127.0.0.1` via `VetClinicApp` | End-to-end HTTP CRUD on `/api/owners` and `/api/pets`, view reads on `/api/appointments` and `/api/vaccines`, and atomic `POST /api/vaccinations/administer` transaction on disposable `vetclinic_f3_test`. |
| `05_runtime_ddl_denied.txt` | `vetclinic_app@127.0.0.1` | Denied `CREATE TABLE zz_denied_test` (`ERROR 1142`), denied `DELETE` on `vaccination_record` (`ERROR 1142`), and denied `INSERT` on `veterinarian` (`ERROR 1142`) on disposable `vetclinic_f3_test`. |
| `06_report_select_ok.txt` | `vetclinic_report@127.0.0.1` | Fresh session reads all 5 rows of approved view `v_appointment_schedule` without holding any base-table grants. |
| `07_report_write_denied.txt` | `vetclinic_report@127.0.0.1` | Denied `INSERT INTO pet` (`ERROR 1142`) and denied direct `SELECT` on base table `owner` (`ERROR 1142`). |
| `08_revoke_then_denied.txt` | Admin `REVOKE` + fresh `vetclinic_report` | Admin revokes `SELECT` on `v_appointment_schedule`; fresh `vetclinic_report` session shows only `GRANT USAGE` and fails `SELECT` with `ERROR 1142`. |
| `09_restore_then_ok.txt` | Admin `GRANT` + fresh `vetclinic_report` | Admin restores only `SELECT` on `v_appointment_schedule`; fresh `vetclinic_report` session confirms grant and reads all 5 rows again. |
