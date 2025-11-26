
-- Add new webhook for moduleBeforeEnrolEvent
IF EXISTS (select Setting_Value FROM Application_Settings where Setting_Id  = 21 AND Setting_Value IS NOT NULL AND LEN(Setting_Value) > 0 AND ISJSON(Setting_Value) = 1)
BEGIN
	Update Application_Settings 
	set Setting_Value = JSON_MODIFY(Setting_Value,'$.moduleBeforeEnrolEvent', '') 
	where Setting_Id = 21
END
GO