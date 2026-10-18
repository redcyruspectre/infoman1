# INFOMAN1 — Week 11 Lab Answers

Name: Red Cyrus Oloresisimo
Student ID: 2510818
GitHub repo: https://github.com/redcyruspectre/infoman1
Date submitted: October 18, 2026

**Database:** `infoman1_normalization` ([week11_seed.sql](week11_seed.sql)) | **Queries:** [week11_queries.sql](week11_queries.sql)

---

## Task 1 — Diagnose the Anomalies

**Approach / explanation:**
I ran read-only `SELECT` diagnostic queries against the denormalized `student_enrollment` table to inspect update, insert, and delete anomalies without altering the seed data. The queries confirmed that `D01` (`Computing Studies`) is duplicated across all 3 rows, that un-enrolled course `IT103` has no home without inventing placeholder student data, and that `IT102` (`Web Development`) exists on only 1 row (Ana Cruz's enrollment).

**Code / query used (if applicable):**
```sql
-- Task 1a: Update anomaly check
SELECT dept_id, department_name, COUNT(*) AS rows_carrying_dept
FROM student_enrollment
WHERE dept_id = 'D01'
GROUP BY dept_id, department_name;

-- Task 1b: Insert anomaly check
SELECT student_id, course_id, course_title, dept_id, department_name
FROM student_enrollment
WHERE course_id = 'IT103';

-- Task 1c: Delete anomaly check
SELECT course_id, course_title, dept_id, department_name, COUNT(*) AS enrollment_rows
FROM student_enrollment
WHERE course_id = 'IT102'
GROUP BY course_id, course_title, dept_id, department_name;
```

**Evidence (screenshot filename, output, or file reference in this folder):**
`task1_output.png` (and [week11_queries.sql](week11_queries.sql))

![Task 1 — Diagnose the Anomalies](task1_output.png)

- **(a) Update anomaly:** All **3 rows** carry `D01` (`Computing Studies`), so renaming the department must update every matching enrollment row—structural cause: department facts are duplicated inside enrollment rows instead of stored once in a dedicated `departments` table.
- **(b) Insert anomaly:** Querying `IT103` returns an empty set, and storing `IT103` (`Intro to Networks`, `D01`) with no enrolled student forces inventing `NULL` or fake placeholders for `student_id`, `student_name`, `enrolled_courses`, and `grade` (which fails outright once a primary key requires `student_id NOT NULL`)—structural cause: course facts are bundled into the same table as student enrollments rather than separated into an independent `courses` table.
- **(c) Delete anomaly:** `IT102` (`Web Development`, `D01`) appears in only **1 row** (Ana Cruz's enrollment), so deleting Ana's row permanently erases the course title and department link for `IT102`—structural cause: a course's sole record is coupled to an enrollment row, so deleting the enrollment destroys the course entity itself.

**Reflection question:**
Which of the three anomalies surprised you most in the seed table, and what single structural fact causes all three?

The delete anomaly is the most surprising because simply dropping a single student's enrollment in `IT102` silently erases the existence of the `Web Development` course from the database. All three anomalies stem from the exact same structural flaw: cramming multiple distinct entities (students, courses, departments, and enrollments) into a single wide table instead of giving each entity its own table keyed by its own identifier.

---

## Task 2 — Reach First Normal Form

**Approach / explanation:**
I created `enrollment_1nf` by dropping the multi-valued `enrolled_courses` column (`'IT101, IT102'`), storing one atomic value per cell with one row per student-course enrollment, and enforcing a dependable composite `PRIMARY KEY (student_id, course_id)`. After loading the 3 rows from `student_enrollment`, `SELECT * FROM enrollment_1nf` confirmed every cell now holds a single atomic value.

**Code / query used (if applicable):**
```sql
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
```

**Evidence (screenshot filename, output, or file reference in this folder):**
`task2_output.png` (and [week11_queries.sql](week11_queries.sql))

![Task 2 — First Normal Form (1NF)](task2_output.png)

**Leftover redundancy left for Tasks 3–4:** Even in 1NF, `student_name` (`Ana Cruz`) still repeats across every course she enrolls in, `course_title` (`Database Systems`) still repeats across every student taking `IT101`, and `department_name` (`Computing Studies`) still repeats across every row linked to `D01`.

**Reflection question:**
Why does splitting the multi-valued cell still leave student names repeating, and which normal form removes that next?

Splitting multi-valued lists into atomic rows satisfies 1NF, but because one student can take multiple courses, each `(student_id, course_id)` row still carries that student's `student_name` (a partial dependency on `student_id` alone). **Second Normal Form (2NF)** removes this repetition next by moving attributes that depend on only part of the composite key into their own tables (`students` and `courses_2nf`).

---

## Task 3 — Reach Second Normal Form

**Approach / explanation:**
From the composite key `(student_id, course_id)` of `enrollment_1nf`, I identified the partial dependencies (`student_id -> student_name` and `course_id -> course_title, dept_id, department_name`) and the full-key dependency (`(student_id, course_id) -> grade`). I split the table into `students(student_id, student_name)`, `courses_2nf(course_id, course_title, dept_id, department_name)`, and `enrollments_2nf(student_id, course_id, grade)` with foreign keys back to both parent tables, then proved lossless reconstruction with a three-table `INNER JOIN`.

**Functional dependencies observed in `enrollment_1nf`:**
- **Composite key:** `(student_id, course_id)`
- `student_id -> student_name` *(partial dependency)*
- `course_id -> course_title, dept_id, department_name` *(partial dependency, containing transitive `dept_id -> department_name`)*
- `(student_id, course_id) -> grade` *(full functional dependency on the entire composite key)*

**Code / query used (if applicable):**
```sql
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

-- Reconstruct wide report
SELECT s.student_id, s.student_name, c.course_id, c.course_title,
       c.dept_id, c.department_name, e.grade
FROM enrollments_2nf AS e
INNER JOIN students AS s ON e.student_id = s.student_id
INNER JOIN courses_2nf AS c ON e.course_id = c.course_id
ORDER BY s.student_id, c.course_id;
```

**Evidence (screenshot filename, output, or file reference in this folder):**
`task3_output.png` (and [week11_queries.sql](week11_queries.sql))

![Task 3 — Second Normal Form (2NF)](task3_output.png)

**Why `grade` stays with the full key:** `grade` must remain in `enrollments_2nf` with the full composite key `(student_id, course_id)` because neither the student alone nor the course alone determines a grade—only the specific pairing of a student taking a particular course does.

**Reflection question:**
How do you tell that student name depends on part of the key while grade depends on the whole key?

You test each column against each half of the composite key: knowing `student_id = 101` alone always determines `Ana Cruz` regardless of `course_id` (partial dependency), whereas knowing `student_id = 101` alone gives two different grades (`1.50` and `1.25`) and knowing `course_id = 'IT101'` alone gives two different grades (`1.50` and `1.75`), proving `grade` requires both keys together.

---

## Task 4 — Reach Third Normal Form

**Approach / explanation:**
In `courses_2nf`, I identified the transitive dependency `course_id -> dept_id -> department_name`, where the non-key attribute `department_name` depends on another non-key attribute `dept_id`. I extracted `departments(dept_id, department_name)`, reduced `courses` to `(course_id, course_title, dept_id)` with a foreign key to `departments(dept_id)`, created `enrollments(student_id, course_id, grade)` linking `students` and `courses`, and verified lossless reconstruction via a four-table `INNER JOIN`.

**Code / query used (if applicable):**
```sql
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

-- Final four-table JOIN rebuilding complete report
SELECT s.student_name, c.course_title, d.department_name, e.grade
FROM enrollments AS e
INNER JOIN students AS s ON e.student_id = s.student_id
INNER JOIN courses AS c ON e.course_id = c.course_id
INNER JOIN departments AS d ON c.dept_id = d.dept_id
ORDER BY s.student_id, c.course_id;
```

**Evidence (screenshot filename, output, or file reference in this folder):**
`task4_output.png` (and [week11_queries.sql](week11_queries.sql))

![Task 4 — Third Normal Form (3NF) & Four-Table Join](task4_output.png)

### Normalization Decision Path Verdicts (Final Schema)

| Final Table | Primary Key | Multi-Valued Cells? (1NF) | Partial Dependencies? (2NF) | Transitive Dependencies? (3NF) | Verdict |
|---|---|---|---|---|---|
| `students` | `student_id` | No (all cells atomic) | No (single-column PK) | No (`student_name` depends directly on `student_id`) | **In 3NF** |
| `departments` | `dept_id` | No (all cells atomic) | No (single-column PK) | No (`department_name` depends directly on `dept_id`) | **In 3NF** |
| `courses` | `course_id` | No (all cells atomic) | No (single-column PK) | No (`course_title` and FK `dept_id` depend directly on `course_id`) | **In 3NF** |
| `enrollments` | `(student_id, course_id)` | No (all cells atomic) | No (`grade` depends on full key) | No (only non-key column is `grade`) | **In 3NF** |

**Reflection question:**
What makes the department name indirectly dependent, and how does the final four-table join prove nothing was lost?

`department_name` is indirectly (transitively) dependent on `course_id` because `course_id` determines `dept_id`, and `dept_id`—a non-key attribute in `courses_2nf`—determines `department_name`. Running the final four-table `INNER JOIN` returns the exact 3 original enrollment records (`Ana Cruz` in `Database Systems` `1.50` and `Web Development` `1.25`, `Ben Lim` in `Database Systems` `1.75`, all under `Computing Studies`) with zero extra or missing rows, proving the decomposition is lossless.

---

## Task 5 — Reflection

**Approach / explanation:**
I reflected on when to enforce 3NF versus deliberate denormalization in a campus enrollment system and documented the foreign-key redundancy misconception from Task 4 along with its symptom and fix, verified strictly within the 150–200 word limit.

**Code / query used (if applicable):**
```sql
-- Preserving the dept_id foreign key in courses enables the lossless 3NF join:
CREATE TABLE courses (
    course_id VARCHAR(10) PRIMARY KEY,
    course_title VARCHAR(100) NOT NULL,
    dept_id VARCHAR(10) NOT NULL,
    FOREIGN KEY (dept_id) REFERENCES departments(dept_id)
);
```

**Evidence (screenshot filename, output, or file reference in this folder):**

Normalizing a campus enrollment schema to third normal form is the right default for transactional tables where records are frequently inserted, updated, and deleted. In Tasks 3 and 4, separating students, courses, departments, and enrollments eliminated the anomalies from Task 1 so a department rename touches one row in departments, a new course like IT103 can be added before anyone enrolls, and dropping an enrollment never erases course facts. Deliberate denormalization makes sense only for read-heavy reporting snapshots or archival transcripts where historical course titles or department names at the time of enrollment must stay frozen and fast to query without joining four tables every time.

One mistake I observed while designing the Task 4 split was initially treating the repeated dept_id column inside courses as unwanted redundancy and considering removing it. The symptom of dropping that foreign key would be losing the link between courses and departments so the four-table join could no longer match each course to Computing Studies. Keeping dept_id as a foreign key in courses preserved the relationship while storing department_name in one place.

**Reflection question:**
When would you keep some denormalized repetition on purpose, and what single symptom tells you a split dropped a key?

You keep denormalized repetition on purpose for immutable historical snapshots (like official printed transcripts or archived invoices) or pre-aggregated analytics tables where fast reads outweigh write anomalies. The single clearest symptom that a split dropped a key is an impossible or broken reconstruction join—either you have no shared key column left to write a valid `ON` clause, or joining the split tables produces a Cartesian product (too many rows) or drops rows entirely.

---

## Self-Check

- [x] All tasks committed with individual, meaningful commit messages
- [x] All files placed inside `week11/`
- [x] This file completed and renamed `answers.md`
- [x] Repository link pasted into Moodle (no files uploaded)
