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