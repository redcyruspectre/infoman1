-- INFOMAN1 Prelim Lab Exam: DQL Queries & Schema-to-Query Debugging
-- Student: Red Cyrus Oloresisimo | ID: 2510818 | Section: BSIT-II
-- Database: toolshare_prelim

USE toolshare_prelim;

-- Part A: SELECT Queries with WHERE Filtering

-- Q1. All tools in the 'Power Tools' category (expected: 3 rows)
SELECT tool_id, tool_name, category, location_code
FROM tool
WHERE category = 'Power Tools';

-- Q2. Tools purchased before 2024-01-01 (expected: 3 rows)
SELECT tool_id, tool_name, category, purchase_date
FROM tool
WHERE purchase_date < '2024-01-01';

-- Q3. Members who joined after 2025-01-01 (expected: 4 rows)
SELECT member_id, member_name, join_date
FROM member
WHERE join_date > '2025-01-01';

-- Q4. Exact member lookup for 'Maria Santos' (expected: 1 row)
SELECT member_id, member_name, phone, join_date
FROM member
WHERE member_name = 'Maria Santos';

-- Q5. Borrowing records currently on loan (return_date IS NULL; expected: 2 rows)
SELECT borrow_id, member_id, tool_id, borrow_date, return_date
FROM borrowing
WHERE return_date IS NULL;

-- Q6. Member certifications completed in 2025 or later (expected: 3 rows)
SELECT member_id, cert_id, completion_date
FROM member_certification
WHERE completion_date >= '2025-01-01';

-- Part B: Deliberate Mismatch Spanning Schema Design and Query Behavior

-- Step 1: Working baseline query before the schema mistake (returns all 6 members starting with '0917')
SELECT member_id, member_name, phone
FROM member
WHERE phone LIKE '0917%';

-- Step 2: Introduce deliberate schema mistake (change phone from VARCHAR(20) to BIGINT)
ALTER TABLE member MODIFY phone BIGINT NULL;

-- Step 3: Re-run the exact same query (unexpectedly returns 0 rows / Empty set)
SELECT member_id, member_name, phone
FROM member
WHERE phone LIKE '0917%';

-- Step 4: Diagnose via DESCRIBE and unfiltered SELECT
DESCRIBE member;
SELECT member_id, member_name, phone FROM member;

-- Step 5: Correct the schema back to VARCHAR(20) and restore the stripped leading zero
ALTER TABLE member MODIFY phone VARCHAR(20) NULL;
UPDATE member
SET phone = CONCAT('0', phone)
WHERE phone IS NOT NULL AND phone NOT LIKE '0%';

-- Step 6: Verify the fix (DESCRIBE shows varchar(20) and query returns all 6 rows again)
DESCRIBE member;
SELECT member_id, member_name, phone
FROM member
WHERE phone LIKE '0917%';
