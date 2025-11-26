INSERT INTO application_settings (Setting_Id, Setting_Name, Setting_Value)
SELECT 
    49 AS Setting_Id,
    'Display Timezone' AS Setting_Name,
    Setting_Value
FROM 
    application_settings
WHERE 
    Setting_Id = 13;

GO