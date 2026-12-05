-- INFOMAN1 Week 17 (F5 Release): Reusable Join-Based SQL Views
-- Student: Red Cyrus Oloresisimo | ID: 2510818 | Section: BSIT-II
-- Execution Order: 3 of 4 (run after week17/release/schema.sql and seed.sql; also re-run on restore target for portable DEFINER)

CREATE OR REPLACE VIEW v_appointment_schedule AS
SELECT a.appointment_id,
       a.appointment_date,
       a.status,
       p.pet_name,
       p.species,
       CONCAT(o.first_name, ' ', o.last_name) AS owner_name,
       o.phone_number AS owner_phone,
       CONCAT('Dr. ', v.first_name, ' ', v.last_name) AS vet_name,
       v.specialization,
       a.reason_for_visit,
       a.consultation_fee
FROM appointment AS a
INNER JOIN pet AS p ON p.pet_id = a.pet_id
INNER JOIN owner AS o ON o.owner_id = p.owner_id
INNER JOIN veterinarian AS v ON v.vet_id = a.vet_id;

CREATE OR REPLACE VIEW v_vaccine_inventory_usage AS
SELECT vac.vaccine_id,
       vac.vaccine_name,
       vac.unit_fee,
       vac.doses_available,
       COUNT(vr.pet_id) AS doses_administered
FROM vaccine AS vac
LEFT JOIN vaccination_record AS vr ON vr.vaccine_id = vac.vaccine_id
GROUP BY vac.vaccine_id, vac.vaccine_name, vac.unit_fee, vac.doses_available;
