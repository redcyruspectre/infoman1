# Week 17 (F5) — Database Release Bundle Execution Order

Execute these files **in exact order** against a newly created empty database (for example `vetclinic_final`) using your local MySQL maintainer account (`root@localhost`):

| Step | File | Purpose | Notes |
|---|---|---|---|
| 0 | *(manual)* | `CREATE DATABASE IF NOT EXISTS vetclinic_final CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;` | Never run destructive resets against an existing populated database. |
| 1 | `schema.sql` | Creates the 6 InnoDB 3NF domain tables with PK, FK (`ON DELETE RESTRICT`), `UNIQUE`, `NOT NULL`, and `CHECK` constraints. | Parent-before-child table order. |
| 2 | `seed.sql` | Loads deterministic fictional seed data (4 owners, 3 vets, 5 pets, 4 vaccines, 5 appointments, 4 vaccination records). | Parent-before-child insert order. |
| 3 | `views.sql` | Creates `v_appointment_schedule` and `v_vaccine_inventory_usage` (`SQL SECURITY DEFINER`). | Re-run this file on any restore target so view `DEFINER` matches the target maintainer. |
| 4 | `access_control.sql` | Sanitized template creating least-privilege `'vetclinic_app'@'127.0.0.1'` and `'vetclinic_report'@'127.0.0.1'`. | Copy to gitignored `access_control.local.sql`, substitute `<LOCAL_*_PASSWORD>`, execute, then delete the local copy. |

No separate incremental migration files are required for this release: `schema.sql` represents the complete frozen F5 schema matching `app/src/VetClinicApp.java`. Full clean-install, smoke-test, backup, and restore commands are documented in `../setup.md`.
