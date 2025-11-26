/****** Object:  View [dbo].[FlashCard_Analytics_By_User_View]    Script Date: 26-03-2019 18:49:10 ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

CREATE VIEW [dbo].[FlashCard_Analytics_By_User_View] AS      

SELECT	CONCAT(u.First_Name, ' ', u.Last_Name) User_Full_Name,
		ts.Started_On,
		lc.completed_on Completed_On,
		ts.Total_Time_Spent,
		q.Score,
		a.Activity_Id,
		u.User_Id
FROM users u
INNER JOIN (
	SELECT	SUM(Time_Spent) Total_Time_Spent,
			MIN(Started_On) Started_On,
			activity_id,
			user_id
	FROM (
		SELECT	MAX(CAST(Value as bigint)) Time_Spent,
				MIN(Start_Time) Started_On,
				a.activity_id,
				user_id, 
				[KEY]
		FROM Learner_Activity_analytics la
		INNER JOIN activities a on a.activity_id = la.activity_id
		CROSS APPLY
		OPENJSON(Meta_Data,'$')
		WHERE ISJSON(Meta_Data) = 1
		AND a.activity_type_id = 12
		GROUP BY a.activity_id, user_id, [KEY]
	) la GROUP BY Activity_ID, User_Id
) ts on ts.user_id = u.user_id
INNER JOIN activities a on a.activity_id = ts.activity_id
LEFT JOIN Learner_Activity_Completion lc on ts.Activity_Id = lc.Activity_Id AND ts.User_Id = lc.User_Id
LEFT JOIN (
	SELECT	SUM(CONVERT(INT, ISNULL(JSON_VALUE(qr.user_response_metadata, '$.score'), 0))) score,
			qr.user_id,
			qc.question_context_type, 
			qc.question_context_id activity_id
	FROM question_collection qc
	INNER JOIN Question_User_Responses qr on qc.Question_Id = qr.Question_Id
	WHERE qc.question_context_type = 3
	GROUP BY qr.user_id, qc.question_context_type, qc.question_context_id
) q on q.user_id = u.user_id AND ts.activity_id = q.activity_id

GO


