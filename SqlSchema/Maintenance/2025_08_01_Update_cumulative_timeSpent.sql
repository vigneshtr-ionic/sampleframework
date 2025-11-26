  DROP table if exists #moduleCumulativeUpdate
  SELECT * INTO #moduleCumulativeUpdate
	 FROM (
	  SELECT 
			ma.Completed_On, 
			ma.module_id, 
			ma.user_id, 
			ma.Cumulative_Time_Spent,
			SUM(DATEDIFF(MINUTE, laa.Start_Time, laa.End_Time)) AS TotalTimeSpent
		FROM Module_Audiences ma
		JOIN modules m ON m.module_id = ma.Module_ID
		JOIN Module_Activities_Mapping mam ON mam.Module_ID = ma.Module_ID
		JOIN Learner_Activity_Analytics laa ON laa.Activity_ID = mam.Activity_ID 
			AND laa.User_Id = ma.User_Id
		JOIN Learner_Activity_Completion lac ON lac.Activity_Id = mam.Activity_ID 
			AND lac.User_Id = ma.User_Id
		WHERE 
			ma.Is_Complete = 1 
			AND m.Module_Type = 1
			AND laa.Start_Time < lac.Completed_On
			--AND lac.Completed_On > '2025-01-01 00:00:00.000'
		GROUP BY 
			ma.Completed_On, 
			ma.module_id, 
			ma.user_id, 
			ma.Cumulative_Time_Spent
		) tbl
		WHERE Cumulative_Time_Spent = 1 
		and TotalTimeSpent > Cumulative_Time_Spent


		--select * from #moduleCumulativeUpdate
DECLARE @totalCount INT = (
                              SELECT Count(*)
                              FROM #moduleCumulativeUpdate
                          )

DECLARE @offset INT = 0,
        @PageSize INT = 5000,
        @CurrentBatch INT = 1;

WHILE @offset < @totalCount
BEGIN

    ;WITH ModuleCumulativeUpdate
     AS (SELECT * FROM #moduleCumulativeUpdate 
         ORDER BY Module_Id, User_ID 
         OFFSET @Offset ROWS FETCH NEXT @PageSize ROWS ONLY
        )

	UPDATE ma 
	SET ma.Cumulative_Time_Spent = mcu.TotalTimeSpent
	from Module_Audiences ma 
	join ModuleCumulativeUpdate mcu on ma.Module_ID = mcu.Module_ID and ma.User_Id = mcu.User_Id

	PRINT 'Cumulative Updated Batch: ' + CAST(@CurrentBatch AS VARCHAR(10));
    SET @CurrentBatch += 1;
    SET @Offset += @PageSize;

   

END