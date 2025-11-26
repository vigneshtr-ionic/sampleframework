UPDATE Activities
SET
    Activity_Name = CASE WHEN :updateActivityName = TRUE THEN :activityName ELSE Activity_Name END,
    Is_Downloadable = CASE WHEN :updateIsDownloadable = TRUE THEN :isDownloadable ELSE Is_Downloadable END,
    Is_Mandatory = CASE WHEN :updateIsMandatory = TRUE THEN :isMandatory ELSE Is_Mandatory END,
    Updated_On = NOW()
WHERE Activity_ID IN (
    SELECT unnest(string_to_array(:activityIds, ', ')::int[])
);