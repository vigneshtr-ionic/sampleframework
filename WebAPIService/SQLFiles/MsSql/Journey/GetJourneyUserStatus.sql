DECLARE @journeyName NVARCHAR(MAX)
SET @journeyName = (SELECT Journey_Name FROM Learner_Journeys where Journey_Id = @journeyId)
SELECT
	User_Id as userId,
	Is_Complete as isComplete,
	@journeyName as journeyName 
FROM
Journey_User_Summary
WHERE Journey_Id = @journeyId and Is_Complete = @isComplete