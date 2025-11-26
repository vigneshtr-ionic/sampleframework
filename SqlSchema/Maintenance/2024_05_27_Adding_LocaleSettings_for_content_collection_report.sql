WITH cteAdmReport AS
(
    SELECT Setting_Id, Setting_Value, r.[key]
    FROM Application_Settings
    CROSS APPLY OPENJSON(Setting_Value, '$.adminReportItems') r
    WHERE Setting_Id = 48
    AND JSON_VALUE(r.value, '$.reportId') = 'collectionReport'
)
UPDATE Application_Settings
SET Setting_Value = JSON_MODIFY(
    Application_Settings.Setting_Value, 
    '$.adminReportItems[' + CAST(cteAdmReport.[key] AS NVARCHAR(10)) + '].localeSettings', 
    JSON_QUERY(N'{ "name" : { "ar": "تقرير مجموعة المحتوى"} }')
)
FROM cteAdmReport
WHERE Application_Settings.Setting_Id = 48
GO




