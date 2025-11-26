/****** Object:  UserDefinedFunction [dbo].[GetSkillReadinessScoreForSkillForLXP]    Script Date: 02-06-2025 09:25:57 ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO


CREATE OR ALTER  FUNCTION [dbo].[GetSkillReadinessScoreForSkillForLXP](@assessmentScore DECIMAL(18,2), @scaleCode CHAR(3), @targetProficiencyLevel INT)         
RETURNS DECIMAL(18,2) 
AS          
BEGIN   

    DECLARE @skillReadinessScore DECIMAL(18,2) = 0;
    DECLARE @score DECIMAL(18,2) = 0;

    IF @assessmentScore IS NULL OR NULLIF(@targetProficiencyLevel, 0) IS NULL
    BEGIN 
        SET @skillReadinessScore = NULL
    END
	ELSE
    BEGIN 
        SET @score = (dbo.GetCurrentSkillProficiencyLevelForLXPEssentials(@assessmentScore,@scaleCode) * 100) / (CAST(@targetProficiencyLevel AS DECIMAL(18,2)));
        SET @skillReadinessScore = IIF(100 > @score, @score, 100);
    END
    RETURN @skillReadinessScore;
END

GO


