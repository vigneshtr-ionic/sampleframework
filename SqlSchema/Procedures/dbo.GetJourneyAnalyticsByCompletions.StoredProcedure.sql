CREATE OR ALTER    PROCEDURE [dbo].[GetJourneyAnalyticsByCompletions]
	@journeyId INT = null,
	@adminUserId INT = null,
	@includeInactiveUsers BIT = 0

AS


BEGIN

CREATE TABLE #tblFilteredUserIds
(
User_Id INT
)

insert into #tblFilteredUserIds
exec FilterUserIds null,null,null,null,null,@adminUserId,null,null,null,null,null,null,@journeyId,@includeInactiveUsers,null,null


CREATE TABLE #tmpTargetSkillScores
(
	userId int,
	targetLearningHours decimal(18,2)
)

INSERT INTO #tmpTargetSkillScores
SELECT Journey_Skill_Enrollments.USER_ID,
ISNULL(SUM(Target_Learning_Hours), 0)
FROM Journey_Skill_Enrollments
INNER JOIN #tblFilteredUserIds ON #tblFilteredUserIds.User_Id = Journey_Skill_Enrollments.User_Id
WHERE Journey_Id = @journeyId
GROUP BY Journey_Skill_Enrollments.User_Id

SELECT 
Journey_Users.User_Id as userId,
(dbo.GetLearningHoursCompletedOnJourneyByLearner(Journey_Users.User_Id, @journeyId)/60) as timeSpent,
targetLearningHours
FROM
Journey_Users
INNER JOIN #tblFilteredUserIds ON #tblFilteredUserIds.User_Id = Journey_Users.User_Id
JOIN #tmpTargetSkillScores on Journey_Users.User_Id = #tmpTargetSkillScores.userId
WHERE Journey_Id = @journeyId

END
GO