SELECT Setting_Value::JSONB -> 'whatsappProviderConfiguration' ->> 'enabled' AS WhatsappEnabled
FROM Application_Settings
WHERE Setting_Id = 42;
