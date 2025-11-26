/****** Object:  UserDefinedFunction [dbo].[GetProficiencyScaleLevelsForSkillInLxpAsJson]    Script Date: 05-06-2025 10:31:27 ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER OFF
GO

CREATE OR ALTER FUNCTION [dbo].[GetProficiencyScaleLevelsForSkillInLxpAsJson] (
    @skillId INT
)
RETURNS VARCHAR(MAX)
AS
BEGIN
    DECLARE @result VARCHAR(MAX) = NULL;

    IF dbo.HasActiveProficiencyScaleConfiguredForLxp() = 1
    BEGIN
        -- First, try to get levels from Competency_Levels (specific to the skill)
        SELECT @result = (
            SELECT 
                Competency_Level AS LevelId,
                Competency_Level_Name AS LevelName,
                Competency_Level_Description AS LevelDescription
            FROM Competency_Levels C
            WHERE C.Associated_Skill_Id = @skillId
            ORDER BY Competency_Level
            FOR JSON PATH
        );

        -- If no data found from Competency_Levels, then fallback to Competency_Levels_Master
        IF @result IS NULL OR @result = '[]'
        BEGIN
            SELECT @result = (
                SELECT 
                    Level_Number AS LevelId,
                    Level_Name AS LevelName,
                    Level_Description AS LevelDescription
                FROM Competency_Levels_Master CLM
				JOIN Skills S on S.Proficiency_Scale_Code = CLM.Proficiency_Scale_Code
                WHERE S.Skill_ID = @skillId
                ORDER BY Level_Number
                FOR JSON PATH
            );
        END
    END

    RETURN @result;
END
GO
