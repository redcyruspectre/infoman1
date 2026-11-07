-- INFOMAN1 Midterm Lab Exam: Task 3 — Data Migration & Safe DML Operations
-- Student: Red Cyrus Oloresisimo | ID: 2510818 | Section: BSIT-II

USE eventhub_midterm;

-- Migrate organizers from event_booking_flat
INSERT INTO organizers (organizer_id, organizer_name, organizer_email)
SELECT DISTINCT organizer_id, organizer_name, organizer_email
FROM event_booking_flat
ORDER BY organizer_id;

-- Migrate venues from event_booking_flat
INSERT INTO venues (venue_code, venue_name, venue_city, venue_capacity)
SELECT DISTINCT venue_code, venue_name, venue_city, venue_capacity
FROM event_booking_flat
ORDER BY venue_code;

-- Migrate bookings from event_booking_flat
INSERT INTO bookings (booking_id, booking_date, event_title, organizer_id, venue_code)
SELECT DISTINCT booking_id, booking_date, event_title, organizer_id, venue_code
FROM event_booking_flat
ORDER BY booking_id;

-- Migrate booking sessions from event_booking_flat
INSERT INTO booking_sessions (booking_id, session_code, ticket_category, ticket_price, tickets_booked)
SELECT booking_id, session_code, ticket_category, ticket_price, tickets_booked
FROM event_booking_flat
ORDER BY booking_id, session_code;

-- Insert distinct atomic speakers split from speaker_list
INSERT INTO speakers (speaker_name) VALUES
('Dr. Perez'),
('Engr. Cruz'),
('Prof. Santos'),
('Ms. Lim'),
('Dr. Reyes'),
('Dr. Aquino'),
('Engr. Tan');

-- Populate session_speakers junction table by matching atomic names against speaker_list
INSERT INTO session_speakers (booking_id, session_code, speaker_id)
SELECT f.booking_id, f.session_code, sp.speaker_id
FROM event_booking_flat AS f
INNER JOIN speakers AS sp
  ON FIND_IN_SET(sp.speaker_name, REPLACE(f.speaker_list, ', ', ',')) > 0
ORDER BY f.booking_id, f.session_code, sp.speaker_id;

-- Add new unbooked venue V-CAMPUS
INSERT INTO venues (venue_code, venue_name, venue_city, venue_capacity)
VALUES ('V-CAMPUS', 'University Amphitheater', 'Quezon City', 500);

-- Safe Change Loop 1: 10% price increase on tickets originally priced above 400.00
-- Step 1: Preview target rows
SELECT booking_id, session_code, ticket_category, ticket_price,
       ROUND(ticket_price * 1.10, 2) AS projected_price
FROM booking_sessions
WHERE ticket_price > 400.00
ORDER BY booking_id, session_code;

-- Step 2: Confirm target count
SELECT COUNT(*) AS target_rows
FROM booking_sessions
WHERE ticket_price > 400.00;

-- Step 3: Execute targeted UPDATE
UPDATE booking_sessions
SET ticket_price = ROUND(ticket_price * 1.10, 2)
WHERE ticket_price > 400.00;

-- Step 4: Verify updated prices
SELECT booking_id, session_code, ticket_category, ticket_price
FROM booking_sessions
ORDER BY booking_id, session_code;

-- Safe Change Loop 2: Insert temporary venue V-TEMP and safely DELETE by primary key
INSERT INTO venues (venue_code, venue_name, venue_city, venue_capacity)
VALUES ('V-TEMP', 'Temporary Annex Pavilion', 'Makati', 50);

-- Step 1: Preview target row
SELECT venue_code, venue_name, venue_city, venue_capacity
FROM venues
WHERE venue_code = 'V-TEMP';

-- Step 2: Confirm target count
SELECT COUNT(*) AS target_rows
FROM venues
WHERE venue_code = 'V-TEMP';

-- Step 3: Execute targeted DELETE
DELETE FROM venues
WHERE venue_code = 'V-TEMP';

-- Step 4: Verify deletion
SELECT venue_code, venue_name, venue_city, venue_capacity
FROM venues
ORDER BY venue_code;

-- Constraint protection test (rejected: ERROR 3819 Check constraint 'chk_ticket_price' is violated.)
-- INSERT INTO booking_sessions (booking_id, session_code, ticket_category, ticket_price, tickets_booked)
-- VALUES (102, 'SESS-ERR', 'Standard', -100.00, 2);
