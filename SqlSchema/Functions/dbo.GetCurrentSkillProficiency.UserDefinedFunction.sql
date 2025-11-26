SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER FUNCTION dbo.GetCurrentSkillProficiency(@targetProf INT, @skillScore INT)         
RETURNS DECIMAL(18,2)          
AS          
BEGIN   

	 DECLARE @computedProf DECIMAL(18,2) = NULL;
    IF ( @targetProf IS NULL or @skillScore IS NULL )
        SET @computedProf = NULL
    ELSE IF @skillScore > 50
        SET @computedProf = @targetProf - (100.0 - @skillScore) / 100.0
    ELSE IF @skillScore > 25
        SET @computedProf = @targetProf - 0.5 - (50.0 - @skillScore) / 50.0
    ELSE IF @skillScore > 0
        SET @computedProf = ((@targetProf - 1)/25.0) * @skillScore
    return @computedProf

END
GO