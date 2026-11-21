-- 03_rejected_inputs.sql: Deliberate constraint violation tests (run with --force in disposable test DB)

-- T1: Duplicate UNIQUE owner email -> ERROR 1062
INSERT INTO owner (first_name, last_name, phone_number, email)
VALUES ('Test', 'Duplicate', '09998887777', 'maria.santos@example.com');

-- T2: Duplicate UNIQUE veterinarian license_no -> ERROR 1062
INSERT INTO veterinarian (first_name, last_name, license_no, specialization)
VALUES ('Test', 'Vet', 'PRC-VET-2019-011', 'Dentistry');

-- T3: Invalid FOREIGN KEY owner_id = 999 on pet -> ERROR 1452
INSERT INTO pet (owner_id, pet_name, species, age)
VALUES (999, 'GhostPet', 'Dog', 3);

-- T4: Deleting parent owner with linked pets blocked by FK -> ERROR 1451
DELETE FROM owner WHERE owner_id = 1;

-- T5: Negative vaccine stock violates CHECK (doses_available >= 0) -> ERROR 3819
INSERT INTO vaccine (vaccine_name, unit_fee, doses_available)
VALUES ('Invalid Stock Vaccine', 200.00, -5);

-- T6: Invalid appointment status violates CHECK -> ERROR 3819
INSERT INTO appointment (pet_id, vet_id, appointment_date, reason_for_visit, consultation_fee, status)
VALUES (1, 1, '2026-11-20 10:00:00', 'Invalid status test', 500.00, 'PENDING');
