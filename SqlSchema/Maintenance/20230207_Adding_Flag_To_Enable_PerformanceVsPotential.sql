IF EXISTS (
	Select * from 
	Application_Settings
	cross apply openjson ( 
	Setting_Value,'$.clientProducts')
	where Setting_Id = 42 and [value] = 'lxppro'
)
Update Application_Settings 
set Setting_Value = JSON_MODIFY(Setting_Value, '$.performanceVsPotentialConfiguration.isEnabled', CAST(1 as bit)) 
where Setting_Id = 42
GO
