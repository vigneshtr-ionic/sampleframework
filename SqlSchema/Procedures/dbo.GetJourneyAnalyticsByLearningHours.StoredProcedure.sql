CREATE OR ALTER      PROCEDURE [dbo].[GetJourneyAnalyticsByLearningHours]
	@journeyId INT,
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

DECLARE @usersCount INT = (SELECT Count(1) FROM #tblFilteredUserIds)
DECLARE @recommendedLearningHours decimal(18,2) = (SELECT SUM(Target_Learning_Hours) FROM Journey_Skill_Enrollments INNER JOIN #tblFilteredUserIds ON #tblFilteredUserIds.User_Id = Journey_Skill_Enrollments.User_Id where Journey_Id = @journeyId) / @usersCount

CREATE TABLE #tmpJourneySkillDetails
(
	skillId INT,
	disprzSkillId INT,
	skillName NVARCHAR(MAX),
	totalRecommendedLearningHrs decimal(18,2)
)

CREATE TABLE #tmpJourneyUserDetails
(
	userId INT,
	totalRecommendedLearningHrs decimal(18,2)
)

INSERT INTO #tmpJourneyUserDetails
SELECT 
#tblFilteredUserIds.User_Id,
SUM(Target_Learning_Hours)
FROM
Journey_Skill_Enrollments
INNER JOIN #tblFilteredUserIds ON #tblFilteredUserIds.User_Id = Journey_Skill_Enrollments.User_Id
Where Journey_Id = @journeyId GROUP BY #tblFilteredUserIds.User_Id

DECLARE @minimumRecommendedLearningHours decimal(18,2) = (SELECT MIN(totalRecommendedLearningHrs) FROM #tmpJourneyUserDetails )
DECLARE @maximunRecommendedLearningHours decimal(18,2) = (SELECT MAX(totalRecommendedLearningHrs) FROM #tmpJourneyUserDetails )


INSERT INTO #tmpJourneySkillDetails
SELECT 
s.Skill_ID,
s.Disprz_Skill_Id,
s.Skill_Name,
(SELECT SUM(Target_Learning_Hours) FROM Journey_Skill_Enrollments INNER JOIN #tblFilteredUserIds ON #tblFilteredUserIds.User_Id = Journey_Skill_Enrollments.User_Id Where Journey_Id = @journeyId and Skill_Id = s.Skill_ID)
FROM
Journey_Skills_Plan jsp
INNER JOIN Skills s on jsp.Skill_Id = s.Skill_ID
WHERE jsp.Journey_Id = @journeyId


SELECT 
skillId,
skillName,
cast((totalRecommendedLearningHrs/@usersCount) as decimal(18,2)) as avgRecommendedLearningHours,
@recommendedLearningHours as journeyRecommendedLearningHours,
cast(((cast((totalRecommendedLearningHrs/@usersCount) as decimal(18,5))/@recommendedLearningHours) * 100) as decimal(18,5)) as skillPercentage,
@minimumRecommendedLearningHours as minRecommendedLearningHours,
@maximunRecommendedLearningHours as maxRecommendedLearingHours
FROM
#tmpJourneySkillDetails

END 
GO
