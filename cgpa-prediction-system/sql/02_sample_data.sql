-- ============================================================================
-- Sample data — enough to exercise every view/procedure meaningfully:
-- one student with 2 completed semesters, 1 in-progress, 1 planned.
-- ============================================================================
USE cgpa_planning;

INSERT INTO grade_scale (letter_grade, grade_point, description) VALUES
('O',  10.00, 'Outstanding'),
('A+',  9.00, 'Excellent'),
('A',   8.00, 'Very Good'),
('B+',  7.00, 'Good'),
('B',   6.00, 'Above Average'),
('C',   5.00, 'Average'),
('F',   0.00, 'Fail');

INSERT INTO students (roll_number, name, department, admission_year, target_cgpa) VALUES
('CS21B001', 'Ananya Sharma', 'Computer Science', 2021, 9.00),
('CS21B002', 'Rohan Verma',   'Computer Science', 2021, 8.50);

INSERT INTO courses (course_code, course_name, credits, department) VALUES
('CS101', 'Introduction to Programming',      4.0, 'Computer Science'),
('CS102', 'Discrete Mathematics',             3.0, 'Computer Science'),
('CS201', 'Data Structures',                  4.0, 'Computer Science'),
('CS202', 'Digital Logic Design',             3.0, 'Computer Science'),
('CS301', 'Database Management Systems',      4.0, 'Computer Science'),
('CS302', 'Operating Systems',                4.0, 'Computer Science'),
('CS401', 'Machine Learning',                 3.0, 'Computer Science'),
('HS101', 'Technical Communication',          2.0, 'Humanities');

-- Ananya Sharma (student_id = 1): semesters 1 & 2 completed, 3 in progress, 4 planned
INSERT INTO semesters (student_id, semester_number, status) VALUES
(1, 1, 'completed'),
(1, 2, 'completed'),
(1, 3, 'in_progress'),
(1, 4, 'planned');

-- Semester 1 grades (semester_id = 1)
INSERT INTO grades (student_id, semester_id, course_id, letter_grade, grade_point) VALUES
(1, 1, 1, 'A+', 9.00),   -- CS101
(1, 1, 2, 'A',  8.00),   -- CS102
(1, 1, 8, 'O', 10.00);   -- HS101

-- Semester 2 grades (semester_id = 2)
INSERT INTO grades (student_id, semester_id, course_id, letter_grade, grade_point) VALUES
(1, 2, 3, 'A',  8.00),   -- CS201
(1, 2, 4, 'B+', 7.00);   -- CS202

-- Semester 3 grades so far, in progress (semester_id = 3) — only one course graded
INSERT INTO grades (student_id, semester_id, course_id, letter_grade, grade_point) VALUES
(1, 3, 5, 'A+', 9.00);   -- CS301 (CS302 not yet graded — left NULL by omission)

INSERT INTO grades (student_id, semester_id, course_id, letter_grade, grade_point) VALUES
(1, 3, 6, NULL, NULL);   -- CS302, ungraded / pending

-- Semester 4 is fully planned, no grades yet
INSERT INTO grades (student_id, semester_id, course_id, letter_grade, grade_point) VALUES
(1, 4, 7, NULL, NULL);   -- CS401, planned

-- Rohan Verma (student_id = 2): just semester 1 completed
INSERT INTO semesters (student_id, semester_number, status) VALUES
(2, 1, 'completed');

INSERT INTO grades (student_id, semester_id, course_id, letter_grade, grade_point) VALUES
(2, 5, 1, 'B+', 7.00),
(2, 5, 2, 'B',  6.00);
