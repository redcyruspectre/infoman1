-- INFOMAN1 Week 10 Lab: Safe DML & Data Integrity Practical Test
-- Student: Red Cyrus Oloresisimo | ID: 2510818 | Section: BSIT-II

USE infoman1_bookstore;

-- Task 1: Safe INSERT with explicit columns and post-INSERT SELECT checks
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

-- Task 1 (Rejected INSERT test: wrong data type for DECIMAL price -> ERROR 1366)
-- INSERT INTO products (product_name, sku, price, stock_quantity, status)
-- VALUES ('Bad Price Item', 'BAD-001', 'eight-fifty', 10, 'Active');

-- Task 2a: Preview rows before UPDATE and DELETE
SELECT product_id, product_name, sku, price
FROM products
WHERE product_id = 6;

SELECT product_id, product_name, sku, price
FROM products
WHERE product_id = 5;

-- Task 2b: Execute UPDATE and DELETE using stable primary key identifiers
UPDATE products
SET price = 875.00
WHERE product_id = 6;

DELETE FROM products
WHERE product_id = 5;

-- Task 2c: Verify updated row and remaining table state
SELECT product_id, product_name, sku, price
FROM products
WHERE product_id = 6;

SELECT product_id, product_name, sku, price, stock_quantity, status
FROM products
ORDER BY product_id;

-- Task 3a: Self Join returning employee and manager names
SELECT e.employee_name AS employee,
       m.employee_name AS manager
FROM employees AS e
LEFT JOIN employees AS m
  ON e.manager_id = m.employee_id
ORDER BY e.employee_id;

-- Task 3b: Cross Join returning all color-size pairs
SELECT c.color_name, s.size_name
FROM colors AS c
CROSS JOIN sizes AS s
ORDER BY c.color_name, s.size_name;

-- Task 4a: Schema evolution (add contact_number to employees)
ALTER TABLE employees
ADD COLUMN contact_number VARCHAR(20);

DESCRIBE employees;

-- Task 4b (Rule 1): Enforce product_name NOT NULL
ALTER TABLE products
MODIFY COLUMN product_name VARCHAR(100) NOT NULL;

INSERT INTO products (product_name, sku, price, stock_quantity, status)
VALUES ('Highlighter', 'HL-001', 35.00, 60, 'Active');

-- Rejected test (ERROR 1048: Column 'product_name' cannot be null)
-- INSERT INTO products (product_name, sku, price, stock_quantity, status)
-- VALUES (NULL, 'HL-002', 35.00, 60, 'Active');

-- Task 4b (Rule 2): Enforce sku UNIQUE
ALTER TABLE products
ADD CONSTRAINT uq_products_sku UNIQUE (sku);

INSERT INTO products (product_name, sku, price, stock_quantity, status)
VALUES ('Marker', 'MK-001', 40.00, 45, 'Active');

-- Rejected test (ERROR 1062: Duplicate entry 'MK-001' for key 'products.uq_products_sku')
-- INSERT INTO products (product_name, sku, price, stock_quantity, status)
-- VALUES ('Marker Copy', 'MK-001', 42.00, 10, 'Active');

-- Task 4b (Rule 3): Enforce CHECK (price > 0)
ALTER TABLE products
ADD CONSTRAINT chk_products_price CHECK (price > 0);

INSERT INTO products (product_name, sku, price, stock_quantity, status)
VALUES ('Folder', 'FL-001', 18.50, 120, 'Active');

-- Rejected test (ERROR 3819: Check constraint 'chk_products_price' is violated.)
-- INSERT INTO products (product_name, sku, price, stock_quantity, status)
-- VALUES ('Broken Item', 'BRK-001', -5.00, 10, 'Active');

-- Final verification
DESCRIBE products;

SELECT product_id, product_name, sku, price, stock_quantity, status
FROM products
ORDER BY product_id;
