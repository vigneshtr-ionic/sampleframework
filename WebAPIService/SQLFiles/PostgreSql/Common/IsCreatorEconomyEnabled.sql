SELECT 
    COALESCE((Setting_Value::JSONB -> 'webEntitlements' ->> 'isCreatorEconomyEnabled')::boolean, false) 
	AS isCreatorEconomyEnabled
FROM 
    Application_Settings
WHERE 
    Setting_Id = @settingId
    AND Setting_Value::JSONB -> 'webEntitlements' IS NOT NULL
    AND jsonb_typeof(Setting_Value::JSONB -> 'webEntitlements') <> ''
