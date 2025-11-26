SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER FUNCTION dbo.GetTargetLearningHoursForLXP(@assessmentScore DECIMAL(18,2))         
RETURNS DECIMAL(18,2)         
AS          
BEGIN   
    DECLARE @baseLearningHours INT = (
        SELECT 
            JSON_VALUE(Setting_Value, '$.lxpConfigurations.defaults.baseLearningHours') 
        FROM Application_Settings 
        WHERE Setting_Id = 42 AND ISJSON(Setting_Value) = 1
    );
    DECLARE @currentProficiencyLevel INT = (SELECT dbo.GetCurrentSkillProficiencyLevelForLXP(@assessmentScore));

	DECLARE @targetLearningHours DECIMAL(18,2) = NULL;

    IF @currentProficiencyLevel = 0
    BEGIN 
        SET @targetLearningHours = ((10 - @assessmentScore) / 10.0) * @baseLearningHours
    END
    ELSE IF @currentProficiencyLevel = 1
    BEGIN 
        SET @targetLearningHours = ((30 - @assessmentScore) / 20.0) * @baseLearningHours
    END
    ELSE IF @currentProficiencyLevel = 2
    BEGIN 
        SET @targetLearningHours = ((50 - @assessmentScore) / 20.0) * @baseLearningHours
    END
    ELSE IF @currentProficiencyLevel = 3
    BEGIN 
        SET @targetLearningHours = ((70 - @assessmentScore) / 20.0) * @baseLearningHours
    END
    ELSE IF @currentProficiencyLevel = 4
    BEGIN 
        SET @targetLearningHours = ((90 - @assessmentScore) / 20.0) * @baseLearningHours
    END

    RETURN @targetLearningHours;
END
GO