-- Query to add delegatedAuthCheckEnabled key in AppSettings 44
IF (SELECT JSON_VALUE(Setting_Value, '$.classroomModuleConfig.delegatedAuthCheckEnabled') FROM Application_Settings WHERE Setting_Id = 44) IS NULL
BEGIN
    PRINT 'Adding delegatedAuthCheckEnabled property in classroomModuleConfig under Setting_Id = 44';

    UPDATE Application_Settings
    SET Setting_Value = JSON_MODIFY(
        Setting_Value,
        '$.classroomModuleConfig.delegatedAuthCheckEnabled',
        CAST(1 AS BIT)
    )
    WHERE Setting_Id = 44;
END
ELSE
BEGIN
    PRINT 'delegatedAuthCheckEnabled property already exists in classroomModuleConfig under Setting_Id = 44';
END
GO