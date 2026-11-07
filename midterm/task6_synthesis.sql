-- INFOMAN1 Midterm Lab Exam: Task 6 — Schema Evolution & Cross-Week Synthesis
-- Student: Red Cyrus Oloresisimo | ID: 2510818 | Section: BSIT-II

USE eventhub_midterm;

-- Task 6.1: Add venue_status column with NOT NULL, DEFAULT, and CHECK constraint
ALTER TABLE venues
ADD COLUMN venue_status VARCHAR(20) NOT NULL DEFAULT 'ACTIVE',
ADD CONSTRAINT chk_venue_status
    CHECK (venue_status IN ('ACTIVE', 'RENOVATION', 'INACTIVE'));

-- Task 6.2: Safe primary-key UPDATE setting V-PARK to RENOVATION
UPDATE venues
SET venue_status = 'RENOVATION'
WHERE venue_code = 'V-PARK';

-- Task 6.3: Invalid status constraint test (rejected: ERROR 3819 Check constraint 'chk_venue_status' is violated.)
-- UPDATE venues SET venue_status = 'CLOSED' WHERE venue_code = 'V-PARK';

-- Task 6.4: Integrated analytical synthesis report
SELECT v.venue_name,
       v.venue_city,
       COUNT(DISTINCT b.booking_id) AS total_bookings,
       SUM(bs.tickets_booked) AS total_attendees,
       ROUND(AVG(bs.ticket_price), 2) AS avg_ticket_price,
       SUM(bs.tickets_booked * bs.ticket_price) AS total_revenue
FROM venues AS v
INNER JOIN bookings AS b ON v.venue_code = b.venue_code
INNER JOIN booking_sessions AS bs ON b.booking_id = bs.booking_id
WHERE v.venue_status = 'ACTIVE'
GROUP BY v.venue_name, v.venue_city
HAVING AVG(bs.ticket_price) > 300.00
ORDER BY total_revenue DESC;
