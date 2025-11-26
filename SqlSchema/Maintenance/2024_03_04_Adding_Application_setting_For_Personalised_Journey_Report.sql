DECLARE @isPersonalisedJourneyEnabled BIT = ISNULL((
    SELECT 
        JSON_VALUE(Setting_value, '$.journeyFeatureConfiguration.isAdaptiveJourneyEnabled') 
    FROM Application_Settings 
    WHERE Setting_id = 42
), 0);

IF NOT EXISTS
(
    SELECT 
        * 
    FROM Application_Settings
    CROSS APPLY OPENJSON(Setting_Value,'$.adminReportItems') r
    WHERE 
        Setting_Id = 48 AND 
        JSON_VALUE(r.value, '$.reportId') = 'personalizedJourneyReport'
) 
BEGIN
UPDATE Application_Settings
SET Setting_Value = JSON_MODIFY(Setting_Value, 'append $.adminReportItems',
    JSON_QUERY('{
        "name": "Personalized {term_journey_1} Report",
        "iconCls": "",
        "enabled": '+ IIF(@isPersonalisedJourneyEnabled = 1, 'true', 'false') +',
        "reportViewType": "reports",
        "sectionName": "",
        "url": "https://disprzanalytics-mfe.disprz.com/#personalizedJourneyReport",
        "reportId": "personalizedJourneyReport"
    }')) 
WHERE   Setting_Id = 48 
END

GO