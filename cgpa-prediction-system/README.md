# CGPA Prediction and Academic Planning System

A relational database system (MySQL) that tracks student grades, computes
CGPA using credit-weighted aggregation, and answers "what-if" planning
questions — like "what grade do I need going forward to hit a 9.0 CGPA?"
— using stored procedures rather than a full application layer.

## Why a pure-SQL project

The core value here is in the schema design and the query/procedure logic,
not a UI — this is meant to demonstrate relational modeling, aggregation
with joins, views, and stored procedures with control flow (conditionals,
error signaling). Everything runs directly against MySQL via the scripts in
`sql/`; no application code is required to see it work.

## Project structure

```
cgpa-prediction-system/
├── sql/
│   ├── 01_schema.sql            # Tables, constraints, indexes
│   ├── 02_sample_data.sql       # One student mid-degree, one just starting
│   ├── 03_views.sql             # semester_gpa, cumulative_cgpa, pending_courses
│   ├── 04_procedures.sql        # get_student_cgpa, get_semester_trend,
│   │                              record_grade, close_semester
│   └── 05_what_if_analysis.sql  # simulate_what_if_grade, required_gpa_for_target
├── scripts/
│   └── demo_queries.sql         # Runnable walkthrough of the whole system
└── docs/
    └── ER_diagram.md            # Schema diagram + design rationale
```

## How it's made

### 1. Schema (`01_schema.sql`)
Five tables: `students`, `courses`, `semesters`, `grades`, and a reference
`grade_scale`. The key design decision is that **`semesters` is its own
table** with a `status` (`completed` / `in_progress` / `planned`) rather
than just a semester-number column on `grades`. That status is what lets
the CGPA calculation cleanly separate "official, completed" grades from
in-progress or future courses — which is exactly the distinction the
what-if planning feature needs. See `docs/ER_diagram.md` for the full
diagram and reasoning.

`grades.grade_point` is nullable: a row exists for a course the moment it's
scheduled into a semester, and gets filled in once the course is actually
graded. This means "what's left to do" is just `WHERE grade_point IS NULL`
— no separate table to keep in sync.

### 2. Views (`03_views.sql`) — the CGPA math
CGPA is a **credit-weighted average**, not a plain average — a 4-credit
course affects your CGPA twice as much as a 2-credit course. That weighting
is expressed once, in SQL, and reused everywhere:

```sql
SUM(grade_point * credits) / SUM(credits)
```

- `semester_gpa` — per-semester GPA (any semester, any status).
- `cumulative_cgpa` — CGPA across **completed semesters only**. This is the
  "official" number a student would report — in-progress/partial grades
  don't leak into it.
- `pending_courses` — every course that's scheduled but not yet graded,
  across in-progress and planned semesters alike.

### 3. Stored procedures (`04_procedures.sql`)
Wrap common operations behind stable, named calls:
- `get_student_cgpa(student_id)` / `get_semester_trend(student_id)` — read
  access to the views above, parameterized per student.
- `record_grade(...)` — upserts a grade (`ON DUPLICATE KEY UPDATE`), so
  correcting a typo'd grade is the same call as entering it the first time.
- `close_semester(semester_id)` — marks a semester `completed`, but first
  checks every course in it has a grade. If not, it raises a real SQL error
  (`SIGNAL SQLSTATE '45000'`) rather than silently completing a semester
  with missing data, which would quietly corrupt every CGPA calculation
  downstream.

### 4. What-if analysis (`05_what_if_analysis.sql`) — the planning half
Two procedures answer the two questions a student actually has:

**`simulate_what_if_grade(student_id, hypothetical_grade_point)`**
"If I average grade X in everything I haven't finished yet, what would my
CGPA become?" Computed by algebraically extending the same weighted-average
formula with hypothetical future credits — no rows are written, it's a pure
read-only projection.

**`required_gpa_for_target(student_id, target_cgpa)`**
"What average grade do I need in my remaining courses to hit a target
CGPA?" This inverts the same equation to solve for the unknown grade point.
If the required value comes out above 10 (the maximum possible grade
point), the procedure explicitly reports the target as **not achievable**
rather than returning a misleading number — this is the actual interesting
output in the sample data: a student with a 9.0 target and only two
semesters completed can find out, before it's too late, that the target no
longer fits the credits remaining.

### 5. Sample data (`02_sample_data.sql`)
One student (Ananya Sharma) with 2 completed semesters, 1 in-progress
semester (one course graded, one still pending), and 1 fully planned future
semester — deliberately chosen so every view and procedure has something
real to compute against, including the "target unreachable" case above.

## Running it

```bash
mysql -u root -p < sql/01_schema.sql
mysql -u root -p < sql/02_sample_data.sql
mysql -u root -p < sql/03_views.sql
mysql -u root -p < sql/04_procedures.sql
mysql -u root -p < sql/05_what_if_analysis.sql

# then try the walkthrough:
mysql -u root -p cgpa_planning < scripts/demo_queries.sql
```

Or paste each file's contents into MySQL Workbench / any MySQL client in
order (01 → 05), then run the queries in `scripts/demo_queries.sql`
one at a time to see each feature.

## Possible extensions

- A small Flask/FastAPI layer exposing these procedures as a REST API.
- Per-course grade distribution analytics (which courses drag CGPA down).
- Multi-target planning: "get to 8.5 by graduation AND at least a B in every
  core course."

## License

MIT
