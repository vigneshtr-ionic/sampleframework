SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER FUNCTION dbo.GetCurrentSkillProficiencyLevelForLXP(@assessmentScore DECIMAL(18,2))         
RETURNS INT 
AS          
BEGIN   

	DECLARE @computedProf INT = 0;

    IF @assessmentScore >= 90
    BEGIN 
        SET @computedProf = 5
    END
    ELSE IF @assessmentScore >= 70
    BEGIN 
        SET @computedProf = 4
    END
    ELSE IF @assessmentScore >= 50
    BEGIN 
        SET @computedProf = 3
    END
    ELSE IF @assessmentScore >= 30
    BEGIN 
        SET @computedProf = 2
    END
    ELSE IF @assessmentScore >= 10
    BEGIN 
        SET @computedProf = 1
    END

    RETURN @computedProf;
END
GO