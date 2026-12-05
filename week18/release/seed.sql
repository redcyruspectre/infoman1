-- INFOMAN1 Week 17 (F5 Release): Deterministic Fictional Seed Data
-- Student: Red Cyrus Oloresisimo | ID: 2510818 | Section: BSIT-II
-- Execution Order: 2 of 4 (run after week17/release/schema.sql inside the same database)
-- Note: Contains strictly fictional sample records (4 owners, 3 vets, 5 pets, 4 vaccines, 5 appointments, 4 vaccination records).

INSERT INTO owner (owner_id, first_name, last_name, phone_number, email) VALUES
(1, 'Maria',  'Santos',    '09171234501', 'maria.santos@example.com'),
(2, 'Carlos', 'Mendoza',   '09182345602', 'carlos.mendoza@example.com'),
(3, 'Elena',  'Reyes',     '09193456703', 'elena.reyes@example.com'),
(4, 'Paolo',  'Villanueva','09204567804', 'paolo.villanueva@example.com');

INSERT INTO veterinarian (vet_id, first_name, last_name, license_no, specialization) VALUES
(1, 'Hannah', 'Cruz',     'PRC-VET-2019-011', 'Small Animal Internal Medicine'),
(2, 'Miguel', 'Bautista', 'PRC-VET-2020-042', 'Veterinary Surgery'),
(3, 'Clara',  'Navarro',  'PRC-VET-2021-089', 'Preventive Care and Immunization');

INSERT INTO pet (pet_id, owner_id, pet_name, species, age) VALUES
(1, 1, 'Bantay',  'Dog',    5),
(2, 1, 'Muning',  'Cat',    3),
(3, 2, 'Rocky',   'Dog',    2),
(4, 3, 'Snowball','Rabbit', 1),
(5, 4, 'Luna',    'Cat',    4);

INSERT INTO vaccine (vaccine_id, vaccine_name, unit_fee, doses_available) VALUES
(1, 'Anti-Rabies 1-Year',  350.00, 25),
(2, '5-in-1 DHPPiL (Dog)', 650.00, 14),
(3, '4-in-1 FVRCP (Cat)',  600.00, 10),
(4, 'Bordetella Oral',     450.00,  8);

INSERT INTO appointment (appointment_id, pet_id, vet_id, appointment_date, reason_for_visit, consultation_fee, status) VALUES
(1, 1, 1, '2026-11-10 09:00:00', 'Annual physical checkup',            500.00, 'COMPLETED'),
(2, 2, 3, '2026-11-10 10:30:00', 'Feline vaccination booster',         450.00, 'COMPLETED'),
(3, 3, 2, '2026-11-12 14:00:00', 'Right paw sprain evaluation',        750.00, 'SCHEDULED'),
(4, 4, 1, '2026-11-13 11:00:00', 'Dietary and dental examination',     500.00, 'SCHEDULED'),
(5, 5, 3, '2026-11-14 15:30:00', 'Skin allergy follow-up',             550.00, 'SCHEDULED');

INSERT INTO vaccination_record (pet_id, vaccine_id, vet_id, vaccination_date, notes) VALUES
(1, 1, 3, '2026-10-05', 'No adverse reaction observed'),
(1, 2, 3, '2026-10-05', 'Annual core booster administered'),
(2, 3, 3, '2026-11-10', 'Booster completed during appointment #2'),
(3, 1, 3, '2026-10-20', 'Initial rabies immunization');
