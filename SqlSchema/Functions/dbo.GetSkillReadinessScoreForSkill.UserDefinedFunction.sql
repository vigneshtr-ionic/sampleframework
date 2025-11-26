SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER FUNCTION dbo.GetSkillReadinessScoreForSkill(@assessmentScore DECIMAL(18,2), @assessmentType INT, @targetProficiencyLevel INT)         
RETURNS DECIMAL(18,2) 
AS          
BEGIN   

    DECLARE @targetScore INT = (
        CASE
            WHEN @targetProficiencyLevel = 1 THEN 20
            WHEN @targetProficiencyLevel = 2 THEN 40
            WHEN @targetProficiencyLevel = 3 THEN 60
            WHEN @targetProficiencyLevel = 4 THEN 80
            WHEN @targetProficiencyLevel = 5 THEN 95
        END
    );

    DECLARE @skillReadinessScore DECIMAL(18,2) = 0;
    DECLARE @score DECIMAL(18,2) = 0;

    IF @assessmentScore IS NULL OR NULLIF(@targetProficiencyLevel, 0) IS NULL
    BEGIN 
        SET @skillReadinessScore = NULL
    END
    ELSE IF @assessmentType = 3
    BEGIN 
        SET @score = (dbo.GetCurrentSkillProficiencyLevelForLXP(@assessmentScore) * 100) / (CAST(@targetProficiencyLevel AS DECIMAL(18,2)));
        SET @skillReadinessScore = IIF(100 > @score, @score, 100);
    END
    ELSE 
    BEGIN 
        SET @score = (@assessmentScore / (CAST(@targetScore AS DECIMAL(18,2)))) * 100;
        SET @skillReadinessScore = IIF(100 > @score, @score, 100);
    END

    RETURN @skillReadinessScore;
END
GO