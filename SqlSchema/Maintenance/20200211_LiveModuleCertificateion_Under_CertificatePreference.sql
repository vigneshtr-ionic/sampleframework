-- New App Setting for Live Module Certificate Configuration under System Settings JSON - Setting 38
-- By Vignesh


declare @json NVARCHAR(MAX)

set @json = (select setting_value from application_settings where setting_id = 38)

IF (select JSON_VALUE(sv.value, '$.moduleType') AS moduleType from OPENJSON(@json, '$') as sv  where JSON_VALUE(sv.value, '$.moduleType') = 2) IS NULL
BEGIN
	PRINT 'Adding new live module certificate type  under Setting_Id = 38';
	 update application_settings set setting_value =JSON_MODIFY(setting_value, 'append $', JSON_QUERY(N'{"moduleType":2,"preferredCertificateDesignIds":[]}')) where setting_id = 38
	 END
ELSE 
	PRINT 'Live module certificate setting already present under Setting_Id = 38';
GO