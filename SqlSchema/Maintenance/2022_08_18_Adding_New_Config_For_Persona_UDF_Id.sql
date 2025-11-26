declare @roleId INT;
set @roleId = (select JSON_VALUE(setting_value, '$.userRoleUDFId') from application_settings where setting_id = 47)
IF (@roleId) IS NOT NULL
    BEGIN
	 update application_settings set setting_value =JSON_MODIFY(setting_value, '$.userPersonaUDFId',@roleId) where setting_id = 47
	 END
ELSE 
	PRINT 'User role udf Id is not present in the settings';