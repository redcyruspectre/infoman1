# Week 14 (F2) Evidence Index

All scripts and API calls were executed live against a disposable MySQL **9.7.2** database (`vetclinic_f2_test`, initialized from `week13/schema.sql`, `week13/seed.sql`, and `week13/views.sql`) and the running Java/JDBC backend (`app/src/VetClinicApp.java`) connecting as non-root `vetclinic_app`.

| File | Purpose |
|---|---|
| `01_sql_transactions.txt` | Full `-t -vvv --force` output of `../transactions.sql` (Scenario 1 commit, Scenario 2 post-write FK `ERROR 1452` full rollback, Scenario 3 savepoint partial rollback vs. full rollback) plus separate-connection verification. |
| `02_app_crud_owners.txt` | Persisted Owners CRUD via `POST/GET/PUT/DELETE /api/owners`, invalid input tests (`400`, `409`, `404`), FK-protected parent delete (`409 Conflict`), and MySQL verification queries. |
| `03_app_crud_pets.txt` | Persisted Pets CRUD via `POST/GET/PUT/DELETE /api/pets`, invalid FK/age/ID tests (`400`, `404`), FK-protected delete (`409 Conflict`), and MySQL verification queries. |
| `04_app_tx_commit.txt` | Live application atomic workflow (`POST /api/vaccinations/administer`) with separate-connection before-state and after-state MySQL queries confirming both `vaccine.doses_available` decrement (`8 -> 7`) and `vaccination_record` insert (`4 -> 5`) committed together. |
| `05_app_tx_rollback.txt` | Live application post-write failure tests (`pet_id = 999` FK error & duplicate composite PK error after stock decrement) with separate-connection before-state and after-state MySQL queries proving zero partial persistence. |
