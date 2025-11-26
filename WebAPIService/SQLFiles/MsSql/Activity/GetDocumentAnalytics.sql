DECLARE @allowedUserCount INT;
DECLARE @adminUserId INT = @userId;

CREATE TABLE #tblAllowedUserIds (
    userId INT
);

INSERT INTO #tblAllowedUserIds
SELECT User_Id
FROM dbo.GetAllowedUserIdsForAdminAccess(@adminUserId);

SET @allowedUserCount = (SELECT COUNT(userId) FROM #tblAllowedUserIds);

IF (@allowedUserCount = 0)
BEGIN
    INSERT INTO #tblAllowedUserIds
    SELECT User_Id
    FROM Learner_Activity_Analytics
    WHERE Activity_Id IN (SELECT value FROM string_split(@activityIds, ','));
END;

DECLARE @isNewTimeSpentReportEnabled BIT
SET @isNewTimeSpentReportEnabled = (SELECT 
										CAST(ISNULL(JSON_VALUE(Setting_value,'$.selfpacedModuleConfig.isNewTimeSpentReportEnabled'),0) AS BIT) 
									FROM Application_Settings 
									where Setting_Id= 44)

SELECT DISTINCT
    Learner_Activity_Analytics.User_ID as userId,
    Learner_Activity_Analytics.Activity_ID as activityId,
    CAST(pageViews.[key] as INT) as pageIndex,
    CASE 
		WHEN @isNewTimeSpentReportEnabled = 1 AND lac.Is_Complete = 1 AND Learner_Activity_Analytics.Start_Time > lac.Completed_On THEN 0
		ELSE CAST(value AS INT)
	END as viewedTime,
    JSON_VALUE(Mapping_Meta_Data,'$.contentLanguage') as contentLanguage
FROM
    Learner_Activity_Analytics
JOIN
    Module_Activities_Mapping mam ON Learner_Activity_Analytics.Activity_Id = mam.Activity_Id
JOIN
    #tblAllowedUserIds ON Learner_Activity_Analytics.User_Id = #tblAllowedUserIds.userId
LEFT JOIN
	Learner_Activity_Completion lac ON lac.Activity_Id = Learner_Activity_Analytics.Activity_Id and lac.User_Id = Learner_Activity_Analytics.User_Id
CROSS APPLY
    OPENJSON(Meta_data) as pageViews
WHERE
    Learner_Activity_Analytics.Activity_Id IN (SELECT value FROM string_split(@activityIds, ','))
    AND Meta_Data != '';
