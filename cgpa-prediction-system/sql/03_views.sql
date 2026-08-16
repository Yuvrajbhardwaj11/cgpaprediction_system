-- ============================================================================
-- Views — reusable, always-current calculations built on joins + aggregation.
-- Kept as views (not one-off queries) so both ad-hoc reporting and the
-- stored procedures below can reference the same logic without duplicating
-- the weighting formula in multiple places.
-- ============================================================================
USE cgpa_planning;

-- Per-semester GPA: credit-weighted average of grade points for graded
-- courses only (ungraded/planned courses have grade_point = NULL and are
-- excluded automatically because AVG/SUM ignore NULLs, and we explicitly
-- filter them out for clarity).
CREATE OR REPLACE VIEW semester_gpa AS
SELECT
    s.student_id,
    st.name                                        AS student_name,
    s.semester_id,
    s.semester_number,
    s.status,
    SUM(g.grade_point * c.credits) / SUM(c.credits) AS semester_gpa,
    SUM(c.credits)                                   AS credits_attempted
FROM semesters s
JOIN students st ON st.student_id = s.student_id
JOIN grades g     ON g.semester_id = s.semester_id
JOIN courses c    ON c.course_id = g.course_id
WHERE g.grade_point IS NOT NULL
GROUP BY s.student_id, st.name, s.semester_id, s.semester_number, s.status;

-- Cumulative CGPA across all *completed* semesters only. Using semester
-- status = 'completed' (rather than "any graded course") keeps an
-- in-progress semester's partial grades from skewing the official CGPA
-- a student would report — that's exactly what the what-if module is for.
CREATE OR REPLACE VIEW cumulative_cgpa AS
SELECT
    st.student_id,
    st.name                                          AS student_name,
    st.roll_number,
    SUM(g.grade_point * c.credits) / SUM(c.credits)   AS cgpa,
    SUM(c.credits)                                     AS total_credits_completed,
    COUNT(DISTINCT s.semester_id)                       AS semesters_completed
FROM students st
JOIN semesters s ON s.student_id = st.student_id AND s.status = 'completed'
JOIN grades g    ON g.semester_id = s.semester_id AND g.grade_point IS NOT NULL
JOIN courses c   ON c.course_id = g.course_id
GROUP BY st.student_id, st.name, st.roll_number;

-- Course-level pending list: courses in an in-progress or planned semester
-- that don't yet have a grade — useful for both a student's "what's left"
-- dashboard and as an input list for the what-if simulator.
CREATE OR REPLACE VIEW pending_courses AS
SELECT
    st.student_id,
    s.semester_id,
    s.semester_number,
    s.status,
    c.course_id,
    c.course_code,
    c.course_name,
    c.credits
FROM grades g
JOIN semesters s ON s.semester_id = g.semester_id
JOIN students st ON st.student_id = g.student_id
JOIN courses c   ON c.course_id = g.course_id
WHERE g.grade_point IS NULL;
