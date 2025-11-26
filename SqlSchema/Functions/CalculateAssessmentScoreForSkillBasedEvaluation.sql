CREATE OR ALTER FUNCTION dbo.CalculateAssessmentScoreForSkillBasedEvaluation (@score FLOAT)
RETURNS FLOAT
AS
BEGIN
    DECLARE @assessmentScore FLOAT;

    SET @assessmentScore =
        CASE
            WHEN @score BETWEEN 0 AND 0.9 THEN @score * 10
            WHEN @score BETWEEN 1.0 AND 1.9 THEN 10 + (@score - 1.0) * 20
            WHEN @score BETWEEN 2.0 AND 2.9 THEN 30 + (@score - 2.0) * 20
            WHEN @score BETWEEN 3.0 AND 3.9 THEN 50 + (@score - 3.0) * 20
            ELSE 70 + (@score - 4.0) * 20
        END;

    RETURN @assessmentScore;
END;
