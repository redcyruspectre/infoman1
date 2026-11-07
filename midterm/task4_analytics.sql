-- INFOMAN1 Midterm Lab Exam: Task 4 — Filtering, Functions & Aggregate Analytics
-- Student: Red Cyrus Oloresisimo | ID: 2510818 | Section: BSIT-II

USE eventhub_midterm;

-- Query 1: Logical filtering and operator precedence with explicit parentheses
SELECT b.booking_id,
       bs.session_code,
       b.booking_date,
       bs.ticket_category,
       bs.ticket_price
FROM bookings AS b
INNER JOIN booking_sessions AS bs ON b.booking_id = bs.booking_id
WHERE b.booking_date BETWEEN '2025-04-10' AND '2025-04-20'
  AND (bs.ticket_category = 'VIP' OR bs.ticket_price > 500.00)
ORDER BY b.booking_date, b.booking_id, bs.session_code;

-- Query 2: Text and date scalar functions
SELECT b.booking_id,
       b.event_title,
       CONCAT(o.organizer_name, ' <', o.organizer_email, '>') AS contact_card,
       b.booking_date,
       DATEDIFF('2025-05-01', b.booking_date) AS days_before_may1
FROM bookings AS b
INNER JOIN organizers AS o ON b.organizer_id = o.organizer_id
ORDER BY b.booking_date, b.booking_id;

-- Query 3: Pattern matching with LIKE wildcards (%City or M%)
SELECT venue_code, venue_name, venue_city, venue_capacity
FROM venues
WHERE venue_city LIKE '%City'
   OR venue_city LIKE 'M%'
ORDER BY venue_code;

-- Query 4: Grouping and HAVING by ticket category
SELECT ticket_category,
       SUM(tickets_booked) AS total_tickets_booked,
       SUM(tickets_booked * ticket_price) AS gross_revenue
FROM booking_sessions
GROUP BY ticket_category
HAVING SUM(tickets_booked) >= 5
ORDER BY gross_revenue DESC;
