# INFOMAN1 — Week 7 Lab Answers

**Name:** Red Cyrus Oloresisimo | **Student ID:** 2510818 | **Section:** BSIT-II
**Lab:** Lab 7 — Performance Task Using SQL 3 (Functions, Aliases & Filtering) | **Database:** `university_db`
**Script:** [queries.sql](queries.sql)

---

## Task 1 — Complex Student Roster

**Approach / explanation:**
I queried the `students` table using `IN` to match students majoring in either `'Computer Science'` or `'Information Technology'`, `LIKE 'S%'` to match last names starting with the letter `S`, and `section <> 'Online'` to exclude online-only students. Combining these three predicates with `AND` ensures that only Face-to-Face and Hybrid CS/IT students whose surnames begin with `S` are returned. Running the query against `university_db` returned the 5 expected students (Sofia Santos, Samuel Santiago, Sarah Sy, Daniel Serrano, and Liza Soberano).

**Code / query used (if applicable):**
```sql
SELECT student_id, first_name, last_name, major, section
FROM students
WHERE major IN ('Computer Science', 'Information Technology')
  AND last_name LIKE 'S%'
  AND section <> 'Online';
```

**Evidence (screenshot filename, output, or file reference in this folder):**
`task1_output.png` (and [queries.sql](queries.sql))

![Task 1 — Complex Student Roster](task1_output.png)

```text
+------------+------------+-----------+------------------------+--------------+
| student_id | first_name | last_name | major                  | section      |
+------------+------------+-----------+------------------------+--------------+
|          1 | Sofia      | Santos    | Computer Science       | Face-to-Face |
|          2 | Samuel     | Santiago  | Information Technology | Hybrid       |
|          3 | Sarah      | Sy        | Computer Science       | Face-to-Face |
|          8 | Daniel     | Serrano   | Information Technology | Face-to-Face |
|         10 | Liza       | Soberano  | Computer Science       | Hybrid       |
+------------+------------+-----------+------------------------+--------------+
5 rows in set (0.006 sec)
```

**Reflection question:**
Why is it often better to use the `IN` operator rather than chaining multiple `OR` conditions when filtering by a specific list of values?

Using `IN` makes the query much cleaner, shorter, and easier to read and maintain because the column name is written only once instead of repeated for every value. It also prevents operator precedence mistakes when combined with `AND` conditions, since `IN` groups all allowed values naturally without requiring extra parentheses around a chain of `OR` expressions. Additionally, the MySQL optimizer can sort the `IN` list and perform a fast binary search or range scan on an indexed column, which scales much better than evaluating many separate `OR` predicates.

---

## Task 2 — Formatting Employee Data

**Approach / explanation:**
I selected from the `instructors` table and used `LEFT(first_name, 1)` to extract the first initial, `ROUND(salary)` to round each salary to the nearest whole dollar, and `CONCAT(...)` to assemble the formatted string in the pattern `"F. Last ($Salary)"`. I aliased the computed column as `` `Instructor Details` `` using backticks to support the space in the heading, and applied `LIMIT 5` to return the first five instructors. The first row produced `J. Smith ($55001)`, matching the required format.

**Code / query used (if applicable):**
```sql
SELECT CONCAT(LEFT(first_name, 1), '. ', last_name, ' ($', ROUND(salary), ')') AS `Instructor Details`
FROM instructors
LIMIT 5;
```

**Evidence (screenshot filename, output, or file reference in this folder):**
`task2_output.png` (and [queries.sql](queries.sql))

![Task 2 — Formatting Employee Data](task2_output.png)

```text
+---------------------+
| Instructor Details  |
+---------------------+
| J. Smith ($55001)   |
| M. Santos ($62500)  |
| R. Johnson ($49000) |
| A. Reyes ($71250)   |
| P. Cruz ($47001)    |
+---------------------+
5 rows in set (0.003 sec)
```

**Reflection question:**
How do string functions like `CONCAT` affect the performance of a query compared to retrieving raw columns and formatting them in the application layer (e.g., in Java or Python)?

Running `CONCAT` inside the `SELECT` list adds a small CPU cost on the database server for every returned row, which is negligible for small result sets or ad-hoc reporting, but can increase database CPU load under heavy concurrency because the database tier is harder to scale horizontally than application servers. When string functions are used inside a `WHERE` clause, the impact is much worse because wrapping a column in a function usually prevents MySQL from using an index on that column, forcing a full table scan. Retrieving raw columns and formatting them in the application layer keeps the database focused on fast data retrieval and lets the application handle locale-specific formatting, reuse, and caching more flexibly.

---

## Task 3 — Project Deadline Analysis

**Approach / explanation:**
I queried the `assignments` table and computed the number of days given for each task using `DATEDIFF(due_date, assigned_date)` with the alias `Days_To_Complete`. Because MySQL evaluates the `WHERE` clause before `SELECT` column aliases are available, I filtered directly with `WHERE DATEDIFF(due_date, assigned_date) > 14` to exclude assignments with 14 or fewer days, then sorted the remaining rows in descending order using `ORDER BY Days_To_Complete DESC`. This returned 4 assignments, starting with `Capstone Proposal` at 44 days down to `SQL Basics Worksheet` at 20 days.

**Code / query used (if applicable):**
```sql
SELECT assignment_name,
       DATEDIFF(due_date, assigned_date) AS Days_To_Complete
FROM assignments
WHERE DATEDIFF(due_date, assigned_date) > 14
ORDER BY Days_To_Complete DESC;
```

**Evidence (screenshot filename, output, or file reference in this folder):**
`task3_output.png` (and [queries.sql](queries.sql))

![Task 3 — Project Deadline Analysis](task3_output.png)

```text
+----------------------+------------------+
| assignment_name      | Days_To_Complete |
+----------------------+------------------+
| Capstone Proposal    |               44 |
| Midterm Lab Report   |               25 |
| Normalization Case   |               21 |
| SQL Basics Worksheet |               20 |
+----------------------+------------------+
4 rows in set (0.004 sec)
```

**Reflection question:**
Why is column aliasing particularly important when using mathematical or date functions in the `SELECT` clause?

Without an alias, MySQL uses the entire raw expression (such as `DATEDIFF(due_date, assigned_date)`) as the output column header, which makes query results cluttered and difficult to read. Giving the expression a clear alias like `Days_To_Complete` communicates the business meaning of the calculated value and gives application code, BI tools, and subsequent SQL clauses (`ORDER BY`, `GROUP BY`, `HAVING`) a clean, stable identifier to reference instead of repeating a long formula.

---

## Task 4 — Comprehensive Data Audit

**Approach / explanation:**
I audited the `courses` table to retrieve all advanced courses (`course_code LIKE '%ADV%'`) that either lack a description (`course_description IS NULL`) or carry between 4 and 6 credits (`credits BETWEEN 4 AND 6`). I wrapped the two `OR` conditions in parentheses before combining them with `AND course_code LIKE '%ADV%'`, then ordered the result alphabetically by `course_name`. The query returned the 6 matching advanced courses while properly excluding `CS-101` (which has a `NULL` description but is not an `ADV` course) and `MATH-101`.

**Code / query used (if applicable):**
```sql
SELECT course_code, course_name, credits, course_description
FROM courses
WHERE (course_description IS NULL OR credits BETWEEN 4 AND 6)
  AND course_code LIKE '%ADV%'
ORDER BY course_name ASC;
```

**Evidence (screenshot filename, output, or file reference in this folder):**
`task4_output.png` (and [queries.sql](queries.sql))

![Task 4 — Comprehensive Data Audit](task4_output.png)

```text
+-------------+----------------------------+---------+-----------------------------------------+
| course_code | course_name                | credits | course_description                      |
+-------------+----------------------------+---------+-----------------------------------------+
| CS-ADV305   | Advanced Algorithms        |       4 | In-depth study of algorithm design.     |
| CS-ADV400   | Advanced Capstone Project  |       6 | NULL                                    |
| CS-ADV101   | Advanced Database Systems  |       5 | NULL                                    |
| IT-ADV210   | Advanced Networking        |       3 | NULL                                    |
| ENG-ADV110  | Advanced Technical Writing |       2 | NULL                                    |
| IT-ADV150   | Advanced Web Development   |       6 | Full-stack development with frameworks. |
+-------------+----------------------------+---------+-----------------------------------------+
6 rows in set (0.005 sec)
```

**Reflection question:**
Explain how MySQL evaluates the expression `A OR B AND C`. How did you use parentheses (if you did) to ensure your query filtered the exact data requested in the instructions?

In MySQL, `AND` has higher operator precedence than `OR`, so `A OR B AND C` is automatically evaluated as `A OR (B AND C)`. Without parentheses in Task 4, MySQL would have evaluated `course_description IS NULL OR (credits BETWEEN 4 AND 6 AND course_code LIKE '%ADV%')`, which would wrongly return `CS-101` (`Introduction to Computing`) simply because its description is `NULL` even though its code does not contain `ADV`. By placing parentheses around `(course_description IS NULL OR credits BETWEEN 4 AND 6)`, I forced MySQL to evaluate the `OR` condition first and then require `AND course_code LIKE '%ADV%'` for every returned row.

---

## Self-Check

- [x] All tasks committed with individual, meaningful commit messages
- [x] All files placed inside `week7/`
- [x] This file completed and renamed `answers.md`
- [x] Repository link pasted into Moodle (no files uploaded)
