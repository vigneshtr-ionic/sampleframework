IF (SELECT CAST(JSON_QUERY(Setting_Value, '$.allowedFileTypes') AS NVARCHAR(MAX)) FROM Application_settings WHERE Setting_Id = 41) IS NOT NULL
BEGIN
	UPDATE Application_settings
        SET Setting_Value = JSON_MODIFY(Setting_Value, '$.allowedFileTypes.certificate', 
            JSON_QUERY(N'["jpg", "png", "bmp", "jpeg", "pdf"]')
        )
	WHERE Setting_Id = 41;
END

GO
