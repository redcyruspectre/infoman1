-- INFOMAN1 Week 9 Lab: Multi-Table Join Practical Test
-- Student: Red Cyrus Oloresisimo | ID: 2510818 | Section: BSIT-II

USE infoman1_canteen;

-- Task 1: INNER JOIN Basics
SELECT s.student_name, s.program, o.order_id, o.order_date
FROM students AS s
INNER JOIN orders AS o
  ON s.student_id = o.student_id
ORDER BY o.order_id;

-- Task 2a: LEFT JOIN listing all students and matched orders
SELECT s.student_name, s.program, o.order_id, o.order_date
FROM students AS s
LEFT JOIN orders AS o
  ON s.student_id = o.student_id
ORDER BY s.student_id, o.order_id;

-- Task 2b: LEFT JOIN filtered to students who never ordered
SELECT s.student_name, s.program, o.order_id, o.order_date
FROM students AS s
LEFT JOIN orders AS o
  ON s.student_id = o.student_id
WHERE o.order_id IS NULL
ORDER BY s.student_id;

-- Task 3: Four-Table Canteen Report
SELECT s.student_name,
       s.program,
       o.order_id,
       m.item_name,
       oi.quantity,
       m.price,
       oi.quantity * m.price AS line_total
FROM students AS s
INNER JOIN orders AS o
  ON s.student_id = o.student_id
INNER JOIN order_items AS oi
  ON o.order_id = oi.order_id
INNER JOIN menu_items AS m
  ON oi.menu_id = m.menu_id
ORDER BY o.order_id, m.item_name;

-- Task 4 (Version 1): Filtered August 2026 report using INNER JOIN
SELECT s.student_name AS buyer,
       o.order_date,
       m.item_name AS item,
       oi.quantity * m.price AS line_total
FROM students AS s
INNER JOIN orders AS o
  ON s.student_id = o.student_id
INNER JOIN order_items AS oi
  ON o.order_id = oi.order_id
INNER JOIN menu_items AS m
  ON oi.menu_id = m.menu_id
WHERE o.order_date >= '2026-08-01'
ORDER BY o.order_date DESC, o.order_id DESC, m.item_name ASC;

-- Task 4 (Version 2 - Broken): LEFT JOIN silently turned into INNER JOIN by WHERE
SELECT s.student_name AS buyer,
       o.order_date,
       m.item_name AS item,
       oi.quantity * m.price AS line_total
FROM students AS s
LEFT JOIN orders AS o
  ON s.student_id = o.student_id
LEFT JOIN order_items AS oi
  ON o.order_id = oi.order_id
LEFT JOIN menu_items AS m
  ON oi.menu_id = m.menu_id
WHERE o.order_date >= '2026-08-01'
ORDER BY o.order_date DESC, o.order_id DESC, m.item_name ASC;

-- Task 4 (Version 2 - Fixed): Move date condition into ON to preserve non-buyers
SELECT s.student_name AS buyer,
       o.order_date,
       m.item_name AS item,
       oi.quantity * m.price AS line_total
FROM students AS s
LEFT JOIN orders AS o
  ON s.student_id = o.student_id
 AND o.order_date >= '2026-08-01'
LEFT JOIN order_items AS oi
  ON o.order_id = oi.order_id
LEFT JOIN menu_items AS m
  ON oi.menu_id = m.menu_id
ORDER BY o.order_date DESC, o.order_id DESC, s.student_id ASC, m.item_name ASC;
