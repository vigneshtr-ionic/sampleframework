/****** Object:  UserDefinedFunction [dbo].[IsMultiSkillTaggingEnabledForLXP]    Script Date: 11-07-2025 09:30:12 ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER OFF
GO

---- End of Script 2

CREATE OR ALTER  FUNCTION [dbo].[IsMultiSkillTaggingEnabledForLXP]()
RETURNS BIT
AS
BEGIN
    DECLARE @SETTINGS__SYSTEM_CONFIGURATION INT = 42
	DECLARE @isMultiSkillTagging BIT = 0
	SELECT 
		@isMultiSkillTagging = 1
	FROM Application_Settings
	WHERE Setting_Id = @SETTINGS__SYSTEM_CONFIGURATION AND 
	JSON_VALUE(Setting_Value,'$.lxpConfigurations.defaults.enableMultiSkilltagging') = CAST( 1 AS BIT);
	RETURN @isMultiSkillTagging
END
GO


