# Week 13 (F1) Evidence Index

All scripts in this folder were run live against MySQL **9.7.2** (`127.0.0.1:3307`) and the running Java/JDBC backend (`app/src/VetClinicApp.java`).

| File | Purpose |
|---|---|
| `01_schema_inspection.sql` / `01_schema_inspection.txt` | Verifies `SELECT VERSION()`, `SHOW FULL TABLES`, `information_schema.TABLE_CONSTRAINTS`, `SHOW CREATE TABLE` (all 6 tables), and `SHOW CREATE VIEW` (both views). |
| `02_view_before_after.sql` / `02_view_before_after.txt` | Runs inside `START TRANSACTION ... ROLLBACK` to prove `v_appointment_schedule` and `v_vaccine_inventory_usage` reflect live base-table updates without recreating the views, plus `WHERE` vs. `HAVING` demo. |
| `03_rejected_inputs.sql` / `03_rejected_inputs.txt` | Deliberate constraint rejection tests in disposable `vetclinic_f1_test`: duplicate `UNIQUE` (`1062`), invalid `FK` (`1452`), parent `DELETE` blocked (`1451`), and `CHECK` violations (`3819`). |
| `04_view_update_limits.sql` / `04_view_update_limits.txt` | Demonstrates MySQL rejecting direct writes through aggregate/multi-table views (`1288` / `1471`), followed by updating the base table and seeing the change reflected in the view. |
| `05_sql_side.txt` | Direct MySQL output of `../compare_queries.sql` against `vetclinic_final` (ground truth). |
| `06_app_api_response.json` | Live JSON responses from `GET /api/appointments`, `GET /api/appointments?status=COMPLETED`, and `GET /api/vaccines` matching `05_sql_side.txt` row-for-row. |
| `07_app_cli_and_error.txt` | Live Java/JDBC CLI reads (all rows + bound `PreparedStatement` `--status=SCHEDULED`) and redacted wrong-password error test (`SQLState=28000, ErrorCode=1045`). |

## Reproducing the Evidence

From `week13/` (against a disposable database `vetclinic_f1_test` built from `schema.sql`, `seed.sql`, and `views.sql`):

```powershell
$env:MYSQL_PWD = "<YOUR_LOCAL_PASSWORD>"
mysql -h 127.0.0.1 -P 3307 -u root -t --commands vetclinic_final < evidence/01_schema_inspection.sql > evidence/01_schema_inspection.txt
mysql -h 127.0.0.1 -P 3307 -u root -t -vvv vetclinic_f1_test < evidence/02_view_before_after.sql > evidence/02_view_before_after.txt
mysql -h 127.0.0.1 -P 3307 -u root -t -vvv --force vetclinic_f1_test < evidence/03_rejected_inputs.sql > evidence/03_rejected_inputs.txt
mysql -h 127.0.0.1 -P 3307 -u root -t -vvv --force vetclinic_f1_test < evidence/04_view_update_limits.sql > evidence/04_view_update_limits.txt
mysql -h 127.0.0.1 -P 3307 -u root -t -vvv vetclinic_final < compare_queries.sql > evidence/05_sql_side.txt
Remove-Item Env:MYSQL_PWD
```
