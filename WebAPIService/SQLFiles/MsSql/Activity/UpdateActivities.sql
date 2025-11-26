UPDATE Activities 
SET
    Activity_Name = CASE WHEN ISNULL(CAST(@updateActivityName AS BIT),0) = 1 THEN @activityName ELSE Activity_Name END,
    Is_Downloadable = CASE WHEN ISNULL(CAST(@updateIsDownloadable AS BIT),0) = 1 THEN CAST(@isDownloadable AS BIT) ELSE Is_Downloadable END,
    Is_Mandatory = CASE WHEN ISNULL(CAST(@updateIsMandatory AS BIT),0) = 1 THEN CAST(@isMandatory AS BIT) ELSE Is_Mandatory END,
    Updated_On = GETUTCDATE()
WHERE Activity_ID IN (select value from STRING_SPLIT(@activityIds,','))
