-- Script to update the Cumulative timespent as 1 if the existing time is < 1 --

CREATE TABLE #tblModuleActivityAnalytics
(
  userId INT,
  moduleId INT,
  cumulativeTimeSpent INT
)

DECLARE @cumulativeTimeCursor CURSOR;
DECLARE @userId INT;
DECLARE @moduleId INT;
DECLARE @timeSpent INT;


INSERT INTO #tblModuleActivityAnalytics
SELECT ANALS.User_Id as userId,mam.Module_ID as moduleId,
SUM(DATEDIFF(SECOND, Start_Time, End_Time)) AS cumulativeTimeSpent FROM Learner_Activity_Analytics ANALS
INNER JOIN  Module_Activities_Mapping mam on mam.Activity_ID = ANALS.Activity_Id
INNER JOIN Modules m on mam.Module_ID = m.Module_ID
WHERE m.Module_Type = 1 -- Only for selfpaced
GROUP BY ANALS.User_Id,mam.Module_ID 

SET @cumulativeTimeCursor = CURSOR FOR
 Select * from #tblModuleActivityAnalytics where cumulativeTimeSpent > 0 AND cumulativeTimeSpent < 60
  OPEN @cumulativeTimeCursor 
    FETCH NEXT FROM @cumulativeTimeCursor 
		INTO @userId,@moduleId,@timeSpent
		WHILE @@FETCH_STATUS = 0
    BEGIN
			UPDATE Module_Audiences SET Cumulative_Time_Spent = 1
			WHERE Module_ID = @moduleId AND User_Id = @userId AND Cumulative_Time_Spent = 0

      FETCH NEXT FROM @cumulativeTimeCursor 
      INTO @userId,@moduleId,@timeSpent
    END; 

    CLOSE @cumulativeTimeCursor ;
    DEALLOCATE @cumulativeTimeCursor;

-- Script to update the Cumulative timespent as 1 if the existing time is < 1 --