update Application_Settings 
set Setting_Value = JSON_MODIFY(Setting_Value, '$.webEntitlements.selfpacedModuleThemes', JSON_QUERY('[]'))
where setting_Id = 33

-- For new prod themes run below on client DB

--update Application_Settings 
--set Setting_Value = JSON_MODIFY(Setting_Value, '$.webEntitlements.selfpacedModuleThemes', JSON_QUERY('[{ "themeId": 1, "themeName": "Car Theme" }, { "themeId": 2, "themeName": "Space Theme" }, { "themeId": 3, "themeName": "Monkey Theme" }]'))
--where setting_Id = 33

GO 
