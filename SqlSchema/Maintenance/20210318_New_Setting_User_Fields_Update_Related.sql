
Update Application_Settings
SET Setting_Value = JSON_MODIFY(Setting_Value, '$.disallowUserDefinedFieldsUpdate', CAST(0 as BIT)) 
where Setting_Id = 41
GO

Update Application_Settings
SET Setting_Value = JSON_MODIFY(Setting_Value, '$.disallowUserFirstClassFieldsUpdate', CAST(0 as BIT)) 
where Setting_Id = 41
GO
