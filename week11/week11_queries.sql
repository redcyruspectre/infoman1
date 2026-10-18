-- INFOMAN1 Week 11 Lab: Database Normalization
-- Student: Red Cyrus Oloresisimo | ID: 2510818 | Section: BSIT-II

USE infoman1_normalization;

-- Task 1a: Update anomaly check (rows carrying department D01)
SELECT dept_id, department_name, COUNT(*) AS rows_carrying_dept
FROM student_enrollment
WHERE dept_id = 'D01'
GROUP BY dept_id, department_name;

-- Task 1b: Insert anomaly check (IT103 cannot exist without an enrollment row)
SELECT student_id, course_id, course_title, dept_id, department_name
FROM student_enrollment
WHERE course_id = 'IT103';

-- Task 1c: Delete anomaly check (only row holding IT102 course facts)
SELECT course_id, course_title, dept_id, department_name, COUNT(*) AS enrollment_rows
FROM student_enrollment
WHERE course_id = 'IT102'
GROUP BY course_id, course_title, dept_id, department_name;

-- Task 2: First Normal Form (1NF)
DROP TABLE IF EXISTS enrollment_1nf;

CREATE TABLE enrollment_1nf (
    student_id INT NOT NULL,
    student_name VARCHAR(100) NOT NULL,
    course_id VARCHAR(10) NOT NULL,
    course_title VARCHAR(100) NOT NULL,
    dept_id VARCHAR(10) NOT NULL,
    department_name VARCHAR(100) NOT NULL,
    grade DECIMAL(4,2),
    PRIMARY KEY (student_id, course_id)
);

INSERT INTO enrollment_1nf (
    student_id, student_name, course_id, course_title, dept_id, department_name, grade
)
SELECT student_id, student_name, course_id, course_title, dept_id, department_name, grade
FROM student_enrollment;

SELECT * FROM enrollment_1nf ORDER BY student_id, course_id;

-- Task 3: Second Normal Form (2NF)
DROP TABLE IF EXISTS enrollments;
DROP TABLE IF EXISTS enrollments_2nf;
DROP TABLE IF EXISTS courses;
DROP TABLE IF EXISTS courses_2nf;
DROP TABLE IF EXISTS departments;
DROP TABLE IF EXISTS students;

CREATE TABLE students (
    student_id INT PRIMARY KEY,
    student_name VARCHAR(100) NOT NULL
);

CREATE TABLE courses_2nf (
    course_id VARCHAR(10) PRIMARY KEY,
    course_title VARCHAR(100) NOT NULL,
    dept_id VARCHAR(10) NOT NULL,
    department_name VARCHAR(100) NOT NULL
);

CREATE TABLE enrollments_2nf (
    student_id INT NOT NULL,
    course_id VARCHAR(10) NOT NULL,
    grade DECIMAL(4,2),
    PRIMARY KEY (student_id, course_id),
    FOREIGN KEY (student_id) REFERENCES students(student_id),
    FOREIGN KEY (course_id) REFERENCES courses_2nf(course_id)
);

INSERT INTO students (student_id, student_name)
SELECT DISTINCT student_id, student_name
FROM enrollment_1nf;

INSERT INTO courses_2nf (course_id, course_title, dept_id, department_name)
SELECT DISTINCT course_id, course_title, dept_id, department_name
FROM enrollment_1nf;

INSERT INTO enrollments_2nf (student_id, course_id, grade)
SELECT student_id, course_id, grade
FROM enrollment_1nf;

-- Task 3: Reconstruct wide report from 2NF tables
SELECT s.student_id, s.student_name, c.course_id, c.course_title,
       c.dept_id, c.department_name, e.grade
FROM enrollments_2nf AS e
INNER JOIN students AS s ON e.student_id = s.student_id
INNER JOIN courses_2nf AS c ON e.course_id = c.course_id
ORDER BY s.student_id, c.course_id;

-- Task 4: Third Normal Form (3NF)
CREATE TABLE departments (
    dept_id VARCHAR(10) PRIMARY KEY,
    department_name VARCHAR(100) NOT NULL
);

CREATE TABLE courses (
    course_id VARCHAR(10) PRIMARY KEY,
    course_title VARCHAR(100) NOT NULL,
    dept_id VARCHAR(10) NOT NULL,
    FOREIGN KEY (dept_id) REFERENCES departments(dept_id)
);

CREATE TABLE enrollments (
    student_id INT NOT NULL,
    course_id VARCHAR(10) NOT NULL,
    grade DECIMAL(4,2),
    PRIMARY KEY (student_id, course_id),
    FOREIGN KEY (student_id) REFERENCES students(student_id),
    FOREIGN KEY (course_id) REFERENCES courses(course_id)
);

INSERT INTO departments (dept_id, department_name)
SELECT DISTINCT dept_id, department_name
FROM courses_2nf;

INSERT INTO courses (course_id, course_title, dept_id)
SELECT course_id, course_title, dept_id
FROM courses_2nf;

INSERT INTO enrollments (student_id, course_id, grade)
SELECT student_id, course_id, grade
FROM enrollments_2nf;

-- Task 4: Final four-table JOIN rebuilding complete report
SELECT s.student_name, c.course_title, d.department_name, e.grade
FROM enrollments AS e
INNER JOIN students AS s ON e.student_id = s.student_id
INNER JOIN courses AS c ON e.course_id = c.course_id
INNER JOIN departments AS d ON c.dept_id = d.dept_id
ORDER BY s.student_id, c.course_id;
