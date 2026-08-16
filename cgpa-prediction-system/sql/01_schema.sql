-- ============================================================================
-- CGPA Prediction and Academic Planning System — Schema
-- ============================================================================
-- Design notes:
--   * Grades are stored as grade points already resolved (0.0-10.0 scale)
--     rather than letter grades, so SQL aggregate functions (AVG, SUM) work
--     directly without a CASE-based lookup on every query. A reference table
--     (grade_scale) documents the letter <-> point mapping for the app layer
--     and for anyone entering grades manually.
--   * CGPA = credit-weighted average, not a plain average, because courses
--     carry different credit loads. That weighting lives in the `credits`
--     column on `courses` and is applied via SUM(grade_point*credits)/SUM(credits)
--     everywhere CGPA is computed (see 03_views.sql and 04_procedures.sql).
--   * `semesters` is its own table (not just an int column on grades) so we
--     can attach metadata to a semester (start/end dates, whether it's
--     "planned" vs "completed") — needed for the what-if planning feature.
-- ============================================================================

CREATE DATABASE IF NOT EXISTS cgpa_planning;
USE cgpa_planning;

-- Reference table: documents the letter-grade -> grade-point mapping used
-- when grades are entered. Not a foreign key target for `grades` because
-- grades.grade_point is stored directly (see design note above), but the
-- app layer / manual data entry should use this table as the source of truth.
CREATE TABLE grade_scale (
    letter_grade    VARCHAR(2)      PRIMARY KEY,
    grade_point     DECIMAL(3,2)    NOT NULL,
    description     VARCHAR(50)
);

CREATE TABLE students (
    student_id      INT AUTO_INCREMENT PRIMARY KEY,
    roll_number     VARCHAR(20)     NOT NULL UNIQUE,
    name            VARCHAR(100)    NOT NULL,
    department      VARCHAR(50)     NOT NULL,
    admission_year  YEAR            NOT NULL,
    target_cgpa     DECIMAL(3,2)    DEFAULT NULL,  -- used by what-if planning
    created_at      TIMESTAMP       DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE courses (
    course_id       INT AUTO_INCREMENT PRIMARY KEY,
    course_code     VARCHAR(20)     NOT NULL UNIQUE,
    course_name     VARCHAR(150)    NOT NULL,
    credits         DECIMAL(3,1)    NOT NULL CHECK (credits > 0),
    department      VARCHAR(50)     NOT NULL
);

CREATE TABLE semesters (
    semester_id     INT AUTO_INCREMENT PRIMARY KEY,
    student_id      INT             NOT NULL,
    semester_number INT             NOT NULL CHECK (semester_number BETWEEN 1 AND 12),
    status          ENUM('completed', 'in_progress', 'planned') NOT NULL DEFAULT 'planned',
    FOREIGN KEY (student_id) REFERENCES students(student_id) ON DELETE CASCADE,
    UNIQUE KEY uq_student_semester (student_id, semester_number)
);

-- One row per (student, course-taken-in-a-semester). grade_point is NULL
-- for planned/future semesters until a what-if scenario fills it in
-- (the what-if procedures never write real rows here — they compute in a
-- temporary/derived context, see 05_what_if_analysis.sql).
CREATE TABLE grades (
    grade_id        INT AUTO_INCREMENT PRIMARY KEY,
    student_id      INT             NOT NULL,
    semester_id     INT             NOT NULL,
    course_id       INT             NOT NULL,
    letter_grade    VARCHAR(2)      DEFAULT NULL,
    grade_point     DECIMAL(3,2)    DEFAULT NULL CHECK (grade_point BETWEEN 0 AND 10),
    FOREIGN KEY (student_id)  REFERENCES students(student_id)  ON DELETE CASCADE,
    FOREIGN KEY (semester_id) REFERENCES semesters(semester_id) ON DELETE CASCADE,
    FOREIGN KEY (course_id)   REFERENCES courses(course_id),
    UNIQUE KEY uq_student_course_semester (student_id, semester_id, course_id)
);

-- Indexes to speed up the aggregation queries every CGPA calculation runs
CREATE INDEX idx_grades_student ON grades(student_id);
CREATE INDEX idx_grades_semester ON grades(semester_id);
CREATE INDEX idx_semesters_student ON semesters(student_id);
