# INFOMAN1 — Prelim Lab Exam (ToolShare Database)

**Name:** Red Cyrus Oloresisimo | **Student ID:** 2510818 | **Section:** BSIT-II
**Course:** INFOMAN1 — Relational Database Management | **Database:** `toolshare_prelim`
**Files:** [schema.sql](schema.sql) | [toolshare_sample_data.sql](toolshare_sample_data.sql) | [queries.sql](queries.sql) | [conceptual_erd.drawio](conceptual_erd.drawio) | [logical_erd.drawio](logical_erd.drawio) | [walkthrough_script.md](walkthrough_script.md)

---

## Part 1 — Conceptual ERD & Business Rules

ToolShare is a community tool-lending library that tracks storage locations, tools, members, safety certifications, tool certification requirements, member certification completions, and tool borrowing records.

### Core Entities Identified
1. **`storage_location`** (`location_code`, `description`) — physical shelf, pegboard, or cabinet where tools are stored.
2. **`tool`** (`tool_id`, `tool_name`, `category`, `purchase_date`) — individual lending inventory items.
3. **`member`** (`member_id`, `member_name`, `phone`, `join_date`) — registered ToolShare borrowers (`phone` is optional).
4. **`certification`** (`cert_id`, `cert_name`) — safety or handling certifications required for hazardous tools.

### Cardinality & Participation Rules

| Relationship | Entity End | Cardinality | Participation | Symbol | Rule |
|---|---|---|---|---|---|
| `storage_location` – `tool` | `storage_location` | One (`\|`) | Mandatory (`\|`) | `\|\|` | Every tool must be stored in exactly one storage location. |
| `storage_location` – `tool` | `tool` | Many (`<`) | Optional (`o`) | `o<` | A storage location may hold zero or many tools. |
| `tool` – `certification` | `tool` / `certification` | Many (`<`) | Optional (`o`) | `o<` : `o<` | M:N — a tool may require zero or many certifications; a certification may apply to zero or many tools. |
| `member` – `certification` | `member` / `certification` | Many (`<`) | Optional (`o`) | `o<` : `o<` | M:N — a member may earn zero or many certifications (recording `completion_date`); a certification may be earned by zero or many members. |
| `member` – `tool` | `member` / `tool` | Many (`<`) | Optional (`o`) | `o<` : `o<` | M:N — a member may borrow zero or many tools over time (recording `borrow_date` and optional `return_date`); a tool may be borrowed zero or many times. |

![ToolShare Conceptual ERD](conceptual_erd.png)

*Editable source:* [conceptual_erd.drawio](conceptual_erd.drawio)

---

## Part 2 — Logical ERD & Relational Schema Notation

### Resolving Many-to-Many Relationships
1. **`tool_requirement`** resolves the M:N relationship between `tool` and `certification` using a composite primary key `(tool_id, cert_id)` where both columns are also foreign keys (identifying relationships).
2. **`member_certification`** resolves the M:N relationship between `member` and `certification` using a composite primary key `(member_id, cert_id)` and holds the relationship attribute `completion_date`.
3. **`borrowing`** resolves the M:N relationship between `member` and `tool`. It uses a surrogate primary key `borrow_id` instead of `(member_id, tool_id)` so the same member can borrow the same tool more than once across different dates. `return_date` is nullable (`NULL` indicates the tool is currently on loan).

![ToolShare Logical ERD](logical_erd.png)

*Editable source:* [logical_erd.drawio](logical_erd.drawio)

### Relational Schema Notation

**storage_location**(<u>location_code</u>, description)

**member**(<u>member_id</u>, member_name, phone, join_date)

**certification**(<u>cert_id</u>, cert_name)

**tool**(<u>tool_id</u>, tool_name, category, purchase_date, location_code*)
*Note: location_code references storage_location(location_code)*

**tool_requirement**(<u>tool_id*</u>, <u>cert_id*</u>)
*Note: tool_id references tool(tool_id); cert_id references certification(cert_id). Composite PK = (tool_id, cert_id).*

**member_certification**(<u>member_id*</u>, <u>cert_id*</u>, completion_date)
*Note: member_id references member(member_id); cert_id references certification(cert_id). Composite PK = (member_id, cert_id).*

**borrowing**(<u>borrow_id</u>, member_id*, tool_id*, borrow_date, return_date)
*Note: member_id references member(member_id); tool_id references tool(tool_id). return_date is NULL while the tool is on loan.*

---

## Part 3 — MySQL DDL Implementation & Verification

The full DDL is in [schema.sql](schema.sql). Tables are created in parent-before-child dependency order (`storage_location`, `member`, `certification` → `tool` → `tool_requirement`, `member_certification`, `borrowing`) so all foreign key constraints are enforced without disabling `FOREIGN_KEY_CHECKS`. Sample data is then loaded from [toolshare_sample_data.sql](toolshare_sample_data.sql).

### Foreign Key Constraints Implemented

| Child Table | Constraint Name | Foreign Key Column | Parent Reference |
|---|---|---|---|
| `tool` | `fk_tool_location` | `location_code` | `storage_location(location_code)` |
| `tool_requirement` | `fk_tool_req_tool` | `tool_id` | `tool(tool_id)` |
| `tool_requirement` | `fk_tool_req_cert` | `cert_id` | `certification(cert_id)` |
| `member_certification` | `fk_member_cert_member` | `member_id` | `member(member_id)` |
| `member_certification` | `fk_member_cert_cert` | `cert_id` | `certification(cert_id)` |
| `borrowing` | `fk_borrowing_member` | `member_id` | `member(member_id)` |
| `borrowing` | `fk_borrowing_tool` | `tool_id` | `tool(tool_id)` |

### Seeded Row Counts (`toolshare_prelim`)
- `storage_location`: 3 rows
- `member`: 6 rows
- `tool`: 8 rows
- `certification`: 4 rows
- `tool_requirement`: 4 rows
- `member_certification`: 4 rows
- `borrowing`: 6 rows

---

## Part 4 — DQL Queries & Verified Results

All queries below are saved in [queries.sql](queries.sql) and verified against MySQL 9.7 (`toolshare_prelim`).

### Q1 — Tools in the `'Power Tools'` Category
```sql
SELECT tool_id, tool_name, category, location_code
FROM tool
WHERE category = 'Power Tools';
```
| `tool_id` | `tool_name` | `category` | `location_code` |
|---|---|---|---|
| 1 | Cordless Drill | Power Tools | A3 |
| 2 | Circular Saw | Power Tools | A3 |
| 3 | Angle Grinder | Power Tools | A3 |

### Q2 — Tools Purchased Before `2024-01-01`
```sql
SELECT tool_id, tool_name, category, purchase_date
FROM tool
WHERE purchase_date < '2024-01-01';
```
| `tool_id` | `tool_name` | `category` | `purchase_date` |
|---|---|---|---|
| 1 | Cordless Drill | Power Tools | 2023-05-10 |
| 2 | Circular Saw | Power Tools | 2023-08-22 |
| 4 | Garden Shovel | Garden | 2023-12-01 |

### Q3 — Members Who Joined After `2025-01-01`
```sql
SELECT member_id, member_name, join_date
FROM member
WHERE join_date > '2025-01-01';
```
| `member_id` | `member_name` | `join_date` |
|---|---|---|
| 2 | Jose Rizal | 2025-02-10 |
| 3 | Ana Reyes | 2025-06-01 |
| 5 | Liza Gomez | 2025-01-15 |
| 6 | Kevin Lim | 2025-08-05 |

### Q4 — Member Lookup for `'Maria Santos'`
```sql
SELECT member_id, member_name, phone, join_date
FROM member
WHERE member_name = 'Maria Santos';
```
| `member_id` | `member_name` | `phone` | `join_date` |
|---|---|---|---|
| 1 | Maria Santos | 09171234567 | 2024-03-15 |

### Q5 — Borrowing Records Currently on Loan (`return_date IS NULL`)
```sql
SELECT borrow_id, member_id, tool_id, borrow_date, return_date
FROM borrowing
WHERE return_date IS NULL;
```
| `borrow_id` | `member_id` | `tool_id` | `borrow_date` | `return_date` |
|---|---|---|---|---|
| 2 | 1 | 2 | 2025-09-12 | NULL |
| 3 | 2 | 7 | 2025-09-05 | NULL |

### Q6 — Certifications Completed in 2025 or Later
```sql
SELECT member_id, cert_id, completion_date
FROM member_certification
WHERE completion_date >= '2025-01-01';
```
| `member_id` | `cert_id` | `completion_date` |
|---|---|---|
| 2 | 2 | 2025-03-01 |
| 3 | 4 | 2025-06-15 |
| 5 | 3 | 2025-02-01 |

---

## Part 5 — Deliberate Mismatch Spanning Schema Design & Query Behavior

### 1. Baseline Working Query
With `member.phone` defined as `VARCHAR(20) NULL`, filtering for Philippine `'0917'` mobile numbers returns all **6 rows**:
```sql
SELECT member_id, member_name, phone
FROM member
WHERE phone LIKE '0917%';
```

### 2. Deliberate Schema Mistake & Unexpected Query Result
Changing `member.phone` to a numeric type (`BIGINT`) succeeds with **0 warnings** (`Query OK, 6 rows affected`), but re-running the exact same `SELECT` query suddenly returns **`Empty set` (0 rows)**:
```sql
ALTER TABLE member MODIFY phone BIGINT NULL;

SELECT member_id, member_name, phone
FROM member
WHERE phone LIKE '0917%';
-- Result: Empty set (0.004 sec)
```

### 3. Diagnosis
Running `DESCRIBE member;` reveals that `phone` is stored as `bigint` rather than `varchar(20)`. Running an unfiltered `SELECT member_id, member_name, phone FROM member;` shows that converting the column to a numeric integer **silently stripped the leading `'0'`** from every phone number (`09171234567` became `9171234567`), which is why `WHERE phone LIKE '0917%'` matched zero rows.

### 4. Correction & Verification
Restoring `phone` to `VARCHAR(20) NULL` and prepending the lost leading `'0'` repairs both the schema and the stored values:
```sql
ALTER TABLE member MODIFY phone VARCHAR(20) NULL;
UPDATE member
SET phone = CONCAT('0', phone)
WHERE phone IS NOT NULL AND phone NOT LIKE '0%';

DESCRIBE member;
SELECT member_id, member_name, phone
FROM member
WHERE phone LIKE '0917%';
-- Result: 6 rows in set (all '0917...' phone numbers restored)
```

---

## Part 6 — Video Walkthrough

- **Walkthrough Script:** [walkthrough_script.md](walkthrough_script.md)
- **Video Recording Link:** *(Add your unlisted YouTube / Google Drive video link here after recording.)*
