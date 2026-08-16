-- ============================================================================
-- What-if analysis — the "academic planning" half of the project.
-- Two complementary questions students actually ask:
--   1. "If I get grade X in my remaining courses, what would my CGPA be?"
--      -> simulate_what_if_grade
--   2. "What average grade do I NEED in my remaining courses to hit a
--      target CGPA?" -> required_gpa_for_target
--
-- Neither procedure writes to `grades` — they are read-only simulations
-- built on top of `cumulative_cgpa` (real, completed work) and
-- `pending_courses` (ungraded courses still ahead), combined with simple
-- weighted-average algebra. This keeps a student's official transcript
-- data completely untouched by "what if" exploration.
-- ============================================================================
USE cgpa_planning;

DELIMITER //

-- Q1: "If I score `p_hypothetical_gp` in every remaining ungraded course,
-- what's my projected CGPA?"
--
-- Math: projected_cgpa =
--   (existing_grade_points_sum + remaining_credits * hypothetical_gp)
--   / (existing_credits_sum + remaining_credits)
--
-- where existing_grade_points_sum is recovered as cgpa * credits_completed
-- from the cumulative_cgpa view (we don't need to re-join raw grades here
-- since the view already did that weighting).
CREATE PROCEDURE simulate_what_if_grade(
    IN p_student_id INT,
    IN p_hypothetical_gp DECIMAL(3,2)
)
BEGIN
    DECLARE v_current_points DECIMAL(10,2) DEFAULT 0;
    DECLARE v_current_credits DECIMAL(10,2) DEFAULT 0;
    DECLARE v_remaining_credits DECIMAL(10,2) DEFAULT 0;

    SELECT IFNULL(cgpa * total_credits_completed, 0), IFNULL(total_credits_completed, 0)
      INTO v_current_points, v_current_credits
      FROM cumulative_cgpa WHERE student_id = p_student_id;

    SELECT IFNULL(SUM(credits), 0) INTO v_remaining_credits
      FROM pending_courses WHERE student_id = p_student_id;

    IF v_remaining_credits = 0 THEN
        SELECT
            v_current_credits          AS credits_completed,
            IFNULL(v_current_points / NULLIF(v_current_credits, 0), 0) AS current_cgpa,
            0                            AS remaining_credits,
            'No pending courses to simulate' AS note;
    ELSE
        SELECT
            v_current_credits                                                         AS credits_completed,
            ROUND(IFNULL(v_current_points / NULLIF(v_current_credits, 0), 0), 2)        AS current_cgpa,
            v_remaining_credits                                                          AS remaining_credits,
            p_hypothetical_gp                                                            AS hypothetical_grade_point,
            ROUND((v_current_points + v_remaining_credits * p_hypothetical_gp)
                  / (v_current_credits + v_remaining_credits), 2)                          AS projected_cgpa;
    END IF;
END //


-- Q2: "What average grade point do I need across ALL my remaining/pending
-- courses to reach a target CGPA?"
--
-- Solving the same weighted-average equation for the unknown grade point x:
--   target = (current_points + remaining_credits * x) / (current_credits + remaining_credits)
--   =>  x = (target * (current_credits + remaining_credits) - current_points) / remaining_credits
--
-- If x comes out above 10 (the max grade point), the target is
-- mathematically unreachable with the remaining credits — the procedure
-- flags this explicitly rather than returning a misleading number.
CREATE PROCEDURE required_gpa_for_target(
    IN p_student_id INT,
    IN p_target_cgpa DECIMAL(3,2)
)
BEGIN
    DECLARE v_current_points DECIMAL(10,2) DEFAULT 0;
    DECLARE v_current_credits DECIMAL(10,2) DEFAULT 0;
    DECLARE v_remaining_credits DECIMAL(10,2) DEFAULT 0;
    DECLARE v_required_gp DECIMAL(6,2) DEFAULT 0;

    SELECT IFNULL(cgpa * total_credits_completed, 0), IFNULL(total_credits_completed, 0)
      INTO v_current_points, v_current_credits
      FROM cumulative_cgpa WHERE student_id = p_student_id;

    SELECT IFNULL(SUM(credits), 0) INTO v_remaining_credits
      FROM pending_courses WHERE student_id = p_student_id;

    IF v_remaining_credits = 0 THEN
        SELECT 'No remaining credits — target cannot be affected by future courses' AS note;
    ELSE
        SET v_required_gp = (p_target_cgpa * (v_current_credits + v_remaining_credits) - v_current_points)
                             / v_remaining_credits;

        SELECT
            v_current_credits                          AS credits_completed,
            ROUND(v_current_points / NULLIF(v_current_credits, 0), 2) AS current_cgpa,
            v_remaining_credits                          AS remaining_credits,
            p_target_cgpa                                 AS target_cgpa,
            ROUND(v_required_gp, 2)                        AS required_avg_grade_point,
            CASE
                WHEN v_required_gp <= 0  THEN 'Already on track — any passing grade keeps you above target'
                WHEN v_required_gp <= 10 THEN 'Achievable with the remaining credits'
                ELSE 'Not achievable — exceeds the maximum grade point of 10'
            END AS feasibility;
    END IF;
END //

DELIMITER ;
