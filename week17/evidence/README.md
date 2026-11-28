# Week 17 (F5) — Evidence Index

All files below were captured live on **MySQL Community Server 9.7.2** (`127.0.0.1:3307`) and `VetClinicApp` (JDK 25.0.1 + MySQL Connector/J 9.2.0), with all credentials redacted and working database `vetclinic_final` left untouched.

| File | Scope | What It Proves |
|---|---|---|
| `01_restore_verification.txt` | `vetclinic_f5_source` → `vetclinic_f5_restore_check` | `mysqldump` export inspection (`12,950` bytes, `0` `CREATE DATABASE`/`USE`, `0` `mysql.*`, `2` view `DEFINER` clauses handled), identical pre/post row counts across all 6 tables, restored views (`5` & `4` rows), least-privilege `SHOW GRANTS`, and constraint/DDL rejections (`1062`, `1452`, `1451`, `3819`, `1142`). |
| `02_uat_acceptance_run.txt` | `VetClinicApp` pointed at `vetclinic_f5_restore_check` (`port 8088`) | All 6 UAT acceptance scenarios (`A1`–`A6`): Create/Read, Update, `ON DELETE RESTRICT` + clean delete, Joined/Aggregate reports, Atomic commit (`8 -> 7`) + post-write failure rollback (`25` unchanged) + source/target isolation proof, and least-privilege runtime active after restore. |
| `../release/backup_sample.sql` | Sanitized logical dump of fictional seed | Small portable dump generated from `vetclinic_f5_source` with source-specific `DEFINER=` clauses stripped and zero secrets or `mysql.*` system tables. |
