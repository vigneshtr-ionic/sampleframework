/****** Object:  UserDefinedFunction [dbo].[IsNon5PLLxpInstance]    Script Date: 03-07-2025 09:34:12 ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER OFF
GO




CREATE OR ALTER FUNCTION [dbo].[IsNon5PLLxpInstance]()
RETURNS BIT
AS
BEGIN
DECLARE @IsFrameWorkConfigured BIT = 0;
DECLARE @Result BIT = 0;
DECLARE @APPLICATION_SETTING_ID INT = 42;

SELECT 
  @IsFrameWorkConfigured = 
    CASE 
      WHEN LTRIM(RTRIM(JSON_VALUE(Setting_Value, '$.lxpConfigurations.defaults.skillFrameworkCode'))) IS NULL 
           OR LTRIM(RTRIM(JSON_VALUE(Setting_Value, '$.lxpConfigurations.defaults.skillFrameworkCode'))) = '' 
      THEN 0 
      ELSE 1 
    END
FROM Application_Settings 
WHERE Setting_Id = @APPLICATION_SETTING_ID;
IF @IsFrameWorkConfigured = 1 AND dbo.hasActiveProficiencyScaleConfiguredForLxp() = 1
     SET @Result = 1;
RETURN @Result;
END
GO


