CREATE OR ALTER        PROCEDURE [dbo].[GetJourneyAnalyticsByCompletedLearningHours]
	@journeyId INT,
	@adminUserId INT = null,
	@includeInactiveUsers BIT = 0

AS
BEGIN


DECLARE @journeyLaunchedDate DATETIME = (SELECT JSON_VALUE(Journey_MetaData,'$.publishedOn') FROM Learner_Journeys where Journey_Id = @journeyId)

DECLARE @completedLearningHours decimal(18,2);
DECLARE @moduleCompletedLearningHours decimal(18,2);
DECLARE @artefactCompletedLearningHours decimal(18,2);

CREATE TABLE #tblFilteredUserIds
(
User_Id INT
)

insert into #tblFilteredUserIds
exec FilterUserIds null,null,null,null,null,@adminUserId,null,null,null,null,null,null,@journeyId,@includeInactiveUsers,null,null

DECLARE @usersCount INT = (SELECT Count(1) FROM #tblFilteredUserIds)

CREATE TABLE #tmpJourneySkillDetails
(
	skillId INT,
	disprzSkillId INT,
	skillName NVARCHAR(MAX),
	totalRecommendedLearningHrs decimal(18,2)
)


CREATE TABLE #tmpJourneyUserDetails
(
	userId int,
	skillId int,
	completedLearningHours decimal(18,2)
)


CREATE TABLE #tmpUserModuleDetails
(
	userId INT,
	moduleId INT,
	timeSpent decimal(18,2)
)

CREATE TABLE #tmpUserArtefacteDetails
(
	userId INT,
	timeSpent decimal(18,2)
)

CREATE TABLE #tmpUserCompletionDetails
(
	userId INT,
	totalCompletedLearningHours decimal(18,2)
)


INSERT INTO #tmpUserModuleDetails
SELECT
ju.User_Id,
m.Module_ID,
CAST(dbo.GetLearningHoursCompletedOnModuleByLearner(ju.User_Id,m.Module_ID) as decimal(18,2))/60
FROM
Journey_Users ju
INNER JOIN #tblFilteredUserIds ON #tblFilteredUserIds.User_Id = ju.User_Id
INNER JOIN Module_Audiences ma ON ju.User_Id = ma.User_Id
INNER JOIN Modules m on ma.Module_ID = m.Module_ID
WHERE ma.Published_On > @journeyLaunchedDate and m.Skill_ID in (SELECT Skill_Id from Journey_Skills_Plan where Journey_Id = @journeyId) and ju.Journey_Id = @journeyId

SET @moduleCompletedLearningHours = CAST((SELECT SUM(timeSpent) FROM #tmpUserModuleDetails)/@usersCount as decimal(18,2))

if @moduleCompletedLearningHours is null
BEGIN
SET @moduleCompletedLearningHours = 0;
END

INSERT INTO #tmpUserArtefacteDetails
SELECT
ju.User_Id,
CAST(ISNULL(aa.Cumulative_Time_Spent,0) as decimal(18,2))/60
FROM
Journey_Users ju
INNER JOIN #tblFilteredUserIds ON #tblFilteredUserIds.User_Id = ju.User_Id
INNER JOIN Artifact_Audiences aa ON ju.User_Id = aa.User_Id
INNER JOIN Artifacts a ON aa.Artifact_Id = a.Artifact_Id
INNER JOIN Journey_Skills_Plan jsp on ju.Journey_Id = jsp.Journey_Id
INNER JOIN Skills s ON jsp.Skill_Id = s.Skill_ID
WHERE ju.Journey_Id = @journeyId 
AND (
(((Associated_Disprz_Skills IS NULL OR LEN(Associated_Disprz_Skills) = 0) AND Client_Skill_Id = s.Skill_ID))
OR
(Associated_Disprz_Skills IS NOT NULL AND LEN(Associated_Disprz_Skills) > 0 AND EXISTS(SELECT Value from OPENJSON(Associated_Disprz_Skills,'$') where value = s.Disprz_Skill_Id)))
AND aa.Enrolled_On > @journeyLaunchedDate 

SET @artefactCompletedLearningHours = CAST(CAST((SELECT SUM(timeSpent) FROM #tmpUserArtefacteDetails) as decimal(18,2))/@usersCount as decimal(18,2))

if @artefactCompletedLearningHours is null
BEGIN
SET @artefactCompletedLearningHours = 0;
END

--SET @completedLearningHours = @moduleCompletedLearningHours + @artefactCompletedLearningHours

INSERT INTO #tmpJourneySkillDetails
SELECT 
s.Skill_ID,
s.Disprz_Skill_Id,
s.Skill_Name,
(SELECT ISNULL(SUM(Target_Learning_Hours),0) FROM Journey_Skill_Enrollments INNER JOIN #tblFilteredUserIds ON #tblFilteredUserIds.User_Id = Journey_Skill_Enrollments.User_Id Where Journey_Id = @journeyId and Skill_Id = s.Skill_ID)
FROM
Journey_Skills_Plan jsp
INNER JOIN Skills s on jsp.Skill_Id = s.Skill_ID
WHERE jsp.Journey_Id = @journeyId

INSERT INTO #tmpJourneyUserDetails
SELECT
Journey_Skill_Enrollments.User_Id,
Skill_Id,
dbo.GetLearningHoursCompletedOnSkillByLearner(Journey_Skill_Enrollments.User_Id,Skill_Id,@journeyLaunchedDate,1,1)/60
FROM
Journey_Skill_Enrollments
INNER JOIN #tblFilteredUserIds ON #tblFilteredUserIds.User_Id = Journey_Skill_Enrollments.User_Id
WHERE Journey_Id = @journeyId

SET @completedLearningHours = CAST(CAST((SELECT SUM(completedLearningHours) FROM #tmpJourneyUserDetails) as decimal(18,2))/@usersCount as decimal(18,2))


INSERT INTO #tmpUserCompletionDetails
SELECT
userId,
SUM(completedLearningHours)
FROM
#tmpJourneyUserDetails GROUP BY userId

DECLARE @minCompletedLearningHours decimal(18,2) = (SELECT MIN(totalCompletedLearningHours) FROM #tmpUserCompletionDetails)
DECLARE @maxCompletedLearningHours decimal(18,2) = (SELECT Max(totalCompletedLearningHours) FROM #tmpUserCompletionDetails)


SELECT
skillId,
skillName,
disprzSkillId,
CAST(((SELECT SUM(completedLearningHours) FROM #tmpJourneyUserDetails  where #tmpJourneyUserDetails.skillId = #tmpJourneySkillDetails.skillId)/@usersCount) as decimal(18,2)) as avgSkillCompletedLearningHours,
CASE WHEN @completedLearningHours != 0 THEN CAST(((((SELECT SUM(completedLearningHours) FROM #tmpJourneyUserDetails  where #tmpJourneyUserDetails.skillId = #tmpJourneySkillDetails.skillId)/@usersCount)/@completedLearningHours)*100) as decimal(18,2)) ELSE 0 END as skillCompletedLearningHoursPercent,
@completedLearningHours as avgJourneyCompletedLearningHours,
@moduleCompletedLearningHours as  avgModuleCompletedLearningHours,
@artefactCompletedLearningHours as avgArtefactCompletedLearningHours,
@minCompletedLearningHours as minCompletedLearningHours,
@maxCompletedLearningHours as maxCompletedLearningHours
FROM 
#tmpJourneySkillDetails
 
END
GO