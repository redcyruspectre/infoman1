-- INFOMAN1 Week 13 (F1): Read-Only SQL Comparison Queries
-- Run against vetclinic_final to compare directly with VetClinicApp outputs.

SELECT appointment_id, appointment_date, status, pet_name, species,
       owner_name, owner_phone, vet_name, specialization,
       reason_for_visit, consultation_fee
FROM v_appointment_schedule
ORDER BY appointment_id;

SELECT appointment_id, appointment_date, status, pet_name, owner_name, vet_name, consultation_fee
FROM v_appointment_schedule
WHERE status = 'COMPLETED'
ORDER BY appointment_id;

SELECT vaccine_id, vaccine_name, unit_fee, doses_available, doses_administered
FROM v_vaccine_inventory_usage
ORDER BY vaccine_id;
