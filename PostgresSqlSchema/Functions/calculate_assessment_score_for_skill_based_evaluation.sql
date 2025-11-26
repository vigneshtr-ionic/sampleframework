CREATE OR REPLACE FUNCTION calculate_assessment_score_for_skill_based_evaluation(score FLOAT)
RETURNS FLOAT
LANGUAGE plpgsql
AS $function$
BEGIN
    RETURN CASE
        WHEN score BETWEEN 0 AND 0.9 THEN score * 10
        WHEN score BETWEEN 1.0 AND 1.9 THEN 10 + (score - 1.0) * 20
        WHEN score BETWEEN 2.0 AND 2.9 THEN 30 + (score - 2.0) * 20
        WHEN score BETWEEN 3.0 AND 3.9 THEN 50 + (score - 3.0) * 20
        ELSE 70 + (score - 4.0) * 20
    END;
END;
$function$;
