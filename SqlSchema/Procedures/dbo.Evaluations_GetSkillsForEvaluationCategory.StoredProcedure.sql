CREATE OR ALTER PROCEDURE Evaluations_GetSkillsForEvaluationCategory
	@evaluationId INT,
	@evaluationCategory INT,
	@evaluationRunId INT
AS

BEGIN
	DECLARE @EVALUATION_TYPE__FEEDBACK INT = 2
	DECLARE @IsLxpClient BIT = dbo.IsLxpClient()

	SELECT
		Skills.Skill_ID AS SkillId,
		Skill_Name AS SkillName,
		Skill_Image_URL AS SkillImageUrl,
		COUNT(DISTINCT Evaluation_Questions.Evaluation_Question_Id) AS QuestionCount,
		IIF(@IsLxpClient = 1, PC.Category_Id, 0) AS CategoryId,
		IIF(@IsLxpClient = 1, PC.Category_Name, '') AS CategoryName
	FROM
		Evaluations
	INNER JOIN Evaluation_Questions on Evaluations.Evaluation_Id = Evaluation_Questions.Evaluation_Id
	INNER JOIN Skills on Evaluation_Questions.Evaluation_Skill_Id = Skills.Skill_ID
	INNER JOIN Evaluation_Aggregations on Evaluation_Aggregations.Evaluation_Id = Evaluation_Aggregations.Evaluation_Id and Evaluation_Questions.Evaluation_Question_Id = Evaluation_Aggregations.Evaluation_Question_Id
	INNER JOIN Programs P on P.Program_Id = Skills.Program_Id
	LEFT JOIN Program_Categories PC on PC.Category_Id = P.Program_Category_Id
	WHERE 
		Evaluations.Evaluation_Id = @evaluationId and Evaluation_Type = @EVALUATION_TYPE__FEEDBACK
		AND Evaluation_Questions.Evaluation_Category = @evaluationCategory
		AND Evaluation_Run_Id = @evaluationRunId
	GROUP BY
		Skills.Skill_ID,Skill_Name,Skill_Image_URL,PC.Category_Id,PC.Category_Name
END
GO