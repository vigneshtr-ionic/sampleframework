CREATE OR ALTER PROCEDURE Evaluations_GetEvaluteesForEvaluationCategory
@userId INT,
@evaluationId INT,
@evaluationRunId INT,
@evaluationCategory INT
AS

BEGIN

DECLARE @ColumnEncrytpionEnabled NVARCHAR(50)
SET @ColumnEncrytpionEnabled = (SELECT JSON_VALUE(Setting_Value,'$.piiDataEncyrpted') From Application_Settings Where Setting_Id = 41)

select
Evaluatee_User_Id as EvaluteeUserId,
User_Name as EvaluteeUserName,
 Display_Name as EvaluteeName,
Profile_Pic as EvaluteeImage,
(
	select
	Evaluation_Response_Id as EvaluationResponseId,
	Evaluation_Responses.Evaluation_Id as EvaluationId,
	Evaluation_Run_Id as EvaluationRunId,
	Evaluator_User_Id as EvaluatorUserId,
	Evaluatee_User_Id as EvaluteeUserId,
	Evaluation_Responses.Evaluation_Question_Id as EvaluationQuestionId,
	Evaluation_Responses.Points,
	Evaluation_Questions.Points as TotalPoints,
	Yes_Or_No as YesOrNo,
	Choice,
	Response_Text as ResponseText,
	Evaluation_Skill_Id as SkillId
	from
	Evaluation_Responses
	inner join Evaluation_Questions on Evaluation_Responses.Evaluation_Id = Evaluation_Questions.Evaluation_Id and Evaluation_Responses.Evaluation_Question_Id = Evaluation_Questions.Evaluation_Question_Id
	where Evaluation_Responses.Evaluation_Id = @evaluationId
	and Evaluation_Run_Id = @evaluationRunId
	and Evaluator_User_Id = @userId
	and Evaluatee_User_Id = Evaluation_Audiences.Evaluatee_User_Id
	FOR JSON PATH
) as Responses
from
Evaluations
inner join Evaluation_Runs on Evaluations.Evaluation_Id = Evaluation_Runs.Evaluation_Id
inner join Evaluation_Audiences on Evaluations.Evaluation_Id = Evaluation_Audiences.Evaluation_Id and Evaluation_Runs.Evaluation_Run_Id = Evaluation_Audiences.Evaluation_Run_Id
inner join Users on Evaluation_Audiences.Evaluatee_User_Id = Users.User_Id
where 
Evaluations.Evaluation_Id = @evaluationId and 
Evaluation_Audiences.Evaluation_Run_Id = @evaluationRunId and
Evaluator_User_Id = @userId and 
Evaluation_Type = 2
and Evaluation_Category = @evaluationCategory
and 
((Evaluation_Runs.Evaluation_End_Date is null and (Evaluation_Audiences.Evaluation_End_Date is null or GETUTCDATE() <= Evaluation_Audiences.Evaluation_End_Date))
or GETUTCDATE() <= Evaluation_Runs.Evaluation_End_Date)

END

GO