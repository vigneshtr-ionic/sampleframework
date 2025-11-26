DECLARE @isTimePeriodFilterApplied bit  = CASE WHEN @fromTimePeriod IS NOT NULL AND @toTimePeriod IS NOT NULL THEN 1 ELSE 0 END
SELECT 
	ma.Module_ID as moduleId, 
	ma.Completed_On as completedOn, 
	m.Module_Name as moduleName, 
	m.Module_Metadata as metaData
FROM Module_Audiences ma
INNER JOIN Modules m ON ma.Module_ID = m.Module_ID
WHERE ma.User_Id = @userId AND ma.Is_Complete = 1
AND (@isTimePeriodFilterApplied = 0 
OR (ma.Completed_On > @fromTimePeriod AND ma.Completed_On < @toTimePeriod))