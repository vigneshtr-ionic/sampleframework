CREATE OR ALTER           FUNCTION [dbo].[GetStandardJourneyCompletionForUser]
 ( @userId INT, @journeyId INT ) 
RETURNS DECIMAL(18,2)
AS
BEGIN
DECLARE @completionPercentage DECIMAL(18,2) = 0;

DECLARE @journeyLearningItemCount INT = (SELECT COUNT(1) FROM Journey_Mandatory_Learning WHERE Journey_Id = @journeyId)

IF(@journeyLearningItemCount > 0)
BEGIN	

DECLARE @UserItemCompletions TABLE (
		id NVARCHAR(MAX), isComplete INT
	);


INSERT INTO @UserItemCompletions
SELECT
Learning_Item_Id,
CASE 
WHEN Learning_Item_Type = 1 
THEN 
	(SELECT CASE WHEN is_complete = 1 THEN 1 ELSE 0 END From Module_audiences WHERE Module_id = CAST(Learning_Item_Id as INT) AND User_id = @userId)
WHEN Learning_Item_Type = 2 
THEN
	(SELECT CASE WHEN is_complete = 1 THEN 1 ELSE 0 END From Artifact_Audiences aa
	INNER JOIN Artifacts a ON aa.artifact_id = a.Artifact_Id
	WHERE a.id = CAST(Learning_Item_Id as INT) AND aa.User_id = @userId)
WHEN Learning_Item_Type = 4
THEN
	(SELECT CASE WHEN Evaluation_Status = 1 THEN 1 ELSE 0 END From Evaluation_Audiences WHERE Evaluation_Run_Id = CAST(Learning_Item_Id as INT) AND Evaluator_User_Id = @userId  AND Evaluatee_User_Id = @userId)
END
FROM Journey_Mandatory_Learning  WHERE Journey_Id = @journeyId

	DECLARE @journeyItemsCompletedCount INT = 
	(
		SELECT SUM(isComplete) FROM @UserItemCompletions
	)

	SET @completionPercentage =  @journeyItemsCompletedCount/@journeyLearningItemCount
END

return @completionPercentage * 100
END
GO