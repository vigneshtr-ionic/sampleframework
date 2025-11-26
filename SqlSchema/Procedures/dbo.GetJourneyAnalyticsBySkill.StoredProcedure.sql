CREATE OR ALTER   PROCEDURE [dbo].[GetJourneyAnalyticsBySkill]
	@journeyId INT,
	@offset INT = 0,
	@fetchCount INT = 50,
	@isPaginated BIT = 1,
	@adminUserId INT = null,
	@orderBy NVARCHAR(50) = null,
	@orderByType NVARCHAR(50) = null,
	@skillId INT = null,
	@isReport BIT = 0,
	@searchText NVARCHAR(MAX) = null,
	@includeInactiveUsers BIT = 0

AS
BEGIN

SET @searchText =  REPLACE(@searchText,'''','''''')


DECLARE @journeyLaunchedDate DATETIME = (SELECT JSON_VALUE(Journey_MetaData,'$.publishedOn') FROM Learner_Journeys where Journey_Id = @journeyId)

CREATE TABLE #tmpJourneySkillDetails
(
	skillId INT,
	disprzSkillId INT,
	skillName NVARCHAR(MAX),
	journeyId INT
)

CREATE TABLE #tmpUserSkillDetails
(
	skillId INT,
	userId INT,
	timeSpent decimal(18,2),
	targetLearningHours decimal(18,2),
	userStatus NVARCHAR(100),
	currentSkillScore decimal(18,2),
	initialSkillScore decimal(18,2),
	totalCompletedLearningHoursOnModules  decimal(18,2),
	totalCompletedLearningHoursOnArtefacts  decimal(18,2)
)

CREATE TABLE #tblFilteredUserIds
(
User_Id INT
)

insert into #tblFilteredUserIds
exec FilterUserIds null,null,null,null,null,@adminUserId,null,null,null,null,null,null,@journeyId,@includeInactiveUsers,null,null

DECLARE @usersCount INT = (SELECT Count(1) FROM #tblFilteredUserIds)

DECLARE @query NVARCHAR(MAX);

DECLARE @totalCount INT = 0;

SET @query = N'INSERT INTO #tmpJourneySkillDetails
SELECT 
s.Skill_Id,
s.Disprz_Skill_Id,
s.Skill_Name,
'+CAST(@journeyId as nvarchar(20))+'
FROM
Journey_Skills_Plan jsp
INNER JOIN Skills s on jsp.Skill_Id = s.Skill_ID
WHERE jsp.Journey_Id = '+CAST(@journeyId as nvarchar(20))
+
CASE WHEN @searchText IS NOT NULL OR @searchText <> ''
THEN
' and s.Skill_Name like(''%'+@searchText+'%'')'
ELSE 
''
END
+
case when @isReport = 0 AND  @isPaginated = 1
then
'
order by s.Skill_Name
OFFSET '+cast(@offSet as varchar(20))+' ROWS 
FETCH NEXT '+cast(@fetchCount as varchar(20))+' ROWS ONLY
'
else '' end

EXEC(@Query)

SET @totalCount = (SELECT COUNT(1) FROM Journey_Skills_Plan WHERE Journey_Id = @journeyId)

INSERT INTO #tmpUserSkillDetails
SELECT
jsp.skillId,
ju.User_Id,
dbo.GetLearningHoursCompletedOnSkillByLearner(ju.User_Id,jsp.skillId,@journeyLaunchedDate,1,1)/60,
jse.Target_Learning_Hours,
(
	CASE WHEN (jse.Target_Learning_Hours IS NULL OR jse.Target_Learning_Hours = 0)
	THEN
	'Completed'
	WHEN dbo.GetLearningHoursCompletedOnSkillByLearner(ju.User_Id,jsp.skillId,@journeyLaunchedDate,1,1) = 0
	THEN 
	'Not-Started'
	WHEN (dbo.GetLearningHoursCompletedOnSkillByLearner(ju.User_Id,jsp.skillId,@journeyLaunchedDate,1,1)/60) > jse.Target_Learning_Hours
	THEN 
	'Completed'
	ELSE 
	'In-Progress'
	END
),
ISNULL(suma.Current_Skill_Score, 0),
ISNULL(jse.Initial_Skill_Score, 0),
(dbo.GetLearningHoursCompletedOnSkillByLearner(ju.User_Id,jsp.skillId,@journeyLaunchedDate,1,0)/60),
(dbo.GetLearningHoursCompletedOnSkillByLearner(ju.User_Id,jsp.skillId,@journeyLaunchedDate,0,1)/60)
FROM
#tmpJourneySkillDetails jsp
INNER JOIN Journey_Users ju on ju.Journey_Id = jsp.journeyId
INNER JOIN #tblFilteredUserIds #tblFilteredUserIds on #tblFilteredUserIds.User_Id = ju.User_Id
INNER JOIN Journey_Skill_Enrollments jse on jsp.skillId = jse.Skill_Id and ju.User_Id = jse.User_Id and ju.Journey_Id = jse.Journey_Id
INNER JOIN Skill_Users_Mapping suma on jsp.skillId = suma.Skill_ID and ju.User_Id = suma.User_Id and suma.user_context_id=2

CREATE TABLE #tmpSkillAnalytics
(
	skillId INT,
	skillName NVARCHAR(MAX),
	disprzSkillId INT,
	avgSkillScore decimal(18,2),
	avgInitialSkillScore decimal(18,2),
	minSkillScore decimal(18,2),
	maxSkillScore decimal(18,2),
	overallCompletion decimal(18,2),
	usersMapped INT,
	completedUsersCount INT,
	inProgressUsersCount INT,
	notStartedUsersCount INT,
	totalCompletedLearningHrs decimal(18,2),
	totalTargetLearningHrs decimal(18,2),
	avgCompletedLearningHousOnModules decimal(18,2),
	avgCompletedLearningHousOnArtefacts decimal(18,2)

)

INSERT INTO #tmpSkillAnalytics
SELECT
tjsd.skillId,
tjsd.skillName,
tjsd.disprzSkillId,
CAST((
	SELECT AVG(currentSkillScore) FROM #tmpUserSkillDetails WHERE #tmpUserSkillDetails.skillId = tjsd.skillId
) as decimal(18,2)) as avgSkillScore,
CAST((
	SELECT AVG(initialSkillScore) FROM #tmpUserSkillDetails WHERE #tmpUserSkillDetails.skillId = tjsd.skillId
) as decimal(18,2)) as avgInitialSkillScore,
(SELECT TOP(1) currentSkillScore  from #tmpUserSkillDetails WHERE #tmpUserSkillDetails.skillId = tjsd.skillId ORDER BY currentSkillScore) as minSkillScore,
(SELECT TOP(1) currentSkillScore  from #tmpUserSkillDetails WHERE #tmpUserSkillDetails.skillId = tjsd.skillId ORDER BY currentSkillScore DESC) as maxSkillScore,
(
CAST((CAST((select count(1) from #tmpUserSkillDetails where #tmpUserSkillDetails.skillId = tjsd.skillId and #tmpUserSkillDetails.userStatus = 'Completed')as decimal(18,2))/@usersCount) as decimal(18,2))*100
) as overallCompletion,
@usersCount as usersMapped,
(select count(1) from #tmpUserSkillDetails where #tmpUserSkillDetails.skillId = tjsd.skillId and #tmpUserSkillDetails.userStatus = 'Completed') as completedUsersCount,
(select count(1) from #tmpUserSkillDetails where #tmpUserSkillDetails.skillId = tjsd.skillId and #tmpUserSkillDetails.userStatus = 'In-Progress') as inProgressUsersCount,
(select count(1) from #tmpUserSkillDetails where #tmpUserSkillDetails.skillId = tjsd.skillId and #tmpUserSkillDetails.userStatus = 'Not-Started') as notStartedUsersCount,
(select SUM(timeSpent) from #tmpUserSkillDetails where #tmpUserSkillDetails.skillId = tjsd.skillId) as totalCompletedLearningHrs,
(select SUM(targetLearningHours) from #tmpUserSkillDetails where #tmpUserSkillDetails.skillId = tjsd.skillId) as totalTargetLearningHrs,
CAST((
	SELECT AVG(totalCompletedLearningHoursOnModules) FROM #tmpUserSkillDetails WHERE #tmpUserSkillDetails.skillId = tjsd.skillId
) as decimal(18,2)) as avgCompletedLearningHousOnModules,
CAST((
	SELECT AVG(totalCompletedLearningHoursOnArtefacts) FROM #tmpUserSkillDetails WHERE #tmpUserSkillDetails.skillId = tjsd.skillId
) as decimal(18,2)) as avgCompletedLearningHousOnArtefacts
FROM #tmpJourneySkillDetails tjsd

IF @isReport = 0
BEGIN
SET @query = 
N'
SELECT
'+CAST(@totalCount as NVARCHAR(20))+' as totalCount,
skillId,
skillName,
disprzSkillId,
IIF(ISNULL(avgSkillScore, 0) < 100, avgSkillScore, 100) as avgSkillScore,
IIF(ISNULL(avgInitialSkillScore, 0) < 100, avgInitialSkillScore, 100) as avgInitialSkillScore,
IIF(ISNULL(minSkillScore, 0) < 100, minSkillScore, 100) as minSkillScore,
IIF(ISNULL(maxSkillScore, 0) < 100, maxSkillScore, 100) as maxSkillScore,
overallCompletion,
usersMapped,
completedUsersCount,
inProgressUsersCount,
notStartedUsersCount,
CAST((totalCompletedLearningHrs/'+cast(@usersCount as nvarchar(100))+') as decimal(18,2)) as totalCompletedLearningHrs,
CAST((totalTargetLearningHrs/'+cast(@usersCount as nvarchar(100))+') as decimal(18,2)) as totalTargetLearningHrs,
avgCompletedLearningHousOnModules,
avgCompletedLearningHousOnArtefacts
FROM
#tmpSkillAnalytics
ORDER BY '+  CASE WHEN @orderBy IS NULL THEN 'skillName' ELSE @orderBy END +' '+ 
CASE WHEN @orderBy IS NULL THEN 'ASC' ELSE @orderBy END
END
ELSE
BEGIN
DECLARE @skillTerminology_1 VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_skill_short' and Language = 'en')
DECLARE @moduleTerminology_n VARCHAR(300) = (select PluralForm from Terminology_View where ItemIdentifier = 'term_module' and Language = 'en')
DECLARE @artefactTerminology_n VARCHAR(300) = (select PluralForm from Terminology_View where ItemIdentifier = 'term_artefact' and Language = 'en')

SET @query = 
N'
SELECT
skillName as ['+@skillTerminology_1+' Name],
IIF(ISNULL(avgSkillScore, 0) < 100, avgSkillScore, 100) as ['+@skillTerminology_1+' Score(Avg.)],
IIF(ISNULL(minSkillScore, 0) < 100, minSkillScore, 100) as ['+@skillTerminology_1+' Score(Min.)],
IIF(ISNULL(maxSkillScore, 0) < 100, maxSkillScore, 100) as ['+@skillTerminology_1+' Score(Max.)],
overallCompletion as [% Overall Completion],
usersMapped as [Users Mapped],
completedUsersCount as [# Users-Learning completed],
inProgressUsersCount as [# Users-Learning in-progress],
notStartedUsersCount as [# Users-Learning not started],
CAST((totalTargetLearningHrs/'+cast(@usersCount as nvarchar(100))+') as decimal(18,2)) as [Avg. Recommended learning hrs],
CAST((totalCompletedLearningHrs/'+cast(@usersCount as nvarchar(100))+') as decimal(18,2)) as [Avg. Completed learning hrs],
avgCompletedLearningHousOnModules as  [Avg. Learning Hours Spent on '+@moduleTerminology_n+'],
avgCompletedLearningHousOnArtefacts as  [Avg. Learning Hours Spent on '+@artefactTerminology_n+']
FROM
#tmpSkillAnalytics
ORDER BY '+  CASE WHEN @orderBy IS NULL THEN 'skillName' ELSE @orderBy END +' '+ 
CASE WHEN @orderBy IS NULL THEN 'ASC' ELSE @orderBy END
END

EXEC(@query)

END
GO