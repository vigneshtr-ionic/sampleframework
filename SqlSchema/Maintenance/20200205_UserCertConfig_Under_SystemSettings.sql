
-- New App Setting for User Certificate Configuration under System Settings JSON - Setting 42
-- By Vasanth
IF (SELECT CAST(JSON_QUERY(Setting_Value, '$.userCertificateConfiguration') AS NVARCHAR(500)) FROM Application_settings WHERE Setting_Id = 42) IS NULL
BEGIN
	PRINT 'Adding new setting for userCertificateConfiguration under Setting_Id = 42';
	UPDATE Application_settings
	SET Setting_Value = JSON_MODIFY(Setting_Value, '$.userCertificateConfiguration', 
			JSON_QUERY('{"defaultIssuingAuthority": "Disprz"}')
		)
	WHERE Setting_Id = 42;
END
ELSE 
	PRINT 'Setting for userCertificateConfiguration already present under Setting_Id = 42';
GO