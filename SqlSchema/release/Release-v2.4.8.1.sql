

CREATE OR ALTER      PROCEDURE [dbo].[GetJourneyAnalyticsBySkill]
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
	CASE WHEN dbo.GetLearningHoursCompletedOnSkillByLearner(ju.User_Id,jsp.skillId,@journeyLaunchedDate,1,1) = 0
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
INNER JOIN Skill_Users_Mapping suma on jsp.skillId = suma.Skill_ID and ju.User_Id = suma.User_Id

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

---- End of Script 1


CREATE OR ALTER          PROCEDURE [dbo].[GetJourneyAnalyticsByUser]
	@journeyId INT,
	@isReport BIT = 0,
	@offset INT = 0,
	@fetchCount INT = 100000,
	@orderBy NVARCHAR(50) = null,
	@orderByType NVARCHAR(50) = null,
	@isPaginated BIT = 1,
	@searchText NVARCHAR(MAX) = null,
	@udfFilterJson NVARCHAR(MAX) = null,
	@userId INT = null,
	@adminUserId INT = null,
	@firstName NVARCHAR(100) = null,
	@lastName NVARCHAR(100) = null,
	@userName NVARCHAR(150) = null,
	@email NVARCHAR(150) = null,
	@includeInactiveUsers BIT = 0

AS
BEGIN

DECLARE @skillsCount INT = (SELECT COUNT(1) FROM Journey_Skills_Plan where Journey_Id = @journeyId)
DECLARE @mandatoryModulesCount INT = (SELECT COUNT(1) FROM Journey_Mandatory_Learning WHERE Journey_Id = @journeyId and Learning_Item_Type = 1)
DECLARE @mandatoryArtefactsCount INT = (SELECT COUNT(1) FROM Journey_Mandatory_Learning WHERE Journey_Id = @journeyId and Learning_Item_Type = 2)
DECLARE @journeyLaunchedDate DATETIME = (SELECT JSON_VALUE(Journey_MetaData,'$.publishedOn') FROM Learner_Journeys where Journey_Id = @journeyId)
DECLARE @ColumnName NVARCHAR(MAX);
DECLARE @offsetQuery NVARCHAR(MAX);
DECLARE @filterQuery NVARCHAR(MAX);

SET @offsetQuery = CASE WHEN @isPaginated = 1 THEN ' OFFSET '+cast(@offSet as varchar(20))+' ROWS FETCH NEXT '+cast(@fetchCount as varchar(20))+' ROWS ONLY' ELSE '' END
	
SELECT @ColumnName= ISNULL(@ColumnName + ',','') 
       + columnName
FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' + Field_Name + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames


SET @filterQuery = CASE WHEN @orderBy IS NOT NULL THEN 'order by '+CAST(@orderBy as NVARCHAR(100)) ELSE 'order by userName' END+' '+CASE WHEN @orderByType IS NOT NULL THEN CAST(@orderByType as NVARCHAR(10)) ELSE 'ASC' END 

CREATE TABLE #tblFilteredUserIds
(
User_Id INT
)

insert into #tblFilteredUserIds
exec FilterUserIds @udfFilterJson,null,null,null,null,@adminUserId,@firstName,@lastName,@userName,@email,null,null,@journeyId,@includeInactiveUsers,@searchText,null

DECLARE @totalCount INT;

SET @totalCount = (Select count(1) from #tblFilteredUserIds);

CREATE TABLE #tmpUserModuleDetails
(
	userId INT,
	moduleId INT,
	isComplete bit
)

CREATE TABLE #tmpUserArtefacteDetails
(
	userId INT,
	artifactId NVARCHAR(MAX),
	id INT,
	isComplete bit
)


CREATE TABLE #tmpUserLearningHistory
(
	userId INT,
	totalLearningHrsCompleted decimal(18,2),
	totalTargetLearningHrs decimal(18,2),
)


INSERT INTO #tmpUserModuleDetails
SELECT
ju.User_Id,
m.Module_ID,
ma.Is_Complete
FROM
Journey_Users ju
INNER JOIN Module_Audiences ma ON ju.User_Id = ma.User_Id
INNER JOIN Modules m on ma.Module_ID = m.Module_ID
WHERE ma.Published_On > @journeyLaunchedDate and m.Skill_ID in (SELECT Skill_Id from Journey_Skills_Plan where Journey_Id = @journeyId) and ju.Journey_Id = @journeyId

INSERT INTO #tmpUserArtefacteDetails
SELECT
ju.User_Id,
a.Artifact_Id,
a.Id,
aa.Is_Complete
FROM
Journey_Users ju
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


INSERT INTO #tmpUserLearningHistory
SELECT
ju.User_Id,
dbo.GetLearningHoursCompletedOnJourneyByLearner(ju.User_Id,@journeyId),
(
	SELECT ISNULL(SUM(jse.Target_Learning_Hours), 0) FROM Journey_Skill_Enrollments jse WHERE jse.Journey_Id = @journeyId and jse.User_Id = ju.User_Id
)
FROM
Journey_Users ju WHERE ju.Journey_Id = @journeyId

CREATE TABLE #tmpUserContentOverallDetails
(
	userId INT,
	mandatoryModulesCompleted int,
	mandatoryArtefactsCompletedCount int,
	modulesEnrolled int,
	modulesCompleted int,
	artefactsEnrolled int,
	artefactsCompleted int
)

INSERT INTO #tmpUserContentOverallDetails
SELECT
ju.User_Id,
(
	SELECT COUNT(1) from #tmpUserModuleDetails tumd 
	INNER JOIN Journey_Mandatory_Learning jml on tumd.moduleId = jml.Learning_Item_Id  
	where isComplete = 1 and jml.Journey_Id = ju.Journey_Id and jml.Learning_Item_Type = 1 and tumd.userId = ju.User_Id
),
(
	SELECT COUNT(1) from #tmpUserArtefacteDetails tumd 
	INNER JOIN Journey_Mandatory_Learning jml on tumd.id = jml.Learning_Item_Id  
	where isComplete = 1 and jml.Journey_Id = ju.Journey_Id and jml.Learning_Item_Type = 2 and tumd.userId = ju.User_Id
),
(SELECT count(1) from #tmpUserModuleDetails tumd where tumd.userId = ju.User_Id),
(SELECT count(1) from #tmpUserModuleDetails tumd where tumd.userId = ju.User_Id and tumd.isComplete = 1),
(SELECT count(1) from #tmpUserArtefacteDetails tuad where tuad.userId = ju.User_Id),
(SELECT count(1) from #tmpUserArtefacteDetails tuad where tuad.userId = ju.User_Id and tuad.isComplete = 1)
FROM
Journey_Users ju
WHERE ju.Journey_Id = @journeyId

DECLARE @query NVARCHAR(MAX);

IF @isReport = 0
BEGIN
SET @query = N'
SELECT 
'+cast(@totalCount as NVARCHAR(20))+' as totalCount,
ju.User_Id as userId,
(u.First_Name + '' '' + u.Last_Name) as userFullName,
u.User_Name as userName,
u.Email as email,
'+cast(@skillsCount AS NVARCHAR(20))+' as skillsCount,
IIF(ISNULL(urs.Role_Fitment_Score, 0) < 100, urs.Role_Fitment_Score, 100) as currentRoleScore,
(
	SELECT TOP(1) IIF(ISNULL(Role_Fitment_Score, 0) < 100, Role_Fitment_Score, 100) FROM User_Role_Scores_History WHERE User_Id = ju.User_Id AND Updated_On >='''+CAST(@journeyLaunchedDate as nvarchar(150))+''' ORDER BY Updated_On
) as initialRoleScore,
CAST((tulh.totalLearningHrsCompleted/60) as decimal(18,2)) as learningHoursCompleted,
tulh.totalTargetLearningHrs as targetLearningHours,
CASE WHEN tulh.totalTargetLearningHrs > 0 THEN 
CASE WHEN CAST((((tulh.totalLearningHrsCompleted/60)/tulh.totalTargetLearningHrs)*100) as decimal(18,2)) > 100 then 100 else
CAST((((tulh.totalLearningHrsCompleted/60)/tulh.totalTargetLearningHrs)*100) as decimal(18,2)) END ELSE 0 END as overallCompletions,
'+cast(@mandatoryModulesCount AS NVARCHAR(20))+' as mandatoryModulesCount,
tucod.mandatoryModulesCompleted as mandatoryModulesCompletedCount,
'+cast(@mandatoryArtefactsCount AS NVARCHAR(20))+' as mandatoryArtefactsCount,
tucod.mandatoryArtefactsCompletedCount as mandatoryArtefactsCompletedCount,
tucod.modulesEnrolled as modulesEnrolled,
tucod.modulesCompleted as modulesCompleted,
tucod.artefactsEnrolled as artefactsEnrolled,
tucod.artefactsCompleted as artefactsCompleted,
'+@ColumnName+'
FROM
Journey_Users ju
INNER JOIN Users u ON ju.User_Id = u.User_Id
INNER JOIN User_Role_Scores urs on u.User_Id = urs.User_Id
INNER JOIN #tmpUserLearningHistory tulh on ju.User_Id = tulh.userId
INNER JOIN #tblFilteredUserIds tfui on ju.User_Id = tfui.User_Id
INNER JOIN #tmpUserContentOverallDetails tucod on ju.User_Id = tucod.userId
left join UDF_Summary on u.User_Id = UDF_Summary.User_Id
WHERE ju.Journey_Id = '+CAST(@journeyId AS NVARCHAR(20))+' '
+@filterQuery+' '+@offsetQuery
END
ELSE 
BEGIN

DECLARE @journeyTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_journey' and Language = 'en')
DECLARE @skillTerminology_n VARCHAR(300) = (select PluralForm from Terminology_View where ItemIdentifier = 'term_skill_short' and Language = 'en')
DECLARE @moduleTerminology_n VARCHAR(300) = (select PluralForm from Terminology_View where ItemIdentifier = 'term_module' and Language = 'en')
DECLARE @artefactTerminology_n VARCHAR(300) = (select PluralForm from Terminology_View where ItemIdentifier = 'term_artefact' and Language = 'en')

SET @query = N'
SELECT 
(u.First_Name + '' '' + u.Last_Name) as [User Name],
u.User_Name as [User Id],
u.Email as [Email],
'+cast(@skillsCount AS NVARCHAR(20))+' as ['+@skillTerminology_n+' in '+@journeyTerminology+'],
IIF(ISNULL(urs.Role_Fitment_Score, 0) < 100, urs.Role_Fitment_Score, 100) as [Role Score(Current)],
(
	SELECT TOP(1) IIF(ISNULL(Role_Fitment_Score, 0) < 100, Role_Fitment_Score, 100) FROM User_Role_Scores_History WHERE User_Id = ju.User_Id AND Updated_On >='''+CAST(@journeyLaunchedDate as nvarchar(150))+''' ORDER BY Updated_On
) as [Role Score(Start of '+@journeyTerminology+')],
CASE WHEN tulh.totalTargetLearningHrs > 0 THEN 
CASE WHEN CAST((((tulh.totalLearningHrsCompleted/60)/tulh.totalTargetLearningHrs)*100) as decimal(18,2)) > 100 then 100 else
CAST((((tulh.totalLearningHrsCompleted/60)/tulh.totalTargetLearningHrs)*100) as decimal(18,2)) END ELSE 0 END as [% Overall Completion],
tulh.totalTargetLearningHrs as [Recommended Learning Hrs (by '+@journeyTerminology+')],
CAST((tulh.totalLearningHrsCompleted/60) as decimal(18,2)) as [Completed Learning Hrs (by '+@journeyTerminology+')],
'+cast(@mandatoryModulesCount AS NVARCHAR(20))+' as [Mandatory '+@moduleTerminology_n+'],
tucod.mandatoryModulesCompleted as [Mandatory '+@moduleTerminology_n+' Completed],
CASE WHEN '+cast(@mandatoryModulesCount AS NVARCHAR(20))+' != 0 THEN CAST(((cast(tucod.mandatoryModulesCompleted as decimal(18,2)) /'+cast(@mandatoryModulesCount AS NVARCHAR(20))+') * 100) as decimal(18,2)) ELSE 0 END as [% Mandatory '+@moduleTerminology_n+' Completed],
'+cast(@mandatoryArtefactsCount AS NVARCHAR(20))+' as [Mandatory '+@artefactTerminology_n+'],
tucod.mandatoryArtefactsCompletedCount as [Mandatory '+@artefactTerminology_n+' Completed],
CASE WHEN '+cast(@mandatoryArtefactsCount AS NVARCHAR(20))+' != 0 THEN CAST(((cast(tucod.mandatoryArtefactsCompletedCount as decimal(18,2)) /'+cast(@mandatoryArtefactsCount AS NVARCHAR(20))+') * 100) as decimal(18,2)) ELSE 0 END as [% Mandatory '+@artefactTerminology_n+' Completed],
tucod.modulesEnrolled as [Total '+@moduleTerminology_n+' Enrolled (Recommended + Mandatory)],
tucod.modulesCompleted as [Total '+@moduleTerminology_n+' Completed (Recommended + Mandatory)],
CASE WHEN tucod.modulesEnrolled != 0 THEN CAST(((CAST(tucod.modulesCompleted as decimal(18,2))/tucod.modulesEnrolled)*100) as decimal(18,2)) ELSE 0 END as [% Total '+@moduleTerminology_n+' Completed (Recommended + Mandatory)],
tucod.artefactsEnrolled as [Total '+@artefactTerminology_n+' Enrolled (Recommended + Mandatory)],
tucod.artefactsCompleted as [Total '+@artefactTerminology_n+' Completed (Recommended + Mandatory)],
CASE WHEN tucod.artefactsEnrolled != 0 THEN CAST(((CAST(tucod.artefactsCompleted as decimal(18,2))/tucod.artefactsEnrolled)*100) as decimal(18,2)) ELSE 0 END as [% Total '+@artefactTerminology_n+' Completed (Recommended + Mandatory)],
'+@ColumnName+'
FROM
Journey_Users ju
INNER JOIN Users u ON ju.User_Id = u.User_Id
INNER JOIN User_Role_Scores urs on u.User_Id = urs.User_Id
INNER JOIN #tmpUserLearningHistory tulh on ju.User_Id = tulh.userId
INNER JOIN #tblFilteredUserIds tfui on ju.User_Id = tfui.User_Id
INNER JOIN #tmpUserContentOverallDetails tucod on ju.User_Id = tucod.userId
left join UDF_Summary on u.User_Id = UDF_Summary.User_Id
WHERE ju.Journey_Id = '+CAST(@journeyId AS NVARCHAR(20))+' '
+' order by [User Name]'
END

EXEC(@Query)

END 
GO
---- End of Script 2


CREATE OR ALTER         PROCEDURE [dbo].[GetJourneyAnalyticsByUserSkill]
	@journeyId INT,
	@adminUserId INT = null,
	@includeInactiveUsers BIT = 0


AS
BEGIN

DECLARE @journeyTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_journey' and Language = 'en')
DECLARE @skillTerminology_n VARCHAR(300) = (select PluralForm from Terminology_View where ItemIdentifier = 'term_skill_short' and Language = 'en')
DECLARE @skillTerminology_1 VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_skill_short' and Language = 'en')
DECLARE @moduleTerminology_n VARCHAR(300) = (select PluralForm from Terminology_View where ItemIdentifier = 'term_module' and Language = 'en')
DECLARE @artefactTerminology_n VARCHAR(300) = (select PluralForm from Terminology_View where ItemIdentifier = 'term_artefact' and Language = 'en')
DECLARE @journeyLaunchedDate DATETIME = (SELECT JSON_VALUE(Journey_MetaData,'$.publishedOn') FROM Learner_Journeys where Journey_Id = @journeyId)
DECLARE @ColumnName NVARCHAR(MAX);

CREATE TABLE #tblFilteredUserIds
(
User_Id INT
)

insert into #tblFilteredUserIds
exec FilterUserIds null,null,null,null,null,@adminUserId,null,null,null,null,null,null,@journeyId,@includeInactiveUsers,null,null

SELECT @ColumnName= ISNULL(@ColumnName + ',','') 
       + columnName
FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' + Field_Name + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames


CREATE TABLE #tmpJourneySKillDetails
(
	skillId INT,
	mandatoryModulesCount INT,
	mandatoryArtefactsCount INT
)

INSERT INTO #tmpJourneySKillDetails
SELECT
jsp.Skill_Id,
COUNT(CASE WHEN jml.Learning_Item_Type = 1 THEN 1 ELSE NULL END),
COUNT(CASE WHEN jml.Learning_Item_Type = 2 THEN 1 ELSE NUll END)
FROM
Journey_Skills_Plan jsp
INNER JOIN Skills s ON jsp.Skill_Id = s.Skill_ID
LEFT JOIN Journey_Mandatory_Learning jml on jml.Skill_Id = jsp.Skill_Id and jml.Journey_Id = jsp.Journey_Id
WHERE jsp.Journey_Id = @journeyId
GROUP BY jsp.Skill_Id


CREATE TABLE #tmpUserArtefacteDetails
(
	userId INT,
	artifactId NVARCHAR(MAX),
	id INT,
	skillId INT,
	isComplete bit,
	isMandatory bit
)


CREATE TABLE #tmpUserModuleDetails
(
	userId INT,
	moduleId INT,
	skillId INT,
	isComplete bit,
	isMandatory bit
)


INSERT INTO #tmpUserModuleDetails
SELECT
ju.User_Id,
m.Module_ID,
m.skill_Id,
ma.Is_Complete,
CASE WHEN (SELECT count(1) FROM Journey_Mandatory_Learning jml WHERE m.Module_ID = jml.Learning_Item_Id AND jml.Journey_Id = @journeyId AND jml.Learning_Item_Type = 1) > 0 THEN 1 ELSE 0 END 
FROM
Journey_Users ju
INNER JOIN #tblFilteredUserIds ON #tblFilteredUserIds.User_Id = ju.User_Id
INNER JOIN Module_Audiences ma ON ju.User_Id = ma.User_Id
INNER JOIN Modules m on ma.Module_ID = m.Module_ID
WHERE ma.Published_On > @journeyLaunchedDate and m.Skill_ID in (SELECT Skill_Id from Journey_Skills_Plan where Journey_Id = @journeyId) and ju.Journey_Id = @journeyId

INSERT INTO #tmpUserArtefacteDetails
SELECT
ju.User_Id,
a.Artifact_Id,
a.Id,
s.Skill_ID,
aa.Is_Complete,
CASE WHEN (SELECT count(1) FROM Journey_Mandatory_Learning jml WHERE a.Id  = jml.Learning_Item_Id AND jml.Journey_Id = @journeyId AND jml.Learning_Item_Type = 2) > 0 THEN 1 ELSE 0 END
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


CREATE TABLE #tmpJourneyUserSkillDetails
(
	userId INT,
	skillId INT,
	currentSKillScore decimal(18,2),
	initialSkilScore decimal(18,2),
	recommendedLearningHours decimal(18,2),
	completedLearningHours decimal(18,2),
	mandatoryModules INT,
	mandatoryModulesCompleted INT,
	mandatoryArtefacts  INT,
	mandatoryArtefactsCompleted INT,
	totalModulesEnrolled INT,
	totalModulesCompleted INT,
	totalArtefactsEnrolled INT,
	totalArtefactsCompleted INT
)

INSERT INTO #tmpJourneyUserSkillDetails
SELECT
jse.User_Id,
jse.Skill_Id,
ISNULL(suma.Current_Skill_Score,0),
ISNULL(jse.Initial_Skill_Score,0),
ISNULL(jse.Target_Learning_Hours,0),
dbo.GetLearningHoursCompletedOnSkillByLearner(jse.User_Id,jse.Skill_Id,@journeyLaunchedDate,1,1)/60,
ISNULL((SELECT COUNT(1) FROM #tmpUserModuleDetails tumd WHERE tumd.skillId = jse.Skill_Id AND tumd.isMandatory = 1 AND tumd.userId = jse.User_Id),0),
ISNULL((SELECT COUNT(1) FROM #tmpUserModuleDetails tumd WHERE tumd.skillId = jse.Skill_Id AND tumd.isMandatory = 1 AND isComplete = 1 AND tumd.userId = jse.User_Id),0),
ISNULL((SELECT COUNT(1) FROM #tmpUserArtefacteDetails tuad WHERE tuad.skillId = jse.skill_Id AND tuad.isMandatory = 1 AND tuad.userId = jse.User_Id),0),
ISNULL((SELECT COUNT(1) FROM #tmpUserArtefacteDetails tuad WHERE tuad.skillId = jse.skill_Id AND tuad.isMandatory = 1 AND tuad.userId = jse.User_Id AND isComplete = 1),0),
ISNULL((SELECT COUNT(1) FROM #tmpUserModuleDetails tumd WHERE tumd.skillId = jse.Skill_Id AND tumd.userId = jse.User_Id),0),
ISNULL((SELECT COUNT(1) FROM #tmpUserModuleDetails tumd WHERE tumd.skillId = jse.Skill_Id AND isComplete = 1 AND tumd.userId = jse.User_Id),0),
ISNULL((SELECT COUNT(1) FROM #tmpUserArtefacteDetails tuad WHERE tuad.skillId = jse.skill_Id AND tuad.userId = jse.User_Id),0),
ISNULL((SELECT COUNT(1) FROM #tmpUserArtefacteDetails tuad WHERE tuad.skillId = jse.skill_Id AND isComplete = 1 AND tuad.userId = jse.User_Id),0)
FROM
Journey_Skill_Enrollments jse
INNER JOIN Skill_Users_Mapping suma ON jse.Skill_Id = suma.Skill_ID and jse.User_Id = suma.User_Id
INNER JOIN #tblFilteredUserIds tfui ON tfui.User_Id = jse.User_Id
WHERE jse.Journey_Id =@journeyId


DECLARE @query NVARCHAR(MAX);

SET @query = N'
SELECT
(u.First_Name + '' '' + u.Last_Name) as [User Name],
u.User_Name as [User Id],
u.Email as [Email],
s.Skill_Name as ['+@skillTerminology_1+' Name],
IIF(ISNULL(currentSKillScore, 0) < 100, currentSKillScore, 100) as ['+@skillTerminology_1+' Score(Current)],
IIF(ISNULL(initialSkilScore, 0) < 100, initialSkilScore, 100) as ['+@skillTerminology_1+' Score(Start of '+@journeyTerminology+')],
CASE WHEN recommendedLearningHours > 0 THEN  
CASE WHEN (completedLearningHours/recommendedLearningHours)*100 > 100 THEN 100 ELSE
CAST((completedLearningHours/recommendedLearningHours)*100 AS INT) END ELSE 0  END as [% Overall Completion],
recommendedLearningHours as [Recommended Learning Hours],
completedLearningHours as [Completed Learning Hrs],
mandatoryModules as [Mandatory '+@moduleTerminology_n+'],
mandatoryModulesCompleted as [Mandatory '+@moduleTerminology_n+' Completed],
CASE WHEN mandatoryModules > 0 THEN CAST((CAST(mandatoryModulesCompleted AS decimal(18,2))/mandatoryModules)*100 AS decimal(18,2)) ELSE 0 END as [% Mandatory '+@moduleTerminology_n+' Completed],
mandatoryArtefacts as [Mandatory '+@artefactTerminology_n+'],
mandatoryArtefactsCompleted as [Mandatory '+@artefactTerminology_n+' Completed],
CASE WHEN mandatoryArtefacts > 0 THEN CAST((CAST(mandatoryArtefactsCompleted AS decimal(18,2))/mandatoryArtefacts)*100 AS decimal(18,2)) ELSE 0 END as [% Mandatory '+@artefactTerminology_n+' Completed],
totalModulesEnrolled as [Total '+@moduleTerminology_n+' Enrolled(Recommended + Mandatory)],
totalModulesCompleted as [Total '+@moduleTerminology_n+' Completed(Recommended + Mandatory)],
CASE WHEN totalModulesEnrolled > 0 THEN CAST((CAST(totalModulesCompleted AS decimal(18,2))/totalModulesEnrolled)*100 AS decimal(18,2)) ELSE 0 END as [% Total '+@moduleTerminology_n+' Completed(Recommended + Mandatory)],
totalArtefactsEnrolled as [Total '+@artefactTerminology_n+' Enrolled(Recommended + Mandatory)],
totalArtefactsCompleted as [Total '+@artefactTerminology_n+' Completed(Recommended + Mandatory)],
CASE WHEN totalArtefactsEnrolled > 0 THEN CAST((CAST(totalArtefactsCompleted AS decimal(18,2))/totalArtefactsEnrolled)*100 AS decimal(18,2)) ELSE 0 END as [% Total '+@artefactTerminology_n+' Completed(Recommended + Mandatory)],
'+@ColumnName+'
FROM
#tmpJourneyUserSkillDetails tjusd 
INNER JOIN Users u ON  tjusd.userId = u.user_Id
INNER JOIN skills s ON tjusd.skillId = s.Skill_Id
left join UDF_Summary on u.User_Id = UDF_Summary.User_Id
ORDER BY [User Name]
'
EXEC(@query)
END 
GO
---- End of Script 3


IF NOT EXISTS (Select Email_Type_Id from Constants_Email_Types where Email_Type_Id = 89)
BEGIN
	INSERT INTO Constants_Email_Types(Email_Type_Id,Email_Type_Description,Template_File_Path,Email_Placeholders,Email_Subject,Email_Header_Text,Email_Footer_Text,Email_Footer_Image,Configuration_MetaData,Locale_Settings)
	VALUES
	(
	89,
	'Classroom module completion',
	'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/EmailTemplates/ModuleCompletionCertificate.html',
	'moduleName,moduleTerminology,moduleCompletionDate,userFullName',
	'Completion Certificate for {{moduleName}}',
	'Dear {{userFullName}},<br/><br/>',
	'<br/><br/><b>All the best,</b><br/> Administrator<br/><br/>',
	'https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/logo/disprzlogo.png',
	'{"category":"Issue Certificates as attachments", "categoryOrder": 51}',
	NULL
	)
END
GO
---- End of Script 4


IF EXISTS(SELECT 1 FROM Application_settings WHERE Setting_Id = 49)
	DELETE FROM Application_settings WHERE Setting_Id = 49

GO

--Adding values for learningProgressIndicator isCertificateEarnedEnabled = "true", isCurrentUserRankEnabled = "true",
--isLearnerAnalyticsEnabled = "true", isModuleAnalyticsEnabled = "true", isSkillAnalyticsEnabled = "true"

WITH cte AS (
	SELECT *
	FROM Application_Settings
	CROSS APPLY OPENJSON(Setting_Value,'$.learnerLandingPage.default.widgets') s
	WHERE Setting_Id = 34
	AND JSON_VALUE(s.value, '$.componentId') IN ('learningProgressIndicator')
)

UPDATE cte
SET Setting_Value = JSON_MODIFY(JSON_MODIFY(JSON_MODIFY(JSON_MODIFY(JSON_MODIFY(Setting_Value, 
'$.learnerLandingPage.default.widgets[' + cte.[key] + '].isCertificateEarnedEnabled', CAST(1 as BIT)),
'$.learnerLandingPage.default.widgets[' + cte.[key] + '].isCurrentUserRankEnabled', CAST(1 as BIT)),
'$.learnerLandingPage.default.widgets[' + cte.[key] + '].isLearnerAnalyticsEnabled', CAST(1 as BIT)),
'$.learnerLandingPage.default.widgets[' + cte.[key] + '].isModuleAnalyticsEnabled', CAST(1 as BIT)),
'$.learnerLandingPage.default.widgets[' + cte.[key] + '].isSkillAnalyticsEnabled', CAST(1 as BIT))

GO
---- End of Script 5


CREATE OR ALTER PROCEDURE [dbo].[GetBatchListWithCounts]
(
   @moduleId INT,
   @userId INT,
   @skillMasterUserContextsId INT,
   @deliverClassroomModulesSkillLevelPermission INT,
   @addClassroomModulesSkillLevelPermission INT,
   @viewClassroomModulesSkillLevelPermission INT,
   @addClassroomBatchesSkillLevelPermission INT,
   @searchText NVARCHAR(100),
   @offset INT,
   @fetchFutureBatches bit,
   @limit INT,
   @orderBy NVARCHAR(50),
   @orderByType NVARCHAR(4),
   @batchesToExclude NVARCHAR(MAX)
)
AS
BEGIN

DECLARE @isOnlyInstructor INT
DECLARE @isBatchCreator INT

IF(@orderBy is null OR @orderBy = '')
BEGIN
	SET @orderBy = 'batchId'
	SET @orderByType = 'desc'
END

SELECT DISTINCT [permission].User_Role_Permission_Id
INTO #userPermissions
FROM User_Roles permission
JOIN Skill_Users_Mapping [skillUser] ON permission.User_Role_Name = skillUser.Skill_User_Role_Name
JOIN Modules [module] ON skillUser.Skill_ID = module.Skill_ID 
WHERE [module].Module_Id = @moduleId AND
        [skillUser].User_Id = @userId AND
        [skillUser].User_Context_Id = @skillMasterUserContextsId

SET @isOnlyInstructor = (SELECT 1
    WHERE EXISTS (SELECT User_Role_Permission_Id FROM #userPermissions WHERE User_Role_Permission_Id = @deliverClassroomModulesSkillLevelPermission) 
    AND NOT EXISTS (SELECT User_Role_Permission_Id FROM #userPermissions WHERE User_Role_Permission_Id = @addClassroomModulesSkillLevelPermission OR 
                                                                            User_Role_Permission_Id = @viewClassroomModulesSkillLevelPermission OR 
                                                                            User_Role_Permission_Id = @addClassroomBatchesSkillLevelPermission))
                            
SET @isBatchCreator = (SELECT 1
    WHERE EXISTS (SELECT User_Role_Permission_Id FROM #userPermissions WHERE User_Role_Permission_Id = @addClassroomBatchesSkillLevelPermission) 
    AND NOT EXISTS (SELECT User_Role_Permission_Id FROM #userPermissions WHERE User_Role_Permission_Id = @addClassroomModulesSkillLevelPermission OR 
                                                                            User_Role_Permission_Id = @viewClassroomModulesSkillLevelPermission))

SET @isOnlyInstructor = ISNULL(@isOnlyInstructor,0)
SET @isBatchCreator = ISNULL(@isBatchCreator,0)

SELECT COUNT([batch].[Batch_Id])
FROM Module_Batches [batch]                                                         
WHERE Module_Id = @moduleId AND                                  
        ([batch].[Batch_Name] IS NOT NULL AND [batch].[Batch_Name] LIKE CONCAT('%',@searchText,'%')) AND 
        
        1 = CASE WHEN @fetchFutureBatches = 1 THEN CASE WHEN [batch].[Batch_End_Date] > GETDATE() THEN 1 ELSE 0 END ELSE 1 END  AND
        
        [batch].[Batch_Id] not in (select value from OPENJSON(@batchesToExclude)) AND
(
		(
		
			@isBatchCreator = 1 AND 
			(
				[batch].Created_By = @userId
				OR 
				EXISTS (SELECT Instructor_User_Id 
				FROM Module_Batch_Instructors [moduleBatchInstructor] 
				WHERE [moduleBatchInstructor].Module_Id = [batch].Module_Id AND [moduleBatchInstructor].Batch_Id = [batch].Batch_Id AND [moduleBatchInstructor].Instructor_User_Id = @userId)
			)
		)
		OR 
		(
			@isOnlyInstructor = 1 AND 
			EXISTS (SELECT Instructor_User_Id 
            FROM Module_Batch_Instructors [moduleBatchInstructor] 
            WHERE [moduleBatchInstructor].Module_Id = [batch].Module_Id AND [moduleBatchInstructor].Batch_Id = [batch].Batch_Id AND [moduleBatchInstructor].Instructor_User_Id = @userId)
		)
		OR
    (@isOnlyInstructor = 0 AND @isBatchCreator = 0)
)

drop table if exists #tblFilteredBatches

CREATE TABLE #tblFilteredBatches
(
	batchId INT,
	batchName NVARCHAR(MAX),
	batchStartDate DATETIME,
	batchEndDate DATETIME,
	batchMetaData NVARCHAR(MAX),
	batchStatus INT,
	batchAuthorName NVARCHAR(MAX),
	batchAuthorId INT,
	moduleId INT
)
                           
SELECT
[batch].[Batch_Id] batchId,
[batch].[Batch_Name] batchName,
[batch].[Batch_Start_Date] batchStartDate,
[batch].[Batch_End_Date] batchEndDate,
[batch].[Batch_MetaData] batchMetaData,
[batch].[Batch_Status] batchStatus,
[user].[First_Name] + ' ' + [user].[Last_Name] batchAuthorName,
[batch].[Created_By] batchAuthorId,
[batch].[Module_Id] moduleId
INTO #moduleBatches
FROM Module_Batches [batch]
JOIN USERS [user] ON [batch].Created_By = [user].User_Id                             
WHERE Module_Id = @moduleId AND                                  
        ([batch].[Batch_Name] IS NOT NULL AND [batch].[Batch_Name] LIKE CONCAT('%',@searchText,'%')) AND
        1 = CASE WHEN @fetchFutureBatches = 1 THEN CASE WHEN [batch].[Batch_End_Date] > GETDATE() THEN 1 ELSE 0 END ELSE 1 END  AND

        [batch].[Batch_Id] not in (select value from OPENJSON(@batchesToExclude)) AND
(
		(
		
			@isBatchCreator = 1 AND 
			(
				[batch].Created_By = @userId
				OR 
				EXISTS (SELECT Instructor_User_Id 
				FROM Module_Batch_Instructors [moduleBatchInstructor] 
				WHERE [moduleBatchInstructor].Module_Id = [batch].Module_Id AND [moduleBatchInstructor].Batch_Id = [batch].Batch_Id AND [moduleBatchInstructor].Instructor_User_Id = @userId)
			)
		)
		OR 
		(
			@isOnlyInstructor = 1 AND 
			EXISTS (SELECT Instructor_User_Id 
            FROM Module_Batch_Instructors [moduleBatchInstructor] 
            WHERE [moduleBatchInstructor].Module_Id = [batch].Module_Id AND [moduleBatchInstructor].Batch_Id = [batch].Batch_Id AND [moduleBatchInstructor].Instructor_User_Id = @userId)
		)
		OR
    (@isOnlyInstructor = 0 AND @isBatchCreator = 0)
)

                            

INsert into #tblFilteredBatches
SELECT * FROM #moduleBatches
ORDER BY 
CASE WHEN @orderByType = 'asc' THEN
    CASE @orderBy 
    WHEN 'batchId'     THEN batchId
    WHEN 'batchName'   THEN batchName 
	WHEN 'batchStartDate'   THEN CONVERT(VARCHAR(20),batchStartDate,112)
	WHEN 'batchMetaData' THEN batchMetaData
    WHEN 'batchStatus' THEN cast(batchStatus as nvarchar(10))
    WHEN 'batchAuthorName' THEN batchAuthorName
    WHEN 'moduleId' THEN cast(moduleId as nvarchar(10))
    END
END,
CASE WHEN @orderByType = 'desc' THEN
    CASE @orderBy 
    WHEN 'batchId'     THEN batchId
    WHEN 'batchName'   THEN batchName 
	WHEN 'batchStartDate'   THEN CONVERT(VARCHAR(20),batchStartDate,112)
	WHEN 'batchMetaData' THEN batchMetaData
    WHEN 'batchStatus' THEN cast(batchStatus as nvarchar(10))
    WHEN 'batchAuthorName' THEN batchAuthorName
    WHEN 'moduleId' THEN cast(moduleId as nvarchar(10))
END
END DESC
OFFSET @offset ROWS FETCH NEXT @limit ROWS ONLY

select * from #tblFilteredBatches

SELECT
Batch_id batchId,
Module_Id moduleId,
Module_SessionRecord_Id moduleSessionRecordId,
Session_Start_Date sessionStartDate,
Session_End_Date sessionEndDate,
Session_Name sessionName,
Session_metadata iltBatchSessionMeta
FROM
Batch_Sessions
INNER JOIN #tblFilteredBatches mb ON mb.batchId = Batch_id
                
SELECT 
Module_ID,
User_Id,	
participantMode,
(SELECT attendance,sessionParticipationLog,participation.batchId FOR JSON path,WITHOUT_ARRAY_WRAPPER) AS Participation_Log
INTO #moduleAudiencesParticipationLogDetail
FROM module_audiences
CROSS APPLY
(
	SELECT 
        JSON_VALUE(Participation_Log,'$.attendance') AS attendance, 
        JSON_Query(Participation_Log,'$.sessionParticipationLog') AS sessionParticipationLog, 
        JSON_VALUE(Participation_Log,'$.batchId') AS batchId
	UNION 
	SELECT 
		attendance,
        sessionParticipationLog,
        batchId
	FROM OPENJSON(Participation_Log,'$.additionalParticipationLogs')
	WITH (
		attendance int '$.attendance',					
		sessionParticipationLog NVARCHAR(MAX)  '$.sessionParticipationLog' AS JSON, 
		batchId int '$.batchId'
	)
) AS participation
CROSS APPLY
(
	SELECT 
        JSON_VALUE(Audience_Metadata,'$.participantMode') AS participantMode, 
        JSON_VALUE(Audience_Metadata,'$.batchId') AS batchId

	UNION 
	SELECT 
		participantMode,
        batchId
	FROM OPENJSON(Audience_Metadata,'$.additionalBatches')
	WITH (participantMode int '$.participantMode',batchId int '$.batchId')
) AS audMeta 
INNER JOIN #tblFilteredBatches moduleBatch ON audMeta.batchId = moduleBatch.batchId
WHERE module_audiences.Module_ID = @moduleId AND 
      audMeta.batchId = participation.batchId

Select 
ma.Module_Id,
ma.User_Id,
mb.Batch_Id,
CAST(ma.participantMode as int) as Batch_user_status, 
CASE 
WHEN ISJSON (ma.participation_log) > 0 AND (JSON_VALUE(ma.Participation_log,'$.sessionParticipationLog') IS NULL OR JSON_VALUE(ISNULL(NULLIF(ma.Participation_log,''),'{}'),'$.sessionParticipationLog') = '[]') AND JSON_VALUE(ISNULL(NULLIF(ma.Participation_log,''),'{}'),'$.attendance') = 0 then 'present'
WHEN ISJSON (ma.participation_log) > 0 AND (select cast(JSON_VALUE(Setting_Value,'$.classroomModuleConfig.considerAllSessionAttendanceForBatchCompletion') as bit) from Application_Settings where Setting_Id = 44) = 0 AND
EXISTS (select attendance from OPENJSON(JSON_VALUE(ISNULL(NULLIF(ma.Participation_log,''),'{}'),'$.sessionParticipationLog')) with(attendance int '$.attendance') where attendance = 0) THEN 'present'
WHEN ISJSON (ma.participation_log) > 0 AND (select cast(JSON_VALUE(Setting_Value,'$.classroomModuleConfig.considerAllSessionAttendanceForBatchCompletion') as bit) from Application_Settings where Setting_Id = 44) = 1 AND
(0=ALL(select attendance from OPENJSON(JSON_VALUE(ISNULL(NULLIF(ma.Participation_log,''),'{}'),'$.sessionParticipationLog')) with (attendance int '$.attendance'))) THEN 'present' ELSE 'absent' end as Attendance_status,
mb.Batch_Status as batchStatus
into #classroomModuleUsers
from #moduleAudiencesParticipationLogDetail AS ma 
left join Module_Batches mb on CAST(JSON_VALUE(ISNULL(NULLIF(ma.Participation_Log,''),'{}'),'$.batchId') as int) = mb.batch_id 
WHERE ma.Module_ID = @moduleId

SELECT * FROM #classroomModuleUsers
                            
SELECT invite.* 
FROM Module_Nomination_Invitees invite
INNER JOIN #tblFilteredBatches mb ON mb.batchId = invite.batch_id
LEFT JOIN #classroomModuleUsers clUsers ON invite.Module_Id = clUsers.Module_Id AND 
                                           invite.Batch_Id = clUsers.Batch_Id AND 
                                           invite.User_Id = clUsers.User_Id
WHERE invite.Module_ID = @moduleId AND         
      clUsers.User_Id IS NULL

END
---- End of Script 6
