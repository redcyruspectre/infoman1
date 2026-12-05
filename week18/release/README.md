# Week 18 (Final Release) — Database Bundle Execution Order

This directory contains the frozen, reviewed final database release bundle matching `app/src/VetClinicApp.java` (INFOMAN1-only Veterinary Clinic Management System, MySQL Community Server **9.7.2** / InnoDB).

Execute in exact order against a newly created empty database (for example `vetclinic_final`) using your local MySQL maintainer account (`root@localhost`):

| Step | File | Purpose | Notes |
|---|---|---|---|
| 0 | *(manual)* | `CREATE DATABASE IF NOT EXISTS vetclinic_final CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;` | Never run destructive resets on an existing working database. |
| 1 | `schema.sql` | Creates all 6 InnoDB 3NF tables with PK, FK (`ON DELETE RESTRICT`), `UNIQUE`, `NOT NULL`, and `CHECK` constraints. | Parent-before-child order. |
| 2 | `seed.sql` | Loads deterministic fictional seed data (4 owners, 3 vets, 5 pets, 4 vaccines, 5 appointments, 4 vaccination records). | Parent-before-child order. |
| 3 | `views.sql` | Creates `v_appointment_schedule` and `v_vaccine_inventory_usage` (`SQL SECURITY DEFINER`). | Re-run on any restore target so view `DEFINER` matches the target maintainer. |
| 4 | `access_control.sql` | Sanitized least-privilege template creating `'vetclinic_app'@'127.0.0.1'` and `'vetclinic_report'@'127.0.0.1'` (plus commented backup/restore rehearsal accounts). | Copy to gitignored `access_control.local.sql`, replace `<LOCAL_*_PASSWORD>`, execute, then delete local copy. |
| 5 | `.env.example` | Sanitized runtime configuration template (`DB_HOST`, `DB_PORT`, `DB_NAME`, `DB_USER`, `DB_PASSWORD`, `APP_PORT`). | Copy to gitignored `app/.env` and set your local `DB_PASSWORD`. |
| *(Ref)* | `backup_sample.sql` | Sanitized portable logical dump generated from the fictional seed with source-specific `DEFINER=` clauses stripped. | Used to rehearse clean restore into a brand-new empty target database. |

Full setup, smoke-test, backup, and separate-target restore instructions are in `../setup.md`.
