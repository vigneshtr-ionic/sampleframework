-- New App Setting for User Certificate Configuration under System Settings JSON - Setting 42
-- By Vignesh
IF (SELECT CAST(JSON_QUERY(Setting_Value, '$.disprzWorkflows') AS NVARCHAR(500)) FROM Application_settings WHERE Setting_Id = 42) IS NULL
BEGIN
	PRINT 'Adding new setting for disprz workflows under Setting_Id = 42';
	UPDATE Application_settings
	SET Setting_Value = JSON_MODIFY(Setting_Value, '$.disprzWorkflows', 
			JSON_QUERY('{"enabled": false,"workflowEditor": "https://disprzzap.azurewebsites.net/", "allowedNumberOfWorkflows":2}')
		)
	WHERE Setting_Id = 42;
END
ELSE 
	PRINT 'Setting for disprz workflow already present under Setting_Id = 42';
GO