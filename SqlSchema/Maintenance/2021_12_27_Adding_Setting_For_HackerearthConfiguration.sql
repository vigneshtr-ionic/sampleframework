IF (SELECT CAST(JSON_QUERY(Setting_Value, '$.hackerearthConfiguration') AS NVARCHAR(MAX))
FROM Application_settings
WHERE Setting_Id = 42) IS NULL
BEGIN
    PRINT 'Adding new setting for hacker earth configuration under Setting_Id = 42';
    UPDATE Application_settings
    SET Setting_Value = JSON_MODIFY(Setting_Value, '$.hackerearthConfiguration', 
        JSON_QUERY(N'{"isEnabled": false,"clientId": null,"clientSecret": null}')
    )
    WHERE Setting_Id = 42;
END
ELSE 
    PRINT 'Setting for hacker earth configuration already present under Setting_Id = 42';
GO
