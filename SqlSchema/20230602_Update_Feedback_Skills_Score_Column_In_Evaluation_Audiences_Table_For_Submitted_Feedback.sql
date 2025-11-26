UPDATE EA
SET EA.Feedback_Skills_Score = S.feedbackSkillsScore
FROM Evaluation_Audiences EA
JOIN Evaluations E ON E.Evaluation_Id = EA.Evaluation_Id AND E.Evaluation_Type = 2
OUTER APPLY 
	(
	SELECT 
		(SELECT 
			EQ.Evaluation_Skill_Id AS skillId, dbo.SkillScoring_Get360AssessmentsScoreForUserSkill(EA.Evaluatee_User_Id, EQ.Evaluation_Skill_Id, ISNULL(EA.Evaluation_Id, 0), ISNULL(EA.Evaluation_Run_Id, 0)) AS score
		FROM Evaluation_Questions EQ 
		JOIN Evaluations E ON E.Evaluation_Id = EQ.Evaluation_Id AND E.Evaluation_Type = 2
		WHERE 
			EQ.Evaluation_Id = EA.Evaluation_Id 
		GROUP BY EQ.Evaluation_Skill_Id
		FOR JSON PATH) AS feedbackSkillsScore
	) S
WHERE 
	EA.Evaluation_Status = 1
GO