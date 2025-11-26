/****** Object:  UserDefinedFunction [dbo].[HasActiveProficiencyScaleConfiguredForLxp]    Script Date: 03-07-2025 09:35:14 ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER OFF
GO


CREATE OR ALTER  FUNCTION [dbo].[HasActiveProficiencyScaleConfiguredForLxp]()
RETURNS BIT
AS 
BEGIN
DECLARE @IsAnyPLScaleActive BIT = 0;

IF EXISTS (SELECT 1 FROM Proficiency_Scale WHERE Is_Active = 1)
     SET @IsAnyPLScaleActive = 1;

RETURN @IsAnyPLScaleActive;
END
GO


