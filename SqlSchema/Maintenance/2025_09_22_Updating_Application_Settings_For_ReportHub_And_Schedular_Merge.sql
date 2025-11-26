DECLARE @hideSchedulerForSubAdmin BIT = ISNULL((
    SELECT
        JSON_VALUE(value, '$.hideForSubAdmin')
    FROM Application_Settings
    CROSS APPLY OPENJSON(Setting_Value,'$.adminReportItems') w
    WHERE Setting_Id = 48 AND JSON_VALUE(w.value, '$.reportId') = 'schedulerReport'
), 0);

UPDATE Application_Settings
SET Setting_Value = JSON_MODIFY(Setting_Value, '$.hideSchedulerForSubAdmin', @hideSchedulerForSubAdmin)
WHERE Setting_Id = 48;
GO

DECLARE @json NVARCHAR(MAX) = N'[]';

;WITH SchedularReportFiltered AS (
    SELECT
        w.[value]
    FROM Application_Settings
    CROSS APPLY OPENJSON(Setting_Value,'$.adminReportItems') w
    WHERE Setting_Id = 48 AND JSON_VALUE(w.value, '$.reportId') <> 'schedulerReport'
),
ReportHubUrlModified AS (
    SELECT
        CASE
            WHEN JSON_VALUE(value, '$.reportId') = 'reporthub' THEN
                JSON_MODIFY(
                    value,
                    '$.url',
                    LEFT(JSON_VALUE(value, '$.url'), CHARINDEX('#', JSON_VALUE(value, '$.url'))) + 'report-hub-and-scheduler'
                )
            ELSE value
        END as value
    FROM SchedularReportFiltered
)
SELECT 
    @json = JSON_MODIFY(@json, 'append $', JSON_QUERY(value)) 
FROM ReportHubUrlModified

UPDATE Application_Settings
SET Setting_Value = JSON_MODIFY(Setting_Value, '$.adminReportItems', JSON_QUERY(REPLACE(@json, '\/', '/')))
WHERE Setting_Id = 48;
GO