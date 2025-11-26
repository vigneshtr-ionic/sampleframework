Update Application_Settings
    SET Setting_Value = JSON_MODIFY(Setting_Value,'$.classroomModuleConfig.bulkCreateAllowed',CAST(0 AS BIT))
        WHERE Setting_Id = 44
GO

Update Application_Settings
    SET Setting_Value = JSON_MODIFY(Setting_Value,'$.classroomModuleConfig.bulkCreateFeatureBeta',CAST(1 AS BIT))
        WHERE Setting_Id = 44
GO
