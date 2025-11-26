SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER FUNCTION dbo.GetTargetLearningHoursForLXPEssentials(@assessmentScore DECIMAL(18,2))         
RETURNS DECIMAL(18,2)         
AS          
BEGIN   
    DECLARE @baseLearningHours INT = (
        SELECT 
            JSON_VALUE(Setting_Value, '$.lxpConfigurations.defaults.baseLearningHours') 
        FROM Application_Settings 
        WHERE Setting_Id = 42 AND ISJSON(Setting_Value) = 1
    );
    DECLARE @currentProficiencyLevel INT = (SELECT dbo.GetCurrentSkillProficiencyLevelForLXPEssentials(@assessmentScore,(SELECT TOP 1 Proficiency_Scale_Code  FROM Proficiency_Scale WHERE Is_Active=1)));

	DECLARE @targetLearningHours DECIMAL(18,2) = NULL;

    IF @currentProficiencyLevel >= (select Count(Level_Number) Level_Count
                                        from [dbo].[Competency_Levels_Master] cl
                                        join Proficiency_Scale ps on cl.Proficiency_Scale_Code = ps.Proficiency_Scale_Code
                                        where ps.Is_Active = 1 group by ps.Proficiency_Scale_Code)
    BEGIN 
        RETURN @targetLearningHours
    END
    RETURN @baseLearningHours;
END
GO