

IF(SELECT JSON_Value(setting_value, '$.webEntitlements.quizV2Config.isGenAiQuizAuthoringEnabled') FROM application_settings WHERE setting_id = 33) IS NULL
BEGIN
	UPDATE application_settings 
		SET setting_value = JSON_MODIFY(setting_Value, '$.webEntitlements.quizV2Config.isGenAiQuizAuthoringEnabled', cast(0 as bit))
		WHERE setting_id = 33
END
GO
---- End of Script 1


GO
IF COL_LENGTH('OJT_Attempts','Review_Text') is null
BEGIN
  ALTER TABLE OJT_Attempts ADD Review_Text NVARCHAR(MAX) null
END
GO

GO
IF COL_LENGTH('OJT_Attempts','Pass_Percentage') is null
BEGIN
  ALTER TABLE OJT_Attempts ADD Pass_Percentage DECIMAL null
END
GO

---- End of Script 2


--For All non-versioned modules parent module id is same as moduleId
WITH ModulesToUpdate as(
   SELECT Module_ID
   FROM Modules
   WHERE
       Parent_Module_Id IS NULL
)
Update m
SET
   Parent_Module_Id = mtu.Module_ID,
   Version_Name = '1.0',
   Version_Number = 1,
   Latest_Version_Id = mtu.Module_ID
FROM Modules m
JOIN ModulesToUpdate mtu
ON m.Module_ID = mtu.Module_ID

GO
---- End of Script 3
