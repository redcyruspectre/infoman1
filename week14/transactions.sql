-- INFOMAN1 Week 14 (F2): Transaction Commit, Rollback & Savepoint Scenarios
-- Student: Red Cyrus Oloresisimo | ID: 2510818 | Section: BSIT-II
-- Prerequisites: run in a disposable database (e.g., vetclinic_f2_test) initialized
-- with week13/schema.sql, week13/seed.sql, and week13/views.sql.
-- Never run against production data. Contains no DROP DATABASE.
--
-- Expected Seed Baseline:
--   vaccine_id = 2 (5-in-1 DHPPiL): doses_available = 14
--   vaccine_id = 3 (4-in-1 FVRCP):  doses_available = 10
--   vaccine_id = 4 (Bordetella):    doses_available = 8
--   vaccination_record count = 4

-- Scenario 1: Successful atomic commit (vaccine_id = 4, pet_id = 4)
-- Expected: doses_available 8 -> 7 AND vaccination_record count 4 -> 5
SELECT vaccine_id, vaccine_name, doses_available FROM vaccine WHERE vaccine_id = 4;
SELECT COUNT(*) AS vacc_records_before FROM vaccination_record;

START TRANSACTION;

SELECT vaccine_id, vaccine_name, doses_available
FROM vaccine
WHERE vaccine_id = 4
FOR UPDATE;

UPDATE vaccine
SET doses_available = doses_available - 1
WHERE vaccine_id = 4 AND doses_available > 0;

SELECT ROW_COUNT() AS changed_rows;

INSERT INTO vaccination_record (pet_id, vaccine_id, vet_id, vaccination_date, notes)
VALUES (4, 4, 3, '2026-11-18', 'Oral Bordetella dose committed atomically');

COMMIT;

SELECT vaccine_id, vaccine_name, doses_available FROM vaccine WHERE vaccine_id = 4;
SELECT pet_id, vaccine_id, vet_id, vaccination_date, notes
FROM vaccination_record
WHERE pet_id = 4 AND vaccine_id = 4;

-- Scenario 2: Controlled post-write failure and full rollback (vaccine_id = 3)
-- Expected: intermediate doses_available = 9, pet_id = 999 fails (ERROR 1452),
-- ROLLBACK restores doses_available = 10 and vaccination_record count remains 5.
SELECT vaccine_id, vaccine_name, doses_available FROM vaccine WHERE vaccine_id = 3;
SELECT COUNT(*) AS vacc_records_before_fail FROM vaccination_record;

START TRANSACTION;

SELECT vaccine_id, vaccine_name, doses_available
FROM vaccine
WHERE vaccine_id = 3
FOR UPDATE;

UPDATE vaccine
SET doses_available = doses_available - 1
WHERE vaccine_id = 3 AND doses_available > 0;

SELECT ROW_COUNT() AS changed_rows;
SELECT vaccine_id, doses_available AS intermediate_doses FROM vaccine WHERE vaccine_id = 3;

-- Deliberate post-write failure: nonexistent pet_id = 999 triggers FK ERROR 1452
INSERT INTO vaccination_record (pet_id, vaccine_id, vet_id, vaccination_date, notes)
VALUES (999, 3, 3, '2026-11-18', 'Forced post-write failure test');

ROLLBACK;

SELECT vaccine_id, vaccine_name, doses_available AS doses_after_rollback FROM vaccine WHERE vaccine_id = 3;
SELECT COUNT(*) AS vacc_records_after_rollback FROM vaccination_record;

-- Scenario 3: Savepoint partial rollback vs. full rollback (vaccine_id = 2)
-- Expected: 14 -> 13 -> SAVEPOINT -> mistaken insert (6 rows) -> ROLLBACK TO SAVEPOINT (5 rows, still 13) -> ROLLBACK (14)
SELECT vaccine_id, vaccine_name, doses_available FROM vaccine WHERE vaccine_id = 2;
SELECT COUNT(*) AS vacc_records_before_sp FROM vaccination_record;

START TRANSACTION;

UPDATE vaccine
SET doses_available = doses_available - 1
WHERE vaccine_id = 2 AND doses_available > 0;

SAVEPOINT after_stock_decrement;

INSERT INTO vaccination_record (pet_id, vaccine_id, vet_id, vaccination_date, notes)
VALUES (5, 2, 3, '2026-11-19', 'Mistaken canine vaccine entry on cat');

SELECT vaccine_id, doses_available AS doses_before_sp_rollback FROM vaccine WHERE vaccine_id = 2;
SELECT COUNT(*) AS records_before_sp_rollback FROM vaccination_record;

ROLLBACK TO SAVEPOINT after_stock_decrement;

SELECT vaccine_id, doses_available AS doses_after_sp_rollback FROM vaccine WHERE vaccine_id = 2;
SELECT COUNT(*) AS records_after_sp_rollback FROM vaccination_record;

ROLLBACK;

SELECT vaccine_id, doses_available AS doses_after_full_rollback FROM vaccine WHERE vaccine_id = 2;
SELECT COUNT(*) AS records_after_full_rollback FROM vaccination_record;
