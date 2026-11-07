-- INFOMAN1 Midterm Lab Exam: Task 5 — Multi-Table Joins & Outer Join Diagnostics
-- Student: Red Cyrus Oloresisimo | ID: 2510818 | Section: BSIT-II

USE eventhub_midterm;

-- Task 5.1: Multi-table INNER JOIN across 4 normalized tables
SELECT b.booking_id,
       b.booking_date,
       b.event_title,
       o.organizer_name,
       v.venue_name,
       bs.session_code,
       bs.ticket_category,
       bs.tickets_booked,
       bs.ticket_price,
       bs.tickets_booked * bs.ticket_price AS session_revenue
FROM bookings AS b
INNER JOIN organizers AS o ON b.organizer_id = o.organizer_id
INNER JOIN venues AS v ON b.venue_code = v.venue_code
INNER JOIN booking_sessions AS bs ON b.booking_id = bs.booking_id
ORDER BY b.booking_id, bs.session_code;

-- Task 5.2: Finding unbooked venues (LEFT JOIN ... WHERE ... IS NULL)
SELECT v.venue_code, v.venue_name, v.venue_city, v.venue_capacity
FROM venues AS v
LEFT JOIN bookings AS b ON v.venue_code = b.venue_code
WHERE b.booking_id IS NULL
ORDER BY v.venue_code;

-- Task 5.3 Version A (Flawed): WHERE filter on right table creates silent INNER JOIN
SELECT v.venue_code, v.venue_name, b.booking_id, b.booking_date
FROM venues AS v
LEFT JOIN bookings AS b ON v.venue_code = b.venue_code
WHERE b.booking_date >= '2025-04-15'
ORDER BY v.venue_code, b.booking_id;

-- Task 5.3 Version B (Correct): Move date filter into ON clause to preserve unbooked venues
SELECT v.venue_code, v.venue_name, b.booking_id, b.booking_date
FROM venues AS v
LEFT JOIN bookings AS b
  ON v.venue_code = b.venue_code
 AND b.booking_date >= '2025-04-15'
ORDER BY v.venue_code, b.booking_id;
