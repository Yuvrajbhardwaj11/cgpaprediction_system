# Entity-Relationship Diagram

```mermaid
erDiagram
    STUDENTS ||--o{ SEMESTERS : has
    STUDENTS ||--o{ GRADES : receives
    SEMESTERS ||--o{ GRADES : contains
    COURSES ||--o{ GRADES : "graded in"
    GRADE_SCALE ||..o{ GRADES : "documents scale for"

    STUDENTS {
        int student_id PK
        string roll_number UK
        string name
        string department
        year admission_year
        decimal target_cgpa
    }

    COURSES {
        int course_id PK
        string course_code UK
        string course_name
        decimal credits
        string department
    }

    SEMESTERS {
        int semester_id PK
        int student_id FK
        int semester_number
        enum status "completed | in_progress | planned"
    }

    GRADES {
        int grade_id PK
        int student_id FK
        int semester_id FK
        int course_id FK
        string letter_grade "nullable"
        decimal grade_point "nullable"
    }

    GRADE_SCALE {
        string letter_grade PK
        decimal grade_point
        string description
    }
```

## Why this shape

- **`semesters` is a first-class table**, not just an integer column on
  `grades`, because a semester carries its own state (`completed` /
  `in_progress` / `planned`) that the CGPA calculation and what-if logic
  both depend on. Without it, there'd be no clean way to say "only count
  finished semesters toward my official CGPA."
- **`grades.grade_point` is nullable** — a row exists for every
  student/course/semester combination the moment a course is planned, but
  the grade itself is filled in only once it's earned. This lets
  `pending_courses` (see `03_views.sql`) find "things still ahead" with a
  simple `WHERE grade_point IS NULL`, instead of needing a separate
  "planned courses" table that would have to be kept in sync with `grades`.
- **`grade_scale` is a reference table, not a foreign key target** for
  `grades.grade_point` — grade points are stored directly as decimals so
  aggregate functions (`SUM`, `AVG`) work without a join or CASE expression
  on every single CGPA query, which matters once you're computing this for
  thousands of students. `grade_scale` exists purely so the letter <-> point
  mapping is documented and enforced by convention at data-entry time.
