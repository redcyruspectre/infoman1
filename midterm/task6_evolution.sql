-- INFOMAN1 Midterm Lab Exam: Task 6 — Schema Evolution & Cross-Week Synthesis
-- Student: Red Cyrus Oloresisimo | ID: 2510818 | Section: BSIT-II

USE eventhub_midterm;

-- Task 6.1: Add venue_status column with NOT NULL, DEFAULT, and CHECK constraint
ALTER TABLE venues
ADD COLUMN venue_status VARCHAR(20) NOT NULL DEFAULT 'ACTIVE',
ADD CONSTRAINT chk_venue_status
    CHECK (venue_status IN ('ACTIVE', 'MAINTENANCE', 'CLOSED'));

-- Task 6.2: Targeted primary-key UPDATE
UPDATE venues
SET venue_status = 'MAINTENANCE'
WHERE venue_code = 'V-PARK';

-- Task 6.3: Invalid status constraint test (rejected: ERROR 3819 Check constraint 'chk_venue_status' is violated.)
-- UPDATE venues SET venue_status = 'RETIRED' WHERE venue_code = 'V-PARK';

-- Task 6.4: Integrated synthesis report (joins, COALESCE, aggregation, GROUP BY, ORDER BY)
SELECT v.venue_code,
       v.venue_name,
       v.venue_city,
       v.venue_status,
       COUNT(DISTINCT b.booking_id) AS total_bookings,
       COUNT(bs.session_code) AS total_sessions,
       COALESCE(SUM(bs.tickets_booked), 0) AS total_tickets,
       COALESCE(SUM(bs.ticket_price * bs.tickets_booked), 0.00) AS total_revenue
FROM venues AS v
LEFT JOIN bookings AS b ON v.venue_code = b.venue_code
LEFT JOIN booking_sessions AS bs ON b.booking_id = bs.booking_id
GROUP BY v.venue_code, v.venue_name, v.venue_city, v.venue_status
ORDER BY total_revenue DESC, v.venue_code ASC;
