IF (SELECT CAST(JSON_QUERY(Setting_Value, '$.redemptionConfig') AS NVARCHAR(500)) FROM Application_settings WHERE Setting_Id = 18) IS NULL
BEGIN
	PRINT 'Adding new setting for Redumption config under Setting_Id = 18';
UPDATE Application_settings
	SET Setting_Value = JSON_MODIFY(Setting_Value, '$.redemptionConfig', 
		JSON_QUERY(N'{ "enabled": false,"conversionFactor":1,"launchUrl":"" }')
	)
	WHERE Setting_Id = 18;
END
ELSE 
	PRINT 'Setting for Redumption config already present under Setting_Id = 18';
GO


