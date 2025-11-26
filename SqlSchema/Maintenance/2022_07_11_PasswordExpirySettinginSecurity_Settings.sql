IF (SELECT CAST(JSON_VALUE(Setting_Value, '$.passwordExpiryDays') AS NVARCHAR(max)) FROM Application_settings WHERE Setting_Id = 41) IS NULL
BEGIN
    UPDATE Application_settings set Setting_Value = JSON_MODIFY(Setting_Value,'$."passwordExpiryDays"', CAST(0 as INT)) where Setting_Id=41
END
ELSE 
    PRINT 'Setting already present under Setting_Id = 41';
GO