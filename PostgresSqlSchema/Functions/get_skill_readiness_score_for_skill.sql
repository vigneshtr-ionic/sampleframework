CREATE OR REPLACE FUNCTION get_skill_readiness_score_for_skill(
    assessmentScore NUMERIC,
    assessmentType INT,
    targetProficiencyLevel INT
) RETURNS DECIMAL(18, 2) 
LANGUAGE plpgsql
AS $function$
DECLARE
    targetScore INT;
    skillReadinessScore DECIMAL(18, 2) := 0;
BEGIN
    targetScore := CASE
        WHEN targetProficiencyLevel = 1 THEN 20
        WHEN targetProficiencyLevel = 2 THEN 40
        WHEN targetProficiencyLevel = 3 THEN 60
        WHEN targetProficiencyLevel = 4 THEN 80
        WHEN targetProficiencyLevel = 5 THEN 95
    END;

    IF assessmentScore IS NULL OR NULLIF(targetProficiencyLevel, 0) IS NULL THEN
        skillReadinessScore := NULL;
    ELSIF assessmentType = 3 THEN
        skillReadinessScore := LEAST(100, (get_current_skill_proficiency_level_for_lxp(assessmentScore) * 100) / targetProficiencyLevel::NUMERIC);
    ELSE
        skillReadinessScore := LEAST(100, (assessmentScore / targetScore::NUMERIC) * 100);
    END IF;

    RETURN skillReadinessScore;
END;
$function$;
