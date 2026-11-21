-- 02_view_before_after.sql: Prove views read live base-table data (repeatable via ROLLBACK)
START TRANSACTION;

-- BEFORE: appointment_id = 3 is SCHEDULED; Anti-Rabies has 2 doses administered
SELECT appointment_id, status, pet_name, owner_name, vet_name, consultation_fee
FROM v_appointment_schedule
ORDER BY appointment_id;

SELECT vaccine_id, vaccine_name, doses_available, doses_administered
FROM v_vaccine_inventory_usage
ORDER BY vaccine_id;

-- Modify base tables directly (views are NOT recreated)
UPDATE appointment SET status = 'COMPLETED' WHERE appointment_id = 3;
INSERT INTO vaccination_record (pet_id, vaccine_id, vet_id, vaccination_date, notes)
VALUES (4, 1, 3, '2026-11-15', 'Live view verification test');

-- AFTER: views immediately reflect updated base-table rows
SELECT appointment_id, status, pet_name, owner_name, vet_name, consultation_fee
FROM v_appointment_schedule
ORDER BY appointment_id;

SELECT vaccine_id, vaccine_name, doses_available, doses_administered
FROM v_vaccine_inventory_usage
ORDER BY vaccine_id;

-- Aggregate view filter demo: WHERE vs HAVING
SELECT vaccine_name, doses_available, doses_administered
FROM v_vaccine_inventory_usage
WHERE doses_available > 0
HAVING doses_administered >= 1
ORDER BY doses_administered DESC;

ROLLBACK;

-- Confirm base state restored
SELECT appointment_id, status, pet_name
FROM v_appointment_schedule
WHERE appointment_id = 3;
