-- ============================================================================
-- Stored procedures — encapsulate operations that take parameters (a
-- specific student, a specific semester) so the app layer calls one named
-- procedure instead of building dynamic SQL strings by hand.
-- ============================================================================
USE cgpa_planning;

DELIMITER //

-- Returns a single student's current cumulative CGPA and completed-credit
-- total. Wraps the `cumulative_cgpa` view in a procedure (rather than
-- querying the view directly from the app) so the app layer has one stable
-- call signature even if the underlying view's implementation changes later.
CREATE PROCEDURE get_student_cgpa(IN p_student_id INT)
BEGIN
    SELECT * FROM cumulative_cgpa WHERE student_id = p_student_id;
END //

-- Semester-by-semester GPA trend for one student — powers a "progress over
-- time" chart in the app.
CREATE PROCEDURE get_semester_trend(IN p_student_id INT)
BEGIN
    SELECT semester_number, status, semester_gpa, credits_attempted
    FROM semester_gpa
    WHERE student_id = p_student_id
    ORDER BY semester_number;
END //

-- Records or updates a grade for a course in a semester. Used both for
-- normal grade entry and for closing out a semester (status update is a
-- separate call — see close_semester below — so grade entry and semester
-- lifecycle stay as two distinct, single-purpose operations).
CREATE PROCEDURE record_grade(
    IN p_student_id INT,
    IN p_semester_id INT,
    IN p_course_id INT,
    IN p_letter_grade VARCHAR(2),
    IN p_grade_point DECIMAL(3,2)
)
BEGIN
    INSERT INTO grades (student_id, semester_id, course_id, letter_grade, grade_point)
    VALUES (p_student_id, p_semester_id, p_course_id, p_letter_grade, p_grade_point)
    ON DUPLICATE KEY UPDATE
        letter_grade = p_letter_grade,
        grade_point  = p_grade_point;
END //

-- Marks a semester as completed. Guarded with a check that every course in
-- that semester actually has a grade recorded — completing a semester with
-- ungraded courses would silently corrupt the cumulative_cgpa view (it
-- would just under-count credits rather than error, which is worse).
CREATE PROCEDURE close_semester(IN p_semester_id INT)
BEGIN
    DECLARE ungraded_count INT;

    SELECT COUNT(*) INTO ungraded_count
    FROM grades
    WHERE semester_id = p_semester_id AND grade_point IS NULL;

    IF ungraded_count > 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Cannot close semester: ungraded courses remain';
    ELSE
        UPDATE semesters SET status = 'completed' WHERE semester_id = p_semester_id;
    END IF;
END //

DELIMITER ;
