/****** Object:  UserDefinedFunction [dbo].[GetCurrentSkillProficiencyLevelForLXPEssentials]    Script Date: 02-06-2025 09:58:33 ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO


CREATE OR ALTER FUNCTION [dbo].[GetCurrentSkillProficiencyLevelForLXPEssentials](@assessmentScore DECIMAL(18,2),@scaleCode char(3))         
RETURNS INT 
AS          
BEGIN   

	DECLARE @computedProf INT = (
	
	SELECT 
    ISNULL(Levels.Level_Number, 0) AS LevelId
FROM
    (SELECT 1 AS Dummy) AS D
OUTER APPLY
    (
        SELECT TOP 1 Level_Number
        FROM Competency_Levels_Master
        WHERE Proficiency_Scale_Code = @scaleCode
          AND Min_Score <= @assessmentScore
        ORDER BY Min_Score DESC
    ) AS Levels);


    RETURN @computedProf;
END

GO


