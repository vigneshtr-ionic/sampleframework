ALTER VIEW [dbo].[QuizScore_View] AS      

WITH ctePassCriteriaForActivity AS
(
	SELECT Activity_Id,
	passCriteria
	FROM Activities
	CROSS APPLY OPENJSON(Activity_Meta_Information, '$' ) 
	WITH (passCriteria int '$.passCriteria')
	WHERE Activity_Type_Id = 3 and Activity_Meta_Information != ''
),
cteQuizPointsForDifficultyLevel AS
(
	SELECT Activity_Id,
	difficultyLevelId,
	positivePoints,
	negativePoints
	FROM Activities
	CROSS APPLY OPENJSON(Activity_Meta_Information, '$.markingScheme' )
	WITH (difficultyLevelId int '$.difficultyLevelId',positivePoints decimal '$.positivePoints',negativePoints decimal '$.negativePoints')
	WHERE Activity_Type_Id = 3 and Activity_Meta_Information != ''
),
cteQuestionScore AS
(
	SELECT Activity_Id,
	(select positivePoints from cteQuizPointsForDifficultyLevel where cteQuizPointsForDifficultyLevel.Activity_Id = Activities.Activity_Id
	and difficultyLevelId = Quiz_Question_Objects.Difficulty_Level) as Score
	FROM Activities
	INNER JOIN Quiz_Question_Objects on Activities.Activity_Id = Quiz_Question_Objects.Quiz_Id
	WHERE Activity_Type_Id = 3 and Activity_Meta_Information != ''
),
cteAggregateScore AS
(
	select Activity_Id,SUM(score) as score from cteQuestionScore group by Activity_Id
)
SELECT Activity_Id  as ActivityId,
User_Id as UserId,
SUM(Score) as UserScore,
SUM(QuestionScore) as QuestionTotalScore,
CASE WHEN SUM(QuestionScore) > 0
THEN
	SUM(Score)/SUM(QuestionScore)*100 
ELSE
	SUM(Score)
END AS UserScorePercentage,
CASE WHEN SUM(QuestionScore) > 0
THEN
(
	CASE WHEN (SUM(Score)/SUM(QuestionScore)*100) >=
	(select passCriteria from ctePassCriteriaForActivity where Activity_Id = a.Activity_Id)
	THEN 'Pass' ELSE 'Fail' END 
)
ELSE
	'Pass'
END
as Result,
SUM(cast(Is_Correct as int)) as CorrectCount,
(select Count(Question_No) from Quiz_Question_Objects where Quiz_Id = a.Activity_Id) as QuestionCount
FROM
(
		SELECT 
		Activities.Activity_Id,
		Participant_User_Id as User_Id,
		Quiz_Participant_Answers.Question_No,
		(
		select positivePoints from cteQuizPointsForDifficultyLevel where cteQuizPointsForDifficultyLevel.Activity_Id = Activities.Activity_Id
		and difficultyLevelId = Quiz_Question_Objects.Difficulty_Level
		) as QuestionScore,
		CASE WHEN Is_Correct = 1
		THEN 
		(
		select positivePoints from cteQuizPointsForDifficultyLevel where cteQuizPointsForDifficultyLevel.Activity_Id = Activities.Activity_Id
		and difficultyLevelId = Quiz_Question_Objects.Difficulty_Level
		)
		ELSE
		(
		select negativePoints from cteQuizPointsForDifficultyLevel where cteQuizPointsForDifficultyLevel.Activity_Id = Activities.Activity_Id
		and difficultyLevelId = Quiz_Question_Objects.Difficulty_Level
		)
		END as score,
		Is_Correct

		FROM Activities  
		INNER JOIN Quiz_Question_Objects ON Activities.Activity_ID = Quiz_Question_Objects.Quiz_Id
		INNER JOIN Quiz_Participant_Answers ON Activities.Activity_ID = Quiz_Participant_Answers.Quiz_Id and Quiz_Question_Objects.Question_No = Quiz_Participant_Answers.Question_No 
		WHERE Activities.Activity_Type_ID = 3
)a group by Activity_Id,User_Id 



GO


