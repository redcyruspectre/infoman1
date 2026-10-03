# INFOMAN1 — Week 9 Lab Answers

Name: Red Cyrus Oloresisimo
Student ID: 2510818
GitHub repo: https://github.com/redcyruspectre/infoman1
Date submitted: October 3, 2026

**Database:** `infoman1_canteen` ([week9_seed.sql](week9_seed.sql)) | **Queries:** [week9_queries.sql](week9_queries.sql)

---

## Task 1 — INNER JOIN Basics

**Approach / explanation:**
I joined `students` (`s`) and `orders` (`o`) using an `INNER JOIN` with an explicit `ON s.student_id = o.student_id` condition to match each order to its buyer. I selected `s.student_name`, `s.program`, `o.order_id`, and `o.order_date`, then sorted the result by `o.order_id`. Running the query returned 3 rows representing only students who placed orders (Ana Cruz with orders 101 and 102, and Dan Reyes with order 103).

**Code / query used (if applicable):**
```sql
SELECT s.student_name, s.program, o.order_id, o.order_date
FROM students AS s
INNER JOIN orders AS o
  ON s.student_id = o.student_id
ORDER BY o.order_id;
```

**Evidence (screenshot filename, output, or file reference in this folder):**
`task1_output.png` (and [week9_queries.sql](week9_queries.sql))

![Task 1 — INNER JOIN Basics](task1_output.png)

```text
+--------------+---------+----------+------------+
| student_name | program | order_id | order_date |
+--------------+---------+----------+------------+
| Ana Cruz     | BSIT    |      101 | 2026-08-10 |
| Ana Cruz     | BSIT    |      102 | 2026-08-15 |
| Dan Reyes    | BSIT    |      103 | 2026-08-16 |
+--------------+---------+----------+------------+
3 rows in set (0.006 sec)
```

**Reflection question:**
Why does an INNER JOIN hide students who never ordered, and when is that exactly the behavior a sales report wants?

An `INNER JOIN` returns only rows where the join condition finds a matching key in both tables, so any student whose `student_id` does not exist in `orders` is excluded. A sales or revenue report wants that exact behavior because it needs only actual completed transactions and buyers, without cluttering financial totals with non-buying students and `NULL` order entries.

---

## Task 2 — Finding Missing Relationships

**Approach / explanation:**
For Query (a), I used a `LEFT JOIN` from `students` (`s`) to `orders` (`o`) on `s.student_id = o.student_id` so every student appears in the result, with `NULL` filling `order_id` and `order_date` for non-buyers (5 rows total). For Query (b), I added `WHERE o.order_id IS NULL` to isolate only the unmatched students. Ben Lim (`BSCS`) and Cara Yu (`BSIS`) appear in Query (b) because neither `student_id = 2` nor `student_id = 3` has any matching row in the `orders` table.

**Code / query used (if applicable):**
```sql
-- Query (a): All students with any matched order
SELECT s.student_name, s.program, o.order_id, o.order_date
FROM students AS s
LEFT JOIN orders AS o
  ON s.student_id = o.student_id
ORDER BY s.student_id, o.order_id;

-- Query (b): Students who never ordered
SELECT s.student_name, s.program, o.order_id, o.order_date
FROM students AS s
LEFT JOIN orders AS o
  ON s.student_id = o.student_id
WHERE o.order_id IS NULL
ORDER BY s.student_id;
```

**Evidence (screenshot filename, output, or file reference in this folder):**
`task2a_output.png`, `task2b_output.png` (and [week9_queries.sql](week9_queries.sql))

![Task 2a — LEFT JOIN All Students](task2a_output.png)

![Task 2b — Students Who Never Ordered](task2b_output.png)

```text
-- Query (a)
+--------------+---------+----------+------------+
| student_name | program | order_id | order_date |
+--------------+---------+----------+------------+
| Ana Cruz     | BSIT    |      101 | 2026-08-10 |
| Ana Cruz     | BSIT    |      102 | 2026-08-15 |
| Ben Lim      | BSCS    |     NULL | NULL       |
| Cara Yu      | BSIS    |     NULL | NULL       |
| Dan Reyes    | BSIT    |      103 | 2026-08-16 |
+--------------+---------+----------+------------+
5 rows in set (0.038 sec)

-- Query (b)
+--------------+---------+----------+------------+
| student_name | program | order_id | order_date |
+--------------+---------+----------+------------+
| Ben Lim      | BSCS    |     NULL | NULL       |
| Cara Yu      | BSIS    |     NULL | NULL       |
+--------------+---------+----------+------------+
2 rows in set (0.004 sec)
```

**Note on Query (b):** Ben Lim (`student_id = 2`) and Cara Yu (`student_id = 3`) appear because they have zero rows in `orders`, so the `LEFT JOIN` sets their order columns to `NULL`.

**Reflection question:**
What does NULL mean in the unmatched columns of a LEFT JOIN, and why must you test it with IS NULL instead of equals?

In a `LEFT JOIN`, `NULL` in the right-side columns means no matching record existed in the right table for that left-table row. You must test with `IS NULL` because `NULL` represents the absence of a value rather than a regular value, so `o.order_id = NULL` evaluates to `UNKNOWN` (never true) in SQL's three-valued logic and returns zero rows.

---

## Task 3 — Four-Table Canteen Report

**Approach / explanation:**
I chained three `INNER JOIN` clauses across `students` (`s`), `orders` (`o`), `order_items` (`oi`), and `menu_items` (`m`), giving each join its own explicit `ON` key relationship (`s.student_id = o.student_id`, `o.order_id = oi.order_id`, and `oi.menu_id = m.menu_id`). Every column was qualified with its table alias to eliminate ambiguity on shared keys (`student_id`, `order_id`, `menu_id`), and I calculated `oi.quantity * m.price AS line_total`. Sorting by `o.order_id, m.item_name` returned all 4 order line items accurately.

**Code / query used (if applicable):**
```sql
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
```

**Evidence (screenshot filename, output, or file reference in this folder):**
`task3_output.png` (and [week9_queries.sql](week9_queries.sql))

![Task 3 — Four-Table Canteen Report](task3_output.png)

```text
+--------------+---------+----------+--------------+----------+-------+------------+
| student_name | program | order_id | item_name    | quantity | price | line_total |
+--------------+---------+----------+--------------+----------+-------+------------+
| Ana Cruz     | BSIT    |      101 | Iced Tea     |        1 | 30.00 |      30.00 |
| Ana Cruz     | BSIT    |      101 | Siomai Rice  |        2 | 65.00 |     130.00 |
| Ana Cruz     | BSIT    |      102 | Burger Steak |        1 | 89.00 |      89.00 |
| Dan Reyes    | BSIT    |      103 | Siomai Rice  |        1 | 65.00 |      65.00 |
+--------------+---------+----------+--------------+----------+-------+------------+
4 rows in set (0.006 sec)
```

**Reflection question:**
Why does each JOIN in a multi-table chain need its own ON condition, and what goes wrong when two joins share one?

Each `JOIN` links one specific parent-child key pair between two tables, so giving every join its own `ON` clause keeps the exact join relationship clear and ensures rows match only on valid keys. If a join omits its own `ON` condition (or tries to cram unrelated join conditions together incorrectly), SQL either raises a syntax error or creates an unintended Cartesian product (cross join) that multiplies rows and corrupts counts and totals.

---

## Task 4 — Aliases, Filters, and the Silent Inner Join

**Approach / explanation:**
I first built the August 2026 sales report using `INNER JOIN` with `WHERE o.order_date >= '2026-08-01'` sorted newest first, returning 4 order-line rows. Next, I built the second version starting from `LEFT JOIN` while keeping `WHERE o.order_date >= '2026-08-01'`, which also returned only 4 rows instead of 6—silently dropping non-buyers Ben Lim and Cara Yu because `NULL >= '2026-08-01'` evaluates to `UNKNOWN` and `WHERE` discards those rows. Moving the date condition into the `ON` clause (`AND o.order_date >= '2026-08-01'`), or explicitly allowing `OR o.order_id IS NULL` in `WHERE`, fixed the silent inner join and restored all 6 rows (4 order lines plus 2 non-buyers).

**Code / query used (if applicable):**
```sql
-- Version 1: Filtered August 2026 report (INNER JOIN — 4 rows)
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

-- Version 2 (Broken): LEFT JOIN silently turned into INNER JOIN by WHERE (4 rows)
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

-- Version 2 (Fixed): Move date condition into ON to preserve non-buyers (6 rows)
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
```

**Evidence (screenshot filename, output, or file reference in this folder):**
`task4a_output.png`, `task4b_output.png`, `task4c_output.png` (and [week9_queries.sql](week9_queries.sql))

![Task 4a — Filtered INNER JOIN (4 rows)](task4a_output.png)

![Task 4b — Broken LEFT JOIN with WHERE (4 rows)](task4b_output.png)

![Task 4c — Fixed LEFT JOIN with ON Condition (6 rows)](task4c_output.png)

- **Version 1 (`INNER JOIN` + `WHERE o.order_date >= '2026-08-01'`):** **4 rows** (Dan Reyes on `2026-08-16`, Ana Cruz on `2026-08-15`, and Ana Cruz's 2 items on `2026-08-10`).
- **Version 2 Broken (`LEFT JOIN` + `WHERE o.order_date >= '2026-08-01'`):** **4 rows** — identical to Version 1; Ben Lim and Cara Yu are dropped (a 2-row loss compared to the true outer join) because their unmatched `o.order_date` is `NULL`, and `WHERE` rejects `NULL >= '2026-08-01'`.
- **Version 2 Fixed (`LEFT JOIN` with `AND o.order_date >= '2026-08-01'` in `ON`):** **6 rows** — keeps all 4 August order lines plus Ben Lim and Cara Yu with `NULL` values. (Alternatively, keeping `WHERE o.order_date >= '2026-08-01' OR o.order_id IS NULL` also preserves unmatched students.)

**Reflection question:**
Why does adding WHERE on the right-side table remove the NULL rows a LEFT JOIN just preserved, and where should that rule live instead?

The `WHERE` clause executes after the `LEFT JOIN` finishes building the combined result set, so any non-`NULL` comparison against a right-table column (like `o.order_date >= '2026-08-01'`) evaluates to `UNKNOWN` on `NULL`-padded rows and filters them out. That right-table filter should live inside the `LEFT JOIN`'s `ON` clause (`ON s.student_id = o.student_id AND o.order_date >= '2026-08-01'`) so it restricts which orders match without deleting unmatched students from the left table.

---

## Task 5 — Reflection

**Approach / explanation:**
I reflected on the practical distinction between `INNER JOIN` and `LEFT JOIN` across Tasks 1–4 and documented the silent-inner-join defect observed in Task 4 along with its symptom and fix, keeping the reflection strictly within the 150–200 word limit.

**Code / query used (if applicable):**
```sql
-- Broken: WHERE filters out NULL-padded rows from LEFT JOIN
LEFT JOIN orders AS o ON s.student_id = o.student_id
WHERE o.order_date >= '2026-08-01'

-- Fixed: date rule inside ON preserves unmatched students
LEFT JOIN orders AS o ON s.student_id = o.student_id AND o.order_date >= '2026-08-01'
```

**Evidence (screenshot filename, output, or file reference in this folder):**

Choosing between an inner join and a left join depends on whether a campus report should show only completed transactions or every member of a roster regardless of activity. For a completed canteen sales report like Task 3, an inner join is the right choice because management only needs students who actually bought items, keeping revenue totals and line items clean without empty rows. By contrast, when auditing student participation as in Task 2, a left join starting from the students table is required so non-buyers like Ben Lim and Cara Yu remain visible with null order values instead of vanishing from the list.

The mistake I observed during Task 4 was placing a date filter on the right-hand orders table inside the WHERE clause of a left join. Its immediate symptom was that the query returned only four rows instead of six, silently dropping Ben Lim and Cara Yu and behaving exactly like an inner join because comparing null dates fails the WHERE test. Moving the August date condition into the ON clause of the left join fixed the issue and restored all six rows with non-buyers intact.

**Reflection question:**
Which join would you choose for an "all students including non-buyers" roster versus a "completed sales only" report, and what single symptom would tell you that you picked the wrong one?

I would choose a `LEFT JOIN` (from `students` to `orders`) for an "all students including non-buyers" roster and an `INNER JOIN` for a "completed sales only" report. The single clearest symptom of picking the wrong join is the row count and `NULL` presence: missing non-buyers (fewer students than the roster count) reveals an `INNER JOIN` or broken `LEFT JOIN` was used by mistake, while unexpected `NULL` rows in order or item columns reveal a `LEFT JOIN` was used where a sales-only `INNER JOIN` was needed.

---

## Self-Check

- [x] All tasks committed with individual, meaningful commit messages
- [x] All files placed inside `week9/`
- [x] This file completed and renamed `answers.md`
- [x] Repository link pasted into Moodle (no files uploaded)
