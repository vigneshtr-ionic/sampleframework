GO

--DECLARE @moduleId INT , @userId INT
 
DROP TABLE IF EXISTS #tblModulesToCorrectData
SELECT 
	M.Module_ID AS moduleId,
	Q.Quiz_ID AS activityId,
	QP.Participant_User_Id as user_id,
	ISNULL(CAST(JSON_VALUE(Quiz_Metadata, '$.allowedDuration')as bigint),0) * 60 * 1000 AS quizTimeLimitInMins,
	QP.Timespent as timeSpentInTable
	INTO #tblModulesToCorrectData
	FROM Modules M
	JOIN Module_Activities_Mapping MAM ON MAM.Module_ID = M.Module_Id
	JOIN Quizzes Q ON Q.Quiz_ID = MAM.Activity_ID
	JOIN Quiz_Participants QP on QP.Quiz_ID = Q.Quiz_ID
	WHERE ISJSON(Q.Quiz_Metadata) = 1 
		  AND Quiz_Metadata IS NOT NULL
		  AND JSON_VALUE(Quiz_Metadata, '$.allowedDuration') > 0
		  AND M.Module_Type = 1
		  AND QP.Timespent  > ISNULL(CAST(JSON_VALUE(Quiz_Metadata, '$.allowedDuration')as bigint),0) * 60 * 1000 

UPDATE   QP SET QP.Timespent = tblMTCD.quizTimeLimitInMins
FROM Quiz_Participants QP
JOIN #tblModulesToCorrectData tblMTCD on tblMTCD.activityId = QP.Quiz_ID AND tblMTCD.user_id = QP.Participant_User_Id


DROP TABLE IF EXISTS #tblFinalizedTimeSpent

CREATE TABLE #tblFinalizedTimeSpent 
(
Module_Id INT,
User_Id INT,
Accessed_Activities_Count INT,
Activities_Total_Time_Spent_Mins INT
)


DECLARE @tblModuleActivityIds TABLE(Module_Id INT,Activity_Id INT, Is_Mandatory BIT,groupId varchar(100));
	INSERT INTO @tblModuleActivityIds
	SELECT  DISTINCT   MAP.Module_ID, MAP.Activity_ID, ACT.Is_Mandatory,JSON_VALUE(Mapping_Meta_Data,'$.groupId') as groupId
	FROM        Module_Activities_Mapping MAP
	INNER JOIN  Activities ACT ON ACT.Activity_ID = MAP.Activity_ID
	JOIN #tblModulesToCorrectData on #tblModulesToCorrectData.moduleId  = MAP.Module_ID;
	
		INSERT INTO #tblFinalizedTimeSpent
			SELECT	
			IDS.Module_Id,
			ANALS.User_Id,
			COUNT(DISTINCT IDS.groupId) AS Accessed_Activities_Count,
			CASE
				WHEN SUM(COALESCE(QP.Timespent/1000, ANALS.timeDiff)) / 60 = 0 THEN 1
				ELSE SUM(COALESCE(QP.Timespent/1000, ANALS.timeDiff)) / 60
			END AS Activities_Total_Time_Spent_Mins
		FROM @tblModuleActivityIds IDS  
		JOIN (
			SELECT 
				ANALS.User_Id,
				ANALS.Activity_Id,
				SUM(DATEDIFF(SECOND, Start_Time, End_Time)) AS timeDiff,
				MIN(Start_Time) as Started_On,
				MAX(Start_Time) as Last_Accessed_On
			FROM Learner_Activity_Analytics ANALS
			GROUP BY ANALS.User_Id, ANALS.Activity_Id
		) ANALS ON IDS.Activity_Id = ANALS.Activity_Id
		LEFT JOIN Quiz_Participants QP ON QP.Quiz_ID = ANALS.Activity_Id AND QP.Participant_User_Id = ANALS.User_Id
		GROUP BY IDS.Module_Id,ANALS.User_Id


	UPDATE   MA SET MA.Cumulative_Time_Spent = fts.Activities_Total_Time_Spent_Mins
	FROM Module_Audiences MA
	JOIN #tblModulesToCorrectData on #tblModulesToCorrectData.moduleId =  MA.Module_ID AND #tblModulesToCorrectData.user_id = MA.User_Id
	JOIN #tblFinalizedTimeSpent fts on fts.Module_Id = #tblModulesToCorrectData.moduleId AND fts.User_Id = #tblModulesToCorrectData.user_id
	
GO