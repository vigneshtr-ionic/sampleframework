Update lac 
set lac.Activity_Score = CASE 
WHEN a.Activity_Type_ID = 3
	THEN (Select top 1 UserScorePercentage from QuizScore_View Where UserId = lac.User_Id and ActivityId = lac.Activity_Id)
WHEN a.Activity_Type_ID = 2
	THEN 
	(Select top 1 UserScorePercentage from Assignment_Grades_View Where UserId =  lac.User_Id and ActivityId = lac.Activity_Id)
WHEN a.Activity_Type_ID = 6 AND a.Activity_Meta_Information like '%thetrainingarcade.com%'
	THEN 
	(Select top 1 UserScorePercentage from TGAScore_View Where UserId = lac.User_Id and ActivityId = lac.Activity_Id)
END
from Learner_Activity_Completion lac
JOIN Activities a on lac.Activity_Id = a.Activity_ID
WHERE a.Activity_Type_ID IN (2,3,6)
GO