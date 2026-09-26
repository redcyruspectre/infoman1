# INFOMAN1 — Week 8 Lab Answers

Name: Red Cyrus Oloresisimo
Student ID: 2510818
GitHub repo: https://github.com/redcyruspectre/infoman1
Date submitted: September 26, 2026

**Dataset check:** `SELECT COUNT(*) FROM employee;` returned: **500** (loaded from [week08_seed.sql](week08_seed.sql) into `infoman1_week8`)

---

## Task 1 — Pattern Matching Basics

**Approach / explanation:**
I used the SQL `LIKE` operator with the `%` multi-character wildcard to find employees whose `last_name` ends with `ez` (`'%ez'`) and whose `first_name` starts with `Ma` (`'Ma%'`). To validate the fixed 5-character `emp_code` format, I used four single-character `_` wildcards (`'E____'`) to confirm all 500 rows match `E` followed by four characters. Finally, I placed `0` in the third position (`'E_0__'`) to isolate the 48 employees whose employee code has `0` as its third character.

**Code / query used (if applicable):**
```sql
-- Task 1.1: Last names ending in 'ez'
SELECT emp_id, first_name, last_name
FROM employee
WHERE last_name LIKE '%ez';

-- Task 1.2: First names starting with 'Ma'
SELECT emp_id, first_name, department
FROM employee
WHERE first_name LIKE 'Ma%';

-- Task 1.3a: Prove all 500 emp_code values are 5 characters starting with 'E'
SELECT COUNT(*) AS matching_codes
FROM employee
WHERE emp_code LIKE 'E____';

-- Task 1.3b: emp_code with '0' as the third character
SELECT emp_code, first_name, last_name
FROM employee
WHERE emp_code LIKE 'E_0__';
```

**Evidence (screenshot filename, output, or file reference in this folder):**
`task1_output.png`

![Task 1 — Pattern Matching](task1_output.png)

- **Task 1.1 (`last_name LIKE '%ez'`):** **161 rows** returned (e.g., `1 Mario Gutierrez`, `2 Rico Jimenez`, `16 Bianca Velasquez`, ..., `500 Jose Martinez`).
- **Task 1.2 (`first_name LIKE 'Ma%'`):** **112 rows** returned (e.g., `1 Mario Sales`, `3 Mavis Sales`, `5 Manuel Sales`, ..., `497 Mario Support`).
- **Task 1.3a (`emp_code LIKE 'E____'`):** **500 rows** matched (`matching_codes = 500`), confirming every employee code is exactly 5 characters starting with `E`.
- **Task 1.3b (`emp_code LIKE 'E_0__'`):** **48 rows** returned (e.g., `E9042 Isabel Cruz`, `E1041 John Navarro`, `E9032 Leo Tolentino`, ..., `E3019 Jose Martinez`).

**Reflection question:**
Why do we use the `%` wildcard instead of the `_` wildcard when searching for fields containing a specific keyword?

The `%` wildcard matches zero, one, or any number of characters, which allows a keyword to appear anywhere inside strings of varying lengths (for example, `'%Manager%'` matches both `'HR Manager'` and `'Sales Manager'`). In contrast, the `_` wildcard matches only one single character per underscore, so it can only match strings of a fixed, known character length and position rather than arbitrary-length text containing a keyword.

---

## Task 2 — Basic Aggregation

**Approach / explanation:**
I ran whole-table aggregate queries without `GROUP BY` to summarize the 500-row `employee` table: comparing `COUNT(*)` against `COUNT(commission)`, summing base monthly payroll with `SUM(salary)`, computing average salary alongside earliest and latest hire dates using `AVG(salary)`, `MIN(hire_date)`, and `MAX(hire_date)`, and computing total compensation using `SUM(salary + COALESCE(commission, 0))`. Applying `MIN` and `MAX` to `hire_date` directly identified the chronological span of hires (`2015-01-03` to `2026-09-14`).

**Code / query used (if applicable):**
```sql
-- Task 2.1: Total employees vs. employees earning commission
SELECT COUNT(*) AS total_employees,
       COUNT(commission) AS employees_with_commission
FROM employee;

-- Task 2.2: Total monthly payroll
SELECT SUM(salary) AS total_monthly_payroll
FROM employee;

-- Task 2.3: Average salary and earliest/latest hire dates
SELECT AVG(salary) AS avg_salary,
       MIN(hire_date) AS earliest_hire_date,
       MAX(hire_date) AS latest_hire_date
FROM employee;

-- Task 2.4: Total compensation treating NULL commission as 0
SELECT SUM(salary + COALESCE(commission, 0)) AS total_compensation
FROM employee;
```

**Evidence (screenshot filename, output, or file reference in this folder):**
`task2_output.png`

![Task 2 — Basic Aggregation & NULL Handling](task2_output.png)

```text
+-----------------+---------------------------+
| total_employees | employees_with_commission |
+-----------------+---------------------------+
|             500 |                       352 |
+-----------------+---------------------------+

+-----------------------+
| total_monthly_payroll |
+-----------------------+
|           33282250.00 |
+-----------------------+

+--------------+--------------------+------------------+
| avg_salary   | earliest_hire_date | latest_hire_date |
+--------------+--------------------+------------------+
| 66564.500000 | 2015-01-03         | 2026-09-14       |
+--------------+--------------------+------------------+

+--------------------+
| total_compensation |
+--------------------+
|        35387750.00 |
+--------------------+
```

**Explanation of the Task 2.1 gap and `COALESCE` in Task 2.4:**
`COUNT(*)` returned 500 while `COUNT(commission)` returned 352, leaving a gap of 148 employees (29.6%) whose `commission` column is `NULL` because their roles do not earn commission. In Task 2.4, `COALESCE(commission, 0)` was essential because SQL arithmetic with `NULL` evaluates to `NULL` (`salary + NULL = NULL`), which causes `SUM()` to skip those 148 rows entirely. Without `COALESCE`, `SUM(salary + commission)` would underreport total compensation at `26,045,300.00` instead of the true `35,387,750.00`.

**Reflection question:**
What is the difference between `COUNT(*)` and `COUNT(column_name)`?

`COUNT(*)` counts every row in the result set, including rows where some or all columns contain `NULL` values. `COUNT(column_name)` counts only the rows where that specific column is not `NULL`, silently skipping any row where the column value is `NULL`.

---

## Task 3 — Grouping Data

**Approach / explanation:**
I grouped the `employee` table by `department` to calculate per-department headcount (`COUNT(*)`), rounded average salary (`ROUND(AVG(salary), 2)`), and distinct job titles (`COUNT(DISTINCT job_title)`), confirming all five departments each contain 3 distinct titles. I then wrote a second query grouping by both `department` and `job_title` to break down headcount across all 15 department-and-title combinations.

**Code / query used (if applicable):**
```sql
-- Task 3.1: Per-department headcount, average salary, and distinct job titles
SELECT department,
       COUNT(*) AS headcount,
       ROUND(AVG(salary), 2) AS avg_salary,
       COUNT(DISTINCT job_title) AS distinct_job_titles
FROM employee
GROUP BY department
ORDER BY department;

-- Task 3.2: Multi-column grouping by department and job title
SELECT department, job_title, COUNT(*) AS headcount
FROM employee
GROUP BY department, job_title
ORDER BY department, job_title;
```

**Evidence (screenshot filename, output, or file reference in this folder):**
`task3_output.png`

![Task 3 — Grouping Data](task3_output.png)

```text
+-------------+-----------+------------+---------------------+
| department  | headcount | avg_salary | distinct_job_titles |
+-------------+-----------+------------+---------------------+
| Engineering |       125 |   75160.00 |                   3 |
| Finance     |        69 |   79513.04 |                   3 |
| HR          |        50 |   62610.00 |                   3 |
| Sales       |       144 |   71799.65 |                   3 |
| Support     |       112 |   44028.57 |                   3 |
+-------------+-----------+------------+---------------------+
5 rows in set (0.032 sec)

+-------------+----------------------+-----------+
| department  | job_title            | headcount |
+-------------+----------------------+-----------+
| Engineering | DevOps Engineer      |        42 |
| Engineering | QA Analyst           |        39 |
| Engineering | Software Engineer    |        44 |
| Finance     | Accountant           |        21 |
| Finance     | Finance Manager      |        24 |
| Finance     | Financial Analyst    |        24 |
| HR          | HR Manager           |        18 |
| HR          | HR Specialist        |        20 |
| HR          | Recruiter            |        12 |
| Sales       | Account Manager      |        50 |
| Sales       | Sales Manager        |        49 |
| Sales       | Sales Representative |        45 |
| Support     | Support Agent        |        40 |
| Support     | Support Lead         |        29 |
| Support     | Support Specialist   |        43 |
+-------------+----------------------+-----------+
15 rows in set (0.020 sec)
```

**Reflection question:**
Why is it generally invalid to include columns in the `SELECT` list that are not in the `GROUP BY` clause, unless they are inside an aggregate function?

When MySQL collapses multiple rows into one summary row per group, a non-grouped, non-aggregated column can hold many different values within that same group, making it ambiguous which single value should be displayed. Enforcing SQL's `ONLY_FULL_GROUP_BY` rule prevents arbitrary or non-deterministic results by requiring every selected column to either define the group (`GROUP BY`) or be reduced to a single value with an aggregate function like `MIN`, `MAX`, `AVG`, or `COUNT`.

---

## Task 4 — Advanced Filtering with HAVING

**Approach / explanation:**
After reviewing the Task 3.1 department averages (ranging from `44,028.57` in Support to `79,513.04` in Finance, with a company-wide average of `66,564.50`), I chose **`70000`** as my threshold because it cleanly separates the three above-average, higher-paying departments (Finance, Engineering, and Sales) from HR (`62,610.00`) and Support (`44,028.57`). For Task 4.2, I combined `WHERE status = 'Active'` to filter individual rows first, `GROUP BY department` to count active employees per department, and `HAVING COUNT(*) > 50` to retain the 4 departments exceeding 50 active employees (excluding HR with 40).

**Code / query used (if applicable):**
```sql
-- Task 4.1: Departments with average salary above 70,000
SELECT department, ROUND(AVG(salary), 2) AS avg_salary
FROM employee
GROUP BY department
HAVING AVG(salary) > 70000
ORDER BY avg_salary DESC;

-- Task 4.2: Departments with more than 50 Active employees
SELECT department, COUNT(*) AS active_headcount
FROM employee
WHERE status = 'Active'
GROUP BY department
HAVING COUNT(*) > 50
ORDER BY active_headcount DESC;
```

**Evidence (screenshot filename, output, or file reference in this folder):**
`task4_output.png`

![Task 4 — Advanced Filtering with HAVING](task4_output.png)

```text
+-------------+------------+
| department  | avg_salary |
+-------------+------------+
| Finance     |   79513.04 |
| Engineering |   75160.00 |
| Sales       |   71799.65 |
+-------------+------------+
3 rows in set (0.044 sec)

+-------------+------------------+
| department  | active_headcount |
+-------------+------------------+
| Sales       |              116 |
| Engineering |              104 |
| Support     |               99 |
| Finance     |               52 |
+-------------+------------------+
4 rows in set (0.019 sec)
```

**Why `HAVING` was required instead of `WHERE`:**
- **Task 4.1:** `HAVING` was required because `AVG(salary)` is computed per department only after `GROUP BY department` runs, whereas `WHERE` evaluates individual rows before grouping and cannot reference aggregate functions.
- **Task 4.2:** `WHERE status = 'Active'` filters out non-active rows before grouping, while `HAVING COUNT(*) > 50` was required to filter the resulting department groups based on each group's aggregated headcount.

**Reflection question:**
Why must we use the `HAVING` clause here instead of the `WHERE` clause to filter by the average value?

In SQL's logical execution order, `WHERE` runs before `GROUP BY` to filter individual table rows, so per-group aggregate values like `AVG(salary)` do not exist yet when `WHERE` is evaluated (and placing `AVG()` in `WHERE` raises an invalid use of group function error). `HAVING` runs after `GROUP BY` and aggregation, which is why aggregate-based group conditions must be placed in `HAVING`.

---

## Self-Check

- [x] All tasks committed with individual, meaningful commit messages
- [x] All files placed inside `week8/`
- [x] This file completed and renamed `answers.md`
- [x] Repository link pasted into Moodle (no files uploaded)
