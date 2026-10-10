# INFOMAN1 — Week 10 Lab Answers

Name: Red Cyrus Oloresisimo
Student ID: 2510818
GitHub repo: https://github.com/redcyruspectre/infoman1
Date submitted: October 10, 2026

**Database:** `infoman1_bookstore` ([week10_seed.sql](week10_seed.sql)) | **Queries:** [week10_queries.sql](week10_queries.sql)

---

## Task 1 — Safe INSERT

**Approach / explanation:**
I inserted both new products (`Scientific Calculator` with SKU `CALC-SCI-001` at `850.00`, stock `20`, and `Compass` with SKU `CMP-001` at `120.00`, stock `50`) into `products` while listing every target column explicitly and letting `product_id` auto-increment (`6` and `7`). After each `INSERT`, I ran a targeted `SELECT` query to confirm the exact stored values. I then tested an invalid insert passing the string `'eight-fifty'` to the `DECIMAL(10,2)` `price` column, which MySQL rejected immediately with `ERROR 1366 (HY000)` because non-numeric text cannot be stored in a `DECIMAL` column under strict mode.

**Code / query used (if applicable):**
```sql
INSERT INTO products (product_name, sku, price, stock_quantity, status)
VALUES ('Scientific Calculator', 'CALC-SCI-001', 850.00, 20, 'Active');

SELECT product_id, product_name, sku, price, stock_quantity, status
FROM products
WHERE sku = 'CALC-SCI-001';

INSERT INTO products (product_name, sku, price, stock_quantity, status)
VALUES ('Compass', 'CMP-001', 120.00, 50, 'Active');

SELECT product_id, product_name, sku, price, stock_quantity, status
FROM products
WHERE sku = 'CMP-001';

-- Rejected insert (wrong data type for DECIMAL price -> ERROR 1366)
INSERT INTO products (product_name, sku, price, stock_quantity, status)
VALUES ('Bad Price Item', 'BAD-001', 'eight-fifty', 10, 'Active');
```

**Evidence (screenshot filename, output, or file reference in this folder):**
`task1_output.png` (and [week10_queries.sql](week10_queries.sql))

![Task 1 — Safe INSERT](task1_output.png)

- `Scientific Calculator` inserted as `product_id = 6` (`CALC-SCI-001`, `850.00`, `20`, `Active`).
- `Compass` inserted as `product_id = 7` (`CMP-001`, `120.00`, `50`, `Active`).
- Rejected insert (`'eight-fifty'` for `price`) failed with `ERROR 1366 (HY000): Incorrect decimal value: 'eight-fifty' for column 'price' at row 1` because strict mode blocks incompatible data types instead of silently converting them to `0.00`.

**Reflection question:**
Why does listing target columns explicitly make an INSERT safer, and what fills in for columns you omit?

Listing target columns explicitly binds every value to its exact intended column name, preventing silent column misalignment or broken statements if columns are later reordered or new columns are added via `ALTER TABLE`. For omitted columns, MySQL fills in the next `AUTO_INCREMENT` value (for auto-increment keys), the column's defined `DEFAULT` value, or `NULL` if nullable (or rejects the insert with an error if the omitted column is `NOT NULL` with no default).

---

## Task 2 — UPDATE & DELETE Without Collateral Damage

**Approach / explanation:**
I followed strict preview-execute-verify discipline for both data modifications using the stable primary key `product_id`. First, I previewed `product_id = 6` (`Scientific Calculator`, `850.00`) and `product_id = 5` (`Eraser`, `10.00`) with `SELECT` to verify each `WHERE` clause matched exactly one intended row. Next, I executed `UPDATE products SET price = 875.00 WHERE product_id = 6;` and `DELETE FROM products WHERE product_id = 5;`, then verified with `SELECT` that the calculator price changed to `875.00` and `Eraser` was cleanly removed, leaving 6 products.

**Code / query used (if applicable):**
```sql
-- Preview (a)
SELECT product_id, product_name, sku, price FROM products WHERE product_id = 6;
SELECT product_id, product_name, sku, price FROM products WHERE product_id = 5;

-- Execute (b)
UPDATE products SET price = 875.00 WHERE product_id = 6;
DELETE FROM products WHERE product_id = 5;

-- Verify (c)
SELECT product_id, product_name, sku, price FROM products WHERE product_id = 6;
SELECT product_id, product_name, sku, price, stock_quantity, status
FROM products
ORDER BY product_id;
```

**Evidence (screenshot filename, output, or file reference in this folder):**
`task2a_output.png`, `task2b_output.png`, `task2c_output.png` (and [week10_queries.sql](week10_queries.sql))

![Task 2a — Preview Before DML](task2a_output.png)

![Task 2b — Execute UPDATE and DELETE](task2b_output.png)

![Task 2c — Verify After DML](task2c_output.png)

**Consequence without `WHERE`:** Without `WHERE product_id = 6`, the `UPDATE` would have overwritten the `price` of **every single product** in the `products` table to `875.00`. Without `WHERE product_id = 5`, `DELETE FROM products` would have attempted to wipe **every row** in `products` (failing on referenced products 1–2 due to the foreign key on `sales`, or deleting the entire catalog if no referencing sales existed).

**Reflection question:**
What would your UPDATE and DELETE have done without their WHERE clauses, and why is a stable identifier safer than a name?

Without `WHERE`, `UPDATE` would have set every product's price to `875.00` and `DELETE` would have attempted to erase every row in `products`. Targeting a stable primary key like `product_id` (or unique `sku`) is safer than targeting `product_name` because primary keys uniquely identify exactly one row and never change, whereas product names can be duplicated, misspelled, or updated over time, risking unintended multi-row edits or deletions.

---

## Task 3 — Self Join & Cross Join

**Approach / explanation:**
For Task 3(a), I joined `employees` to itself using two distinct aliases (`e` for employees and `m` for managers) via `LEFT JOIN employees AS m ON e.manager_id = m.employee_id`, returning all 3 employees with Carlo Reyes and Dana Cruz mapped to Lea Ramos and Lea Ramos showing `NULL` as her manager. For Task 3(b), I joined `colors` (`c`) and `sizes` (`s`) with an explicit `CROSS JOIN`, generating all 9 (`3 × 3`) color-size combinations.

**Code / query used (if applicable):**
```sql
-- Task 3a: Self Join
SELECT e.employee_name AS employee,
       m.employee_name AS manager
FROM employees AS e
LEFT JOIN employees AS m
  ON e.manager_id = m.employee_id
ORDER BY e.employee_id;

-- Task 3b: Cross Join
SELECT c.color_name, s.size_name
FROM colors AS c
CROSS JOIN sizes AS s
ORDER BY c.color_name, s.size_name;
```

**Evidence (screenshot filename, output, or file reference in this folder):**
`task3_output.png` (and [week10_queries.sql](week10_queries.sql))

![Task 3 — Self Join & Cross Join](task3_output.png)

- **Self Join (3 rows):** `LEFT JOIN` keeps Lea Ramos in the result even though her `manager_id` is `NULL` (she is the top-level manager), whereas an `INNER JOIN` would have dropped her completely.
- **Cross Join (9 rows = 3 colors × 3 sizes):** A genuine business use is generating a full SKU/variant matrix for campus bookstore merchandise (such as notebooks, hoodies, or ID lanyards offered in every color-size combination), and it must always be written deliberately with `CROSS JOIN` rather than accidentally omitting an `ON` clause on a transactional join, which silently multiplies rows and inflates counts and revenue totals.

**Reflection question:**
Why does the self join need two aliases and a LEFT JOIN, and when is a CROSS JOIN the deliberate choice rather than a missing ON?

A self join needs two distinct aliases (`e` and `m`) so MySQL can treat the single `employees` table as two separate references (the subordinate row and the manager row) without ambiguous column errors, and it needs a `LEFT JOIN` so top-level employees whose `manager_id` is `NULL` (like Lea Ramos) are preserved instead of dropped. A `CROSS JOIN` is the deliberate choice when you genuinely need the Cartesian product of independent reference lists—such as generating all color-by-size product variants or calendar-by-shift schedules—rather than an accidental missing `ON` between related entities.

---

## Task 4 — Constraints & Table Evolution

**Approach / explanation:**
First, I evolved the `employees` table by adding `contact_number VARCHAR(20)` using `ALTER TABLE employees ADD COLUMN contact_number VARCHAR(20);` and verified the updated structure with `DESCRIBE employees;`. Next, I enforced all three bookstore integrity rules on `products` via `ALTER TABLE`: `product_name NOT NULL` using `MODIFY COLUMN`, `sku UNIQUE` (`uq_products_sku`), and `CHECK (price > 0)` (`chk_products_price`). After adding each constraint, I ran one valid `INSERT` that succeeded (`Highlighter`, `Marker`, `Folder`) and one invalid `INSERT` that MySQL actively rejected (`ERROR 1048`, `ERROR 1062`, and `ERROR 3819`).

**Code / query used (if applicable):**
```sql
-- Task 4a: Schema evolution
ALTER TABLE employees ADD COLUMN contact_number VARCHAR(20);
DESCRIBE employees;

-- Task 4b Rule 1: NOT NULL
ALTER TABLE products MODIFY COLUMN product_name VARCHAR(100) NOT NULL;
INSERT INTO products (product_name, sku, price, stock_quantity, status)
VALUES ('Highlighter', 'HL-001', 35.00, 60, 'Active'); -- passes
INSERT INTO products (product_name, sku, price, stock_quantity, status)
VALUES (NULL, 'HL-002', 35.00, 60, 'Active'); -- rejected (ERROR 1048)

-- Task 4b Rule 2: UNIQUE
ALTER TABLE products ADD CONSTRAINT uq_products_sku UNIQUE (sku);
INSERT INTO products (product_name, sku, price, stock_quantity, status)
VALUES ('Marker', 'MK-001', 40.00, 45, 'Active'); -- passes
INSERT INTO products (product_name, sku, price, stock_quantity, status)
VALUES ('Marker Copy', 'MK-001', 42.00, 10, 'Active'); -- rejected (ERROR 1062)

-- Task 4b Rule 3: CHECK (price > 0)
ALTER TABLE products ADD CONSTRAINT chk_products_price CHECK (price > 0);
INSERT INTO products (product_name, sku, price, stock_quantity, status)
VALUES ('Folder', 'FL-001', 18.50, 120, 'Active'); -- passes
INSERT INTO products (product_name, sku, price, stock_quantity, status)
VALUES ('Broken Item', 'BRK-001', -5.00, 10, 'Active'); -- rejected (ERROR 3819)
```

**Evidence (screenshot filename, output, or file reference in this folder):**
[task4_output.txt](task4_output.txt) (and [week10_queries.sql](week10_queries.sql))

- **Rule 1 (`product_name NOT NULL`):** Valid insert (`Highlighter`) succeeded; `NULL` insert rejected with `ERROR 1048 (23000): Column 'product_name' cannot be null`.
- **Rule 2 (`sku UNIQUE`):** Valid insert (`Marker`, `MK-001`) succeeded; duplicate SKU insert rejected with `ERROR 1062 (23000): Duplicate entry 'MK-001' for key 'products.uq_products_sku'`.
- **Rule 3 (`CHECK (price > 0)`):** Valid insert (`Folder`, `18.50`) succeeded; negative price insert (`-5.00`) rejected with `ERROR 3819 (HY000): Check constraint 'chk_products_price' is violated.`.
- **MySQL syntax caveat & testing note:** In MySQL, enforcing `NOT NULL` requires `MODIFY COLUMN` with the full data type (`VARCHAR(100) NOT NULL`), because MySQL does not support `ADD NOT NULL` syntax. In addition, `CHECK` constraints were parsed but ignored in MySQL versions before 8.0.16; running the negative-price test on MySQL 9.7 confirmed real enforcement via `ERROR 3819`.

**Reflection question:**
Why do constraints block future bad writes without repairing old bad rows, and what must you do before adding NOT NULL?

Constraints are validation rules rather than data-cleaning tools—the database cannot guess what missing name, corrected price, or unique SKU should replace an already-corrupted value, so adding a constraint against dirty data fails instead of altering existing records. Before adding `NOT NULL`, you must audit the column with `SELECT ... WHERE col IS NULL` and repair every existing `NULL` row (via `UPDATE` to a valid value or removing invalid test rows) so the `ALTER TABLE ... MODIFY COLUMN ... NOT NULL` statement can succeed cleanly.

---

## Task 5 — Reflection

**Approach / explanation:**
I contrasted application-level checks against database-level constraints using the Task 4 bookstore schema rules and documented a real MySQL `ALTER TABLE` syntax error along with its symptom and fix, verified strictly within the 150–200 word range.

**Code / query used (if applicable):**
```sql
-- Rejected syntax:
-- ALTER TABLE products ADD NOT NULL (product_name);

-- Valid MySQL syntax:
ALTER TABLE products MODIFY COLUMN product_name VARCHAR(100) NOT NULL;
```

**Evidence (screenshot filename, output, or file reference in this folder):**

Application-level validation and database-level constraints serve different roles in a campus bookstore system. I rely on application forms for fast user feedback, such as highlighting an empty product name field or formatting a peso amount before submission. However, business rules that protect core data integrity must always live in the database itself. In Task 4, adding NOT NULL on product_name, UNIQUE on sku, and a CHECK constraint requiring prices above zero guarantees that no import script, admin terminal, or buggy web endpoint can ever store a negative price or duplicate barcode.

One mistake I observed while practicing Task 4 was trying to enforce NOT NULL with ALTER TABLE products ADD NOT NULL instead of using MODIFY COLUMN with the full column type. The symptom was an immediate syntax error from MySQL rejecting the statement before changing the table. Checking the column definition and rewriting the statement as ALTER TABLE products MODIFY COLUMN product_name VARCHAR(100) NOT NULL resolved the syntax error and allowed the follow-up NULL insert test to fail properly with error 1048.

**Reflection question:**
When would you trust the application form versus the database constraint to enforce a rule, and what single symptom would tell you the wrong layer was trusted?

I trust the application form for user-experience checks (instant inline messages, input masks, and guiding users before a round trip), and I trust database constraints as the final source of truth for mandatory integrity rules (`NOT NULL`, `UNIQUE`, `CHECK`, `FOREIGN KEY`). The single clearest symptom that the wrong layer was trusted is bad data appearing inside the table—such as duplicate SKUs, negative prices, or `NULL` product names written via a bulk import, CLI session, or second app screen that bypassed the form.

---

## Self-Check

- [x] All tasks committed with individual, meaningful commit messages
- [x] All files placed inside `week10/`
- [x] This file completed and renamed `answers.md`
- [x] Repository link pasted into Moodle (no files uploaded)
