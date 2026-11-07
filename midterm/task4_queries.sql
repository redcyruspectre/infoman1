-- INFOMAN1 Midterm Lab Exam: Task 4 — Filtering, Functions & Aggregate Analytics
-- Student: Red Cyrus Oloresisimo | ID: 2510818 | Section: BSIT-II

USE eventhub_midterm;

-- Query 1: Compound logical filtering with explicit parentheses for AND/OR precedence
SELECT booking_id, session_code, ticket_category, ticket_price, tickets_booked
FROM booking_sessions
WHERE (ticket_category = 'VIP' OR ticket_price >= 500.00)
  AND tickets_booked >= 2
ORDER BY ticket_price DESC, booking_id ASC;

-- Query 2: Scalar string and date functions with pagination
SELECT b.booking_id,
       CONCAT(UPPER(v.venue_code), ' - ', b.event_title) AS event_label,
       DATE_FORMAT(b.booking_date, '%b %d, %Y') AS formatted_date,
       DATEDIFF(b.booking_date, '2025-04-01') AS days_into_april
FROM bookings AS b
INNER JOIN venues AS v ON b.venue_code = v.venue_code
ORDER BY b.booking_date ASC
LIMIT 5;

-- Query 3: Pattern matching with LIKE wildcards (% and _)
SELECT o.organizer_name, o.organizer_email, b.booking_id, bs.session_code, bs.ticket_category
FROM organizers AS o
INNER JOIN bookings AS b ON o.organizer_id = b.organizer_id
INNER JOIN booking_sessions AS bs ON b.booking_id = bs.booking_id
WHERE o.organizer_email LIKE '%.ph'
   OR bs.session_code LIKE 'SESS-A_'
ORDER BY b.booking_id, bs.session_code;

-- Query 4: GROUP BY and HAVING revenue summary by venue
SELECT v.venue_code,
       v.venue_name,
       COUNT(bs.session_code) AS total_sessions,
       SUM(bs.tickets_booked) AS total_tickets,
       SUM(bs.ticket_price * bs.tickets_booked) AS total_revenue
FROM venues AS v
INNER JOIN bookings AS b ON v.venue_code = b.venue_code
INNER JOIN booking_sessions AS bs ON b.booking_id = bs.booking_id
GROUP BY v.venue_code, v.venue_name
HAVING SUM(bs.ticket_price * bs.tickets_booked) > 3000.00
ORDER BY total_revenue DESC;
