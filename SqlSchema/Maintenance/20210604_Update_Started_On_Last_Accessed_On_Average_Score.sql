Update ma SET
ma.Started_On = (select min(Start_Time) from Learner_Activity_Analytics
				JOIN Module_Activities_Mapping ON Learner_Activity_Analytics.Activity_Id = Module_Activities_Mapping.Activity_ID
				WHERE Module_Activities_Mapping.Module_ID = ma.Module_ID AND Learner_Activity_Analytics.User_Id = ma.User_Id),
ma.Last_Accessed_On = (select max(End_Time) from Learner_Activity_Analytics
				JOIN Module_Activities_Mapping ON Learner_Activity_Analytics.Activity_Id = Module_Activities_Mapping.Activity_ID
				WHERE Module_Activities_Mapping.Module_ID = ma.Module_ID AND Learner_Activity_Analytics.User_Id = ma.User_Id),
ma.Average_Score = (select AVG(case when UserScorePercentage < - 100 then -100 when UserScorePercentage > 100 then 100 else					  UserScorePercentage end) as UserScorePercentage from ActivityScores_View inner
					join Module_Activities_Mapping on ActivityScores_View.ActivityId = Module_Activities_Mapping.Activity_Id Where ActivityScores_View.UserId = ma.User_Id AND Module_Activities_Mapping.Module_ID = ma.Module_ID group by UserId)
from Module_Audiences ma
join Modules m on ma.Module_ID = m.Module_ID
WHERE ((m.Module_Type = 1 AND m.Module_State IN (2,4)) OR (m.Module_Type = 4 AND m.Module_State IN (2,3)))
GO
