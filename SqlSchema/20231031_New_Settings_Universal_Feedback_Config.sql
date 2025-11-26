IF (SELECT CAST(JSON_QUERY(Setting_Value, '$.universalFeedbackConfiguration') AS NVARCHAR(500)) FROM Application_settings WHERE Setting_Id = 42) IS NULL
BEGIN
	PRINT 'Adding new setting for Universal Feedback Configuration under Setting_Id = 42';
	UPDATE Application_settings
	SET Setting_Value = JSON_MODIFY(Setting_Value, '$.universalFeedbackConfiguration', 
		JSON_QUERY(N'{ "enabled":false }')
	)
	WHERE Setting_Id = 42;
END
ELSE 
	PRINT 'Setting for Universal Feedback Configuration is already present under Setting_Id = 42';
GO