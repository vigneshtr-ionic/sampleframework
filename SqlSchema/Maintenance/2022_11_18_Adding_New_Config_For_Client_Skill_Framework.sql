IF (SELECT CAST(JSON_QUERY(Setting_Value, '$.skillingFramework') AS NVARCHAR(max)) FROM Application_settings WHERE Setting_Id = 47) IS NULL
BEGIN
	PRINT 'Adding new setting for client skilling framework configuration under Setting_Id = 47';
	UPDATE Application_settings
	SET Setting_Value = JSON_MODIFY(Setting_Value, '$.skillingFramework',JSON_QUERY('[]'))
	WHERE Setting_Id = 47;
END
ELSE 
	PRINT 'Setting for client skilling framework configuration already present under Setting_Id = 47';
GO 