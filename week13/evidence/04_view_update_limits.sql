-- 04_view_update_limits.sql: Prove non-updatable aggregate/multi-table view limits (run with --force)
START TRANSACTION;

-- U1: UPDATE on GROUP BY aggregate view fails -> ERROR 1288
UPDATE v_vaccine_inventory_usage
SET doses_available = 20
WHERE vaccine_id = 1;

-- U2: INSERT into multi-table join view fails -> ERROR 1471 / 1394
INSERT INTO v_appointment_schedule (appointment_id, status, pet_name, owner_name, vet_name, consultation_fee)
VALUES (99, 'SCHEDULED', 'TestPet', 'Test Owner', 'Dr. Test', 500.00);

-- U3: Correct pattern — UPDATE the base table directly, then read the updated view
UPDATE vaccine SET doses_available = 24 WHERE vaccine_id = 1;
SELECT vaccine_id, vaccine_name, doses_available, doses_administered
FROM v_vaccine_inventory_usage
WHERE vaccine_id = 1;

ROLLBACK;
