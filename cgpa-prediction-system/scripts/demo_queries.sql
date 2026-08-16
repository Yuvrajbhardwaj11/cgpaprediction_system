-- ============================================================================
-- Demo queries — run these after loading 01-05 to see the system in action.
-- Assumes the sample data from 02_sample_data.sql (Ananya Sharma = student_id 1).
-- ============================================================================
USE cgpa_planning;

-- 1. See each semester's GPA
CALL get_semester_trend(1);

-- 2. See current cumulative CGPA (completed semesters only)
CALL get_student_cgpa(1);

-- 3. What's still pending / ungraded?
SELECT * FROM pending_courses WHERE student_id = 1;

-- 4. "If I average an A (8.0) in my remaining courses, what's my CGPA?"
CALL simulate_what_if_grade(1, 8.00);

-- 5. "What do I need to average to hit my target CGPA of 9.00?"
CALL required_gpa_for_target(1, 9.00);
-- Expect: ~10.57 required, flagged as unreachable (max grade point is 10) —
-- a realistic and useful result: it tells Ananya her 9.0 target is no
-- longer mathematically possible given only 7 credits left, so she should
-- either revise the target or reconsider it going forward.

-- 6. A more realistic target for the same student
CALL required_gpa_for_target(1, 8.50);

-- 7. Enter a real grade for the in-progress course, then close the semester
CALL record_grade(1, 3, 6, 'A', 8.00);   -- CS302 grade comes in
CALL close_semester(3);                   -- now semester 3 is fully graded, can be closed

-- 8. Re-check CGPA now that semester 3 is completed
CALL get_student_cgpa(1);
