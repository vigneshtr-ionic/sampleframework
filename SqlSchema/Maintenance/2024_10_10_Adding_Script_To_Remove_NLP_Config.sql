Update application_settings
SET Setting_value = JSON_MODIFY(Setting_value, '$.searchServiceName', NULL)
Where setting_id = 39
GO

Update application_settings
SET Setting_value = JSON_MODIFY(Setting_value, '$.indexName', NULL)
Where setting_id = 39
GO

Update application_settings
SET Setting_value = JSON_MODIFY(Setting_value, '$.searchServiceQueryApiKey', NULL)
Where setting_id = 39
GO