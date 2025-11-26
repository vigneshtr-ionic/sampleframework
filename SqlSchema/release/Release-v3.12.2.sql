

CREATE OR ALTER PROCEDURE Evaluations_GetQuestionsForEvaluationCategory
	@evaluationId INT,
	@evaluationCategory INT,
	@evaluationRunId INT
AS

BEGIN

	SELECT
		Evaluation_Questions.Evaluation_Id AS EvaluationId,
		Evaluation_Questions.Evaluation_Question_Id AS QuestionId,
		Evaluation_Question_Type AS QuestionType,
		ISNULL(Evaluation_Question_Sub_Type,0) AS QuestionSubType,
		Evaluation_Questions.Evaluation_Category AS EvaluationCategory,
		Evaluation_Question AS Question,
		Evaluation_Questions.Is_Mandatory AS IsMandatory,
		Points,
		Evaluation_Questions.Choices,
		Evaluation_Skill_Id AS SkillId
	FROM
		Evaluations
	INNER JOIN Evaluation_Questions ON Evaluations.Evaluation_Id = Evaluation_Questions.Evaluation_Id
	INNER JOIN Evaluation_Aggregations ON Evaluation_Aggregations.Evaluation_Id = Evaluation_Aggregations.Evaluation_Id 
		AND Evaluation_Questions.Evaluation_Question_Id = Evaluation_Aggregations.Evaluation_Question_Id
	WHERE 
		Evaluations.Evaluation_Id = @evaluationId 
		AND Evaluation_Type = 2
		AND Evaluation_Questions.Evaluation_Category = @evaluationCategory
		AND Evaluation_Run_Id = @evaluationRunId
		AND Aggregation_Type = 1

END

GO
---- End of Script 1


UPDATE Constants_Notification_Types 
SET Notification_Description = 'Manager receives a request for career development from their reportee',
Notification_Text = '{0} has requested for career development to the role "{1}"'
WHERE Notification_Type_Id = 79 AND Notification_Type_Name ='CAREER_PROGRESSION_REQUEST'

UPDATE Constants_Notification_Types 
SET Notification_Description = 'Learner receives an approval notification for their career development request' ,
Notification_Text = 'Your career development request has been accepted.'
WHERE Notification_Type_Id = 80 AND Notification_Type_Name ='CAREER_PROGRESSION_APPROVAL'

UPDATE Constants_Notification_Types 
SET Notification_Description = 'Learner receives a rejection notification of their career development request',
Notification_Text = 'Your career development request has been rejected. '
WHERE Notification_Type_Id = 81 AND Notification_Type_Name ='CAREER_PROGRESSION_REJECTION'
GO
---- End of Script 2


SET IDENTITY_INSERT Constants_Notification_Types ON
GO

IF NOT EXISTS (SELECT * FROM constants_Notification_Types Where Notification_Type_Id = 90 AND Notification_Type_Name ='LEARNER_REPORT_NSFWCONTENT' )
BEGIN
    INSERT INTO constants_Notification_Types(Notification_Type_Id,Notification_Type_Name,Notification_Text,MetaData,Locale_Settings,Is_Enabled,Notification_Description)
    VALUES(90,'LEARNER_REPORT_NSFWCONTENT',N'{0} has been reported. Please review',null,null,1,'Learner has submitted an appeal regarding a specific course marked as NSFW')
END

SET IDENTITY_INSERT Constants_Notification_Types OFF
GO
---- End of Script 3


GO
UPDATE OJT SET PassSetting_Meta_Data = JSON_MODIFY(PassSetting_Meta_Data,'$.retryAttemptsCount',CAST(-1 AS INT))
WHERE JSON_VALUE(PassSetting_Meta_Data,'$.retryAttemptsCount') is null

IF COL_LENGTH('OJT_Attempts','Pass_Criteria_Result') is null
BEGIN
  ALTER TABLE OJT_Attempts ADD Pass_Criteria_Result bit null
END

GO

Update OA SET Pass_Criteria_Result= 
		CASE WHEN CAST(JSON_VALUE(O.PassSetting_Meta_Data,'$.isGrading') AS bit) = 1 
			THEN
				CASE 
					WHEN  OA.Score >= (CAST(JSON_VALUE(O.PassSetting_Meta_Data,'$.passCriteria') AS decimal(18,2))/100) * totalScore.Total 
						THEN 1 
						ElSE 0 
				END
	ELSE null		
END
from 
OJT_Attempts OA 
JOIN OJT O on O.OJT_Id = OA.OJT_ID
JOIN Evaluations E on E.Evaluation_Entity_Id = O.OJT_Id 
OUTER APPLY 
(
	Select SUM(EQ.Points) as Total From Evaluation_Questions EQ
	where E.Evaluation_Type = 5 and EQ.Evaluation_Id = E.Evaluation_Id
)totalScore
Where  E.Evaluation_Type = 5

GO

---- End of Script 4
