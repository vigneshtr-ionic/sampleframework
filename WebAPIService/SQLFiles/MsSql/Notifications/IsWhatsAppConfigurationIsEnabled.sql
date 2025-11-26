SELECT JSON_VALUE(Setting_Value, '$.whatsappProviderConfiguration.enabled') AS WhatsappEnabled
FROM Application_Settings
WHERE Setting_Id = 42;