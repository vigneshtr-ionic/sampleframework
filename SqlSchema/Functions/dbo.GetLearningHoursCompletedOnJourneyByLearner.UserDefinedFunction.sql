CREATE OR ALTER   FUNCTION [dbo].[GetLearningHoursCompletedOnJourneyByLearner]
 ( @userId INT, @journeyId INT ) 
RETURNS DECIMAL(18,2)
AS
BEGIN
DECLARE @timeSpent DECIMAL(18,2) = 0;

DECLARE @journeyLaunchedDate DATETIME = (SELECT JSON_VALUE(Journey_MetaData,'$.publishedOn') FROM Learner_Journeys where Journey_Id = @journeyId)

DECLARE @UsersSkillsTimeSpent TABLE (
		Skill_ID int, TimeSpent DECIMAL(18,2), TargetLearning DECIMAL(18,2)
	);

INSERT INTO @UsersSkillsTimeSpent
SELECT JSP.Skill_Id, 
dbo.GetLearningHoursCompletedOnSkillByLearner(@userId, JSP.Skill_Id,@journeyLaunchedDate,1,1),-- Mins
JSE.Target_Learning_Hours*60
FROM Journey_Skills_Plan JSP
INNER JOIN Journey_Skill_Enrollments JSE ON JSP.Journey_Id = JSE.Journey_Id and JSP.Skill_Id = JSE.Skill_Id and JSE.User_Id = @userId
WHERE JSP.Journey_Id = @journeyId

SET @timeSpent = (
	SELECT SUM(CASE WHEN TimeSpent > TargetLearning THEN TargetLearning ELSE TimeSpent end ) FROM @UsersSkillsTimeSpent
);

return @timeSpent
END
GO
