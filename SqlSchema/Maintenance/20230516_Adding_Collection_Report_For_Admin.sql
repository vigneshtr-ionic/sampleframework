DECLARE @isContentCollectionEnabled BIT = (SELECT Cast(Json_value(setting_value,
               '$.webEntitlements.ContentCollectionConfiguration.isEnabled'
               ) AS BIT)
   FROM   application_settings
   WHERE  setting_id = 33)

IF NOT EXISTS(SELECT * FROM Application_Settings
 CROSS APPLY OPENJSON(Setting_Value,'$.adminReportItems') r
 WHERE Setting_Id = 48
 AND JSON_VALUE(r.value, '$.reportId') = 'collectionReport') 
BEGIN
UPDATE application_settings
SET    setting_value = Json_modify(setting_value, 'append $.adminReportItems',
                            JSON_QUERY('{
                              "name": "Content Collection Report",
                              "iconCls": "",
                              "enabled": '+IIF (@isContentCollectionEnabled = 1,'true','false')+',
                              "reportViewType": "reports",
                              "sectionName": "",
                              "url": "https://disprzanalytics-mfe.disprz.com/#collectionReport",
                              "reportId": "collectionReport"
                            }')) 
WHERE  setting_id = 48 
END