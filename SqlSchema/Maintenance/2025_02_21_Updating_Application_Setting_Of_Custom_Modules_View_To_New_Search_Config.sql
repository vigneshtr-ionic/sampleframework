
DECLARE @widgetKey INT, @skillId INT, @canExcludeEnrolledModules BIT;
SELECT 
    @widgetKey = [key],
    @skillId = ISNULL(JSON_VALUE(ws.value, '$.customModuleConfig.apiParams.skillId'), 0),
    @canExcludeEnrolledModules = ISNULL(JSON_VALUE(ws.value, '$.customModuleConfig.apiParams.toExcludeEnrolledModules'), 0)
FROM Application_Settings
OUTER APPLY OPENJSON(setting_value, '$.learnerLandingPage.default.widgets') ws
WHERE 
    Setting_Id = 34 AND 
    JSON_VALUE(ws.value, '$.componentId') = 'customModulesView';

IF(EXISTS(
    SELECT 
        1
    FROM Application_Settings
    WHERE 
        Setting_Id = 34 AND 
        JSON_VALUE(Setting_Value, '$.learnerLandingPage.default.widgets['+ CAST(@widgetKey AS VARCHAR) +'].customModuleConfig.apiToInvoke') = 'api/module/nlpSearch')

    AND @skillId > 0
)
BEGIN
    UPDATE Application_Settings
    SET Setting_Value = JSON_MODIFY(Setting_Value, '$.learnerLandingPage.default.widgets['+ CAST(@widgetKey AS VARCHAR) +'].customModuleConfig.apiToInvoke', '')
    WHERE Setting_Id = 34

    UPDATE Application_Settings
    SET Setting_Value = JSON_MODIFY(setting_value, '$.learnerLandingPage.default.widgets['+ CAST(@widgetKey AS VARCHAR) +'].customModuleConfig.apiBody', JSON_QUERY(N'{
        "term": "",
        "sortBy": "relevance",
        "sortDirection": "asc",
        "includeFacets": false,
        "filters": [
            {
                "fieldName": "type",
                "options": [
                    {
                        "type": "normal",
                        "label": "modules",
                        "value": "module"
                    }
                ],
                "searchTerm": "",
                "isTruncated": false
            },
            {
                "fieldName": "skill_ids",
                "options": [
                    {
                        "type": "normal",
                        "value": "cs-'+ CAST(@skillId AS VARCHAR) +'"
                    }
                ],
                "searchTerm": "",
                "isTruncated": false
        }],
        "excludeEnrolledModules": '+ IIF(@canExcludeEnrolledModules = 1, 'true', 'false') + ',
        "excludeRetiredModules": true
    }'))
    WHERE Setting_Id = 34
END
GO
