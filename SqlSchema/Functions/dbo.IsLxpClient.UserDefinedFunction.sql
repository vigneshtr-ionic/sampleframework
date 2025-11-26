CREATE OR ALTER FUNCTION [dbo].[IsLxpClient]()
RETURNS BIT
AS
BEGIN
    DECLARE @SETTINGS__SYSTEM_CONFIGURATION INT = 42
	DECLARE @IsLxpClient BIT = 0
	SELECT  
		@IsLxpClient = 1
	FROM 
		Application_Settings 
	CROSS APPLY OPENJSON(Setting_Value, '$.clientProducts') CP
	WHERE 
		Setting_Id = @SETTINGS__SYSTEM_CONFIGURATION
		AND CP.value IN ('lxppro', 'lxpgrowth')
	HAVING COUNT(CP.value) > 0
	RETURN @IsLxpClient
END
GO
