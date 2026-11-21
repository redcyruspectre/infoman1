# Veterinary Clinic Final Project Application (`app/`)

Cumulative MySQL-backed Java/JDBC application for INFOMAN1 Finals Milestones F1–F5.

## Features
- **F1 (Week 13):** Connected JDBC read views (`v_appointment_schedule`, `v_vaccine_inventory_usage`), parameterized status filtering, CLI + local HTTP read interface, secret-free `.env` configuration.
- **F2 (Week 14):** Full persisted CRUD for **Owners** (`/api/owners`, `/api/owners/{id}`) and **Pets** (`/api/pets`, `/api/pets/{id}`) with PK locate-before-modify, affected-row checks, and FK-preserving `409 Conflict` delete policies; plus atomic multi-record **Vaccination Administration** (`POST /api/vaccinations/administer`) using a single-connection JDBC transaction (`setAutoCommit(false)` + `SELECT ... FOR UPDATE` + conditional stock decrement + `vaccination_record` insert + `commit()`/`rollback()`).

## Setup & Run
1. Build database from `week13/schema.sql`, `week13/seed.sql`, and `week13/views.sql`.
2. Copy `app/.env.example` to `app/.env` and set your local `vetclinic_app` password (`app/.env` is excluded by `.gitignore`).
3. Download MySQL Connector/J (`app/lib/mysql-connector-j-9.2.0.jar`).
4. Compile and start:
   ```powershell
   New-Item -ItemType Directory -Path app/build -Force | Out-Null
   javac -d app/build app/src/VetClinicApp.java
   java -cp "app/build;app/lib/mysql-connector-j-9.2.0.jar" VetClinicApp
   ```
5. Open `http://127.0.0.1:8085/` in a browser (or run `--cli` for terminal verification).
