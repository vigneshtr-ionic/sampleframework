SELECT CASE WHEN EXISTS (
        SELECT 1
        FROM Application_Settings
        CROSS APPLY OPENJSON(Setting_Value, '$.clientProducts')
        WHERE Setting_Id = 42 AND value = 'lxp'
    ) THEN 1 ELSE 0 END