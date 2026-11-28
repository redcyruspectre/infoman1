-- INFOMAN1 Week 16 (F4): Database Integration Verification & EXPLAIN Script
-- Student: Red Cyrus Oloresisimo | ID: 2510818 | Section: BSIT-II
-- Target Database: disposable `vetclinic_f4_test` ONLY (never run failure tests on `vetclinic_final`).
-- Prerequisites (run in order as maintainer against `vetclinic_f4_test`):
--   1. week13/schema.sql
--   2. week13/seed.sql
--   3. week13/views.sql
--   4. Apply F3 least-privilege grants from week15/access_control.sql targeting `vetclinic_f4_test`
-- Note: No additive schema migration was required in Week 16; all tables, constraints,
--       and views from Week 13-15 remain complete and enforced on InnoDB (MySQL 9.7.2).

-- Safety and identity check
SELECT DATABASE() AS active_db,
       USER() AS client_identity,
       CURRENT_USER() AS matched_account,
       VERSION() AS mysql_version;

-- Section 1: Report and Aggregate Verification (Zero-Row and Multi-Row Fixtures)

-- 1A. Joined appointment schedule view (expected: 5 rows across 4 joined tables)
SELECT appointment_id, status, pet_name, species, owner_name, vet_name, consultation_fee
FROM v_appointment_schedule
ORDER BY appointment_id;

-- 1B. Vaccine inventory usage view (expected: 4 rows; Rabies=2 administered, DHPPiL=1, FVRCP=1, Bordetella=0)
SELECT vaccine_id, vaccine_name, unit_fee, doses_available, doses_administered
FROM v_vaccine_inventory_usage
ORDER BY vaccine_id;

-- 1C. Aggregate cardinality check: COUNT(*) vs COUNT(vr.pet_id) vs COUNT(DISTINCT vr.pet_id)
-- Expected on Bordetella Oral (0 records): COUNT(*)=1 (wrong), COUNT(vr.pet_id)=0 (correct).
SELECT vac.vaccine_id,
       vac.vaccine_name,
       COUNT(*) AS wrong_count_star,
       COUNT(vr.pet_id) AS correct_doses_administered,
       COUNT(DISTINCT vr.pet_id) AS distinct_pets_vaccinated
FROM vaccine AS vac
LEFT JOIN vaccination_record AS vr ON vr.vaccine_id = vac.vaccine_id
GROUP BY vac.vaccine_id, vac.vaccine_name
ORDER BY vac.vaccine_id;

-- 1D. Outer-join filter pitfall: WHERE vs ON on child date filter
-- Broken form (WHERE turns LEFT JOIN into INNER JOIN, dropping unmatched pets Snowball & Luna):
SELECT p.pet_id, p.pet_name, COUNT(vr.vaccine_id) AS doses_since_jun2026
FROM pet AS p
LEFT JOIN vaccination_record AS vr ON vr.pet_id = p.pet_id
WHERE vr.vaccination_date >= '2026-06-01'
GROUP BY p.pet_id, p.pet_name
ORDER BY p.pet_id;

-- Correct form (child filter inside ON preserves all 5 pets, returning 0 for unmatched pets):
SELECT p.pet_id, p.pet_name, COUNT(vr.vaccine_id) AS doses_since_jun2026
FROM pet AS p
LEFT JOIN vaccination_record AS vr
       ON vr.pet_id = p.pet_id
      AND vr.vaccination_date >= '2026-06-01'
GROUP BY p.pet_id, p.pet_name
ORDER BY p.pet_id;

-- Section 2: Deliberate Constraint Error Checks (run individually or via mysql --force on vetclinic_f4_test)
-- 2A. UNIQUE violation (uq_owner_email) -> expected ERROR 1062 (23000)
-- INSERT INTO owner (first_name, last_name, phone_number, email)
--   VALUES ('Dup', 'Email', '09179990001', 'maria.santos@example.com');
-- 2B. FOREIGN KEY invalid parent (fk_pet_owner) -> expected ERROR 1452 (23000)
-- INSERT INTO pet (owner_id, pet_name, species, age)
--   VALUES (999, 'GhostPet', 'Dog', 2);
-- 2C. FOREIGN KEY delete restriction (fk_pet_owner ON DELETE RESTRICT) -> expected ERROR 1451 (23000)
-- DELETE FROM owner WHERE owner_id = 1;
-- 2D. CHECK constraint violation (chk_pet_age: age BETWEEN 0 AND 40) -> expected ERROR 3819 (HY000)
-- INSERT INTO pet (owner_id, pet_name, species, age)
--   VALUES (1, 'TooOld', 'Dog', 99);
-- 2E. CHECK constraint violation (chk_vaccine_doses: doses_available >= 0) -> expected ERROR 3819 (HY000)
-- UPDATE vaccine SET doses_available = -1 WHERE vaccine_id = 4;

-- Section 3: SQL-Level Rollback Proof After Real First Write (InnoDB)
SELECT vaccine_id, vaccine_name, doses_available FROM vaccine WHERE vaccine_id = 2;
SELECT COUNT(*) AS vacc_record_count FROM vaccination_record;

START TRANSACTION;
UPDATE vaccine SET doses_available = doses_available - 1 WHERE vaccine_id = 2 AND doses_available > 0;
SELECT vaccine_id, vaccine_name, doses_available AS mid_tx_doses FROM vaccine WHERE vaccine_id = 2;
ROLLBACK;

SELECT vaccine_id, vaccine_name, doses_available AS post_rollback_doses FROM vaccine WHERE vaccine_id = 2;
SELECT COUNT(*) AS post_rollback_record_count FROM vaccination_record;

-- Section 4: EXPLAIN Query Plan Diagnostics

-- 4A. Filtered appointment schedule join (backing GET /api/appointments?status=SCHEDULED)
EXPLAIN
SELECT a.appointment_id, a.appointment_date, a.status, p.pet_name,
       CONCAT(o.first_name, ' ', o.last_name) AS owner_name,
       CONCAT('Dr. ', v.first_name, ' ', v.last_name) AS vet_name,
       a.consultation_fee
FROM appointment AS a
INNER JOIN pet AS p ON p.pet_id = a.pet_id
INNER JOIN owner AS o ON o.owner_id = p.owner_id
INNER JOIN veterinarian AS v ON v.vet_id = a.vet_id
WHERE a.status = 'SCHEDULED'
ORDER BY a.appointment_id;

-- 4B. Pet-by-owner lookup join with species filter
EXPLAIN
SELECT p.pet_id, p.pet_name, p.species, p.age,
       CONCAT(o.first_name, ' ', o.last_name) AS owner_name
FROM pet AS p
INNER JOIN owner AS o ON o.owner_id = p.owner_id
WHERE p.species = 'Dog'
ORDER BY p.pet_id;
