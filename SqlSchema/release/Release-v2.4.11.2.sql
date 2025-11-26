

SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER PROCEDURE [dbo].[RecomputeSelfPacedModuleProgressWithCompletion]
 @ModuleId INT,
 @UserId INT = NULL
AS  
BEGIN

	/**
	this procedure recomputes:
	- Learner_Module_Summary table - Completed_Activities count
	- Module_Audiences table - Percentage_Completion column using activity counts - completed / total
	- Module_Audiences table - Is_Complete column using mandatory activity counts - mandatory-completed / mandatory-total
	- Module_Audiences table - Cumulative_Time_Spent column using individual activity-level times spent
	- Module_Audiences table - Completed_on column using the info on recent activity completion date
	For all users in a module
	*/

  DECLARE @tblModuleActivityIds TABLE(Activity_Id INT, Is_Mandatory BIT,groupId varchar(100));
  INSERT INTO @tblModuleActivityIds
  SELECT      MAP.Activity_ID, ACT.Is_Mandatory,JSON_VALUE(Mapping_Meta_Data,'$.groupId') as groupId
  FROM        Module_Activities_Mapping MAP
  INNER JOIN  Activities ACT ON ACT.Activity_ID = MAP.Activity_ID
  WHERE       MAP.Module_ID = @ModuleId;

  DECLARE @TotalActivitiesCount INT 
  SET @TotalActivitiesCount = 0;
  SELECT @TotalActivitiesCount = COUNT(distinct groupId) FROM @tblModuleActivityIds

  DECLARE @MandatoryActivitiesCount INT;
  SELECT  @MandatoryActivitiesCount = COUNT(distinct groupId) FROM @tblModuleActivityIds WHERE Is_Mandatory = 1 


  IF(@TotalActivitiesCount > 0)
  BEGIN
	  
	-- Prepare this data set for user completion on activities in the module 
	-- for updating analytics tables
	DECLARE @UserActivitiesCompletionMetrics TABLE (
		User_ID INT,
		Accessed_Activities_Count INT,
		Activities_Total_Time_Spent_Mins INT,
		Recent_Activity_Completed_On DATETIME NULL,
		Completed_Activities_Count INT,
		Completed_Mandatory_Activities_Count INT,
		Started_On DATETIME,
		Last_Accessed_On DATETIME
	)
	INSERT INTO @UserActivitiesCompletionMetrics
	SELECT DISTINCT MA.User_ID,
		   ISNULL(ACT_ACCESS_DATA.Accessed_Activities_Count, 0),
		   ISNULL(ACT_ACCESS_DATA.Activities_Total_Time_Spent_Mins, 0),
		   ACT_COMP_DATA.Recent_Activity_Completed_On,
		   ISNULL(ACT_COMP_DATA.Completed_Activities_Count, 0),
		   ISNULL(ACT_COMP_DATA.Completed_Mandatory_Activities_Count, 0),
		   ACT_ACCESS_DATA.Started_On,
		   ACT_ACCESS_DATA.Last_Accessed_On
	FROM   Module_Audiences MA
	LEFT OUTER JOIN (
	  	  SELECT      COMP.User_Id, 
	              	  MAX(COMP.Completed_On) AS Recent_Activity_Completed_On,
				  	  COUNT(IDS.groupId) AS Completed_Activities_Count,
				  	  SUM (CASE WHEN IDS.Is_Mandatory = 1 THEN 1 ELSE 0 END) AS Completed_Mandatory_Activities_Count
	  	  FROM        Learner_Activity_Completion COMP
	  	  INNER JOIN  @tblModuleActivityIds IDS ON IDS.Activity_Id = COMP.Activity_Id
	  	  WHERE       COMP.Is_Complete = 1
		  AND         (@UserId IS NULL OR COMP.User_Id = @UserId)
	  	  GROUP BY    COMP.User_Id
	) ACT_COMP_DATA ON MA.User_Id = ACT_COMP_DATA.User_id
	LEFT OUTER JOIN (
	  	  SELECT      ANALS.User_Id, 
				  	  COUNT (DISTINCT IDS.groupId) AS Accessed_Activities_Count,
					  CASE WHEN (SUM(DATEDIFF(MINUTE, Start_Time, End_Time)) = 0)
					  THEN 1 ELSE SUM(DATEDIFF(MINUTE, Start_Time, End_Time)) END AS Activities_Total_Time_Spent_Mins,
					  MIN(Start_Time) as Started_On,
					  MAX(Start_Time) as Last_Accessed_On
	  	  FROM        Learner_Activity_Analytics ANALS
	  	  INNER JOIN  @tblModuleActivityIds IDS ON IDS.Activity_Id = ANALS.Activity_Id
	      WHERE       (@UserId IS NULL OR ANALS.User_Id = @UserId)
	  	  GROUP BY    ANALS.User_Id
	) ACT_ACCESS_DATA ON MA.User_Id = ACT_ACCESS_DATA.User_Id 
	WHERE  MA.Module_ID = @ModuleId
	AND    (@UserId IS NULL OR MA.User_Id = @UserId);

	-- Update all Learner_Module_Summary Records
	UPDATE Learner_Module_Summary
	SET    Learner_Module_Summary.Completed_Activities = ACT.Completed_Activities_Count,
           Updated_On = GETUTCDATE()
	FROM   Learner_Module_Summary
	INNER JOIN @UserActivitiesCompletionMetrics ACT ON ACT.User_ID = Learner_Module_Summary.User_Id
	WHERE Learner_Module_Summary.Module_Id = @ModuleId
	AND   (@UserId IS NULL OR Learner_Module_Summary.User_Id = @UserId);

	-- Update all MOdule_Audience Records
	-- Use @UserActivitiesCompletionMetrics to update Module_Audiences records
	UPDATE Module_Audiences
	SET    Module_Audiences.Completion_Percentage = (
				CASE 
					WHEN (ACT.Completed_Activities_Count > 0 AND @MandatoryActivitiesCount > 0) THEN 
						CASE WHEN @MandatoryActivitiesCount <= ACT.Completed_Mandatory_Activities_Count
						THEN
							100
						ELSE
							100 * (CAST (ACT.Completed_Activities_Count AS decimal(18,2)) / @TotalActivitiesCount)
						END
					WHEN ACT.Completed_Activities_Count > 0 
						THEN
							100 * (CAST (ACT.Completed_Activities_Count AS decimal(18,2)) / @TotalActivitiesCount)					
					WHEN ACT.Accessed_Activities_Count > 0 
						THEN -- Each accessed activity gets 50% completion
							50 * (CAST (ACT.Accessed_Activities_Count AS decimal(18,2)) / @TotalActivitiesCount)
					ELSE 0
				END
	  	   ),
       	   Module_Audiences.Is_Complete = (
				CASE
					WHEN @MandatoryActivitiesCount > 0 THEN
						CASE 
							WHEN @MandatoryActivitiesCount <= ACT.Completed_Mandatory_Activities_Count THEN 1 ELSE 0
						END
					ELSE
						CASE 
							WHEN @TotalActivitiesCount <= ACT.Completed_Activities_Count THEN 1 ELSE 0
						END
				END
	  	   ),
		   Module_Audiences.Cumulative_Time_Spent = ACT.Activities_Total_Time_Spent_Mins,
		   Module_Audiences.Started_On = ACT.Started_On,
		   Module_Audiences.Last_Accessed_On =  ACT.Last_Accessed_On,
		   Module_Audiences.Completed_On = 
		   (
				CASE
					WHEN @MandatoryActivitiesCount > 0 THEN
						CASE 
							WHEN @MandatoryActivitiesCount <= ACT.Completed_Mandatory_Activities_Count THEN ACT.Recent_Activity_Completed_On ELSE NULL
						END
					ELSE
						CASE 
							WHEN @TotalActivitiesCount <= ACT.Completed_Activities_Count THEN ACT.Recent_Activity_Completed_On ELSE NULL
						END
				END
	  	   ),
	  	   Updated_On = GETUTCDATE()
	FROM   Module_Audiences
	INNER JOIN @UserActivitiesCompletionMetrics ACT ON ACT.User_ID = Module_Audiences.User_Id
	WHERE  Module_Audiences.Module_Id = @ModuleId
	AND    (@UserId IS NULL OR Module_Audiences.User_Id = @UserId);

  END

  ELSE
  BEGIN

	-- Update all MOdule_Audience Records
	UPDATE Module_Audiences
	SET    Completion_Percentage = 0,
		   Is_Complete = 0,
		   Started_On = null,
		   Last_Accessed_On = null,
		   Completed_On = NULL,
		   Cumulative_Time_Spent = 0,
		   Updated_On = GETUTCDATE()
	WHERE  Module_Id = @ModuleId
	AND    (@UserId IS NULL OR User_Id = @UserId);

	-- Update all Learner_Module_Summary Records
	UPDATE Learner_Module_Summary 
	SET    Completed_Activities = 0
	WHERE  Module_Id = @ModuleId
	AND    (@UserId IS NULL OR User_Id = @UserId);

  END  

END  

GO
---- End of Script 1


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
---- End of Script 2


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
	@includeInactiveUsers BIT = 0,
	@searchStringForEncryption NVARCHAR (150)=null,
	@userNameForEncryption NVARCHAR (150)=null,
	@emailForEncryption NVARCHAR (150)=null
AS
BEGIN

DECLARE @skillsCount INT
SET @skillsCount = (SELECT COUNT(1) FROM Journey_Skills_Plan where Journey_Id = @journeyId)
DECLARE @mandatoryModulesCount INT 
SET @mandatoryModulesCount = (SELECT COUNT(1) FROM Journey_Mandatory_Learning WHERE Journey_Id = @journeyId and Learning_Item_Type = 1)
DECLARE @mandatoryArtefactsCount INT 
SET @mandatoryArtefactsCount = (SELECT COUNT(1) FROM Journey_Mandatory_Learning WHERE Journey_Id = @journeyId and Learning_Item_Type = 2)
DECLARE @journeyLaunchedDate DATETIME 
SET @journeyLaunchedDate = (SELECT JSON_VALUE(Journey_MetaData,'$.publishedOn') FROM Learner_Journeys where Journey_Id = @journeyId)
DECLARE @ColumnName NVARCHAR(MAX);
DECLARE @offsetQuery NVARCHAR(MAX);
DECLARE @filterQuery NVARCHAR(MAX);
DECLARE @ColumnEncrytpionEnabled BIT
SET @ColumnEncrytpionEnabled = (SELECT JSON_VALUE(Setting_Value,'$.piiDataEncyrpted') From Application_Settings Where Setting_Id = 41)

SET @offsetQuery = CASE WHEN @isPaginated = 1 THEN ' OFFSET '+cast(@offSet as varchar(20))+' ROWS FETCH NEXT '+cast(@fetchCount as varchar(20))+' ROWS ONLY' ELSE '' END
	
SELECT @ColumnName= ISNULL(@ColumnName + ',','') 
       + columnName
FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' + Field_Name + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames

IF ISNULL(@ColumnEncrytpionEnabled,0) = 1
BEGIN
	IF @orderBy IS NULL OR @orderBy IN ('userName','userId','email')
		SET @orderBy = 'userId'
END
SET @filterQuery = CASE WHEN @orderBy IS NOT NULL THEN 'order by '+CAST(@orderBy as NVARCHAR(100)) ELSE 'order by userName' END+' '+CASE WHEN @orderByType IS NOT NULL THEN CAST(@orderByType as NVARCHAR(10)) ELSE 'ASC' END 

CREATE TABLE #tblFilteredUserIds
(
User_Id INT
)
if(ISNULL(@ColumnEncrytpionEnabled,0) = 1)
BEGIN
	insert into #tblFilteredUserIds
	exec FilterUserIdsForEncryptedDB @udfFilterJson,null,null,null,null,@adminUserId,@firstName,@lastName,@userNameForEncryption,@emailForEncryption,null,null,@journeyId,@includeInactiveUsers,@searchStringForEncryption,null
END
ELSE
BEGIN
	insert into #tblFilteredUserIds
	exec FilterUserIds @udfFilterJson,null,null,null,null,@adminUserId,@firstName,@lastName,@userName,@email,null,null,@journeyId,@includeInactiveUsers,@searchText,null
END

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
u.Display_Name as userFullName,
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
CAST((((tulh.totalLearningHrsCompleted/60)/tulh.totalTargetLearningHrs)*100) as decimal(18,2)) END ELSE 100 END as overallCompletions,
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

DECLARE @journeyTerminology VARCHAR(300)
SET @journeyTerminology = (select SingularForm from Terminology_View where ItemIdentifier = 'term_journey' and Language = 'en')
DECLARE @skillTerminology_n VARCHAR(300) 
SET @skillTerminology_n = (select PluralForm from Terminology_View where ItemIdentifier = 'term_skill_short' and Language = 'en')
DECLARE @moduleTerminology_n VARCHAR(300)
SET @moduleTerminology_n = (select PluralForm from Terminology_View where ItemIdentifier = 'term_module' and Language = 'en')
DECLARE @artefactTerminology_n VARCHAR(300) 
SET @artefactTerminology_n= (select PluralForm from Terminology_View where ItemIdentifier = 'term_artefact' and Language = 'en')

SET @query = N'
SELECT 
u.Display_Name as [User Name],
u.User_Name as [User Id],
u.Email as [Email],
'+cast(@skillsCount AS NVARCHAR(20))+' as ['+@skillTerminology_n+' in '+@journeyTerminology+'],
IIF(ISNULL(urs.Role_Fitment_Score, 0) < 100, urs.Role_Fitment_Score, 100) as [Role Score(Current)],
(
	SELECT TOP(1) IIF(ISNULL(Role_Fitment_Score, 0) < 100, Role_Fitment_Score, 100) FROM User_Role_Scores_History WHERE User_Id = ju.User_Id AND Updated_On >='''+CAST(@journeyLaunchedDate as nvarchar(150))+''' ORDER BY Updated_On
) as [Role Score(Start of '+@journeyTerminology+')],
CASE WHEN tulh.totalTargetLearningHrs > 0 THEN 
CASE WHEN CAST((((tulh.totalLearningHrsCompleted/60)/tulh.totalTargetLearningHrs)*100) as decimal(18,2)) > 100 then 100 else
CAST((((tulh.totalLearningHrsCompleted/60)/tulh.totalTargetLearningHrs)*100) as decimal(18,2)) END ELSE 100 END as [% Overall Completion],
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
+' order by '+IIF(ISNULL(@ColumnEncrytpionEnabled,0) = 1,'[Completed Learning Hrs (by '+@journeyTerminology+')]','[User Name]')
END

EXEC(@Query)

END 
GO
---- End of Script 3


SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER PROCEDURE [dbo].[GetBatchDetailListForLearner]
(
    @userId INT = 0,
	@moduleId INT,
	@fetchCount INT = 10,
	@offset INT = 0,
	@filter INT  = 1, -- 1 - ALL 2 - Enrolled Modules
	@sortOrder NVARCHAR(10) = 'asc',
	@batchIds nvarchar(max)
)
AS

BEGIN
--declare @userId INT = 274249
--declare	@moduleId INT = 24481
--declare	@fetchCount INT = 10
--declare	@offset INT = 0
--declare	@filter INT  = 1 -- 1 - ALL 2 - Enrolled Modules
--declare	@sortOrder NVARCHAR(10) = 'asc'
--declare	@batchIds nvarchar(max) = null
--DROP TABLE IF EXISTS #userBatches
--DROP TABLE IF EXISTS #batchesList
--DROP TABLE IF EXISTS #tblfilterBatches

DECLARE @Query NVARCHAR(MAX);
DECLARE @totalCountQuery NVARCHAR(MAX);
DECLARE @audiencesQuery NVARCHAR(MAX);

SET @audiencesQuery = '';


CREATE TABLE #userBatches
(
	batchId INT
)

CREATE TABLE #batchesList
(
	batchId INT,
	batchName NVARCHAR(MAX),
	batchStartDate DATETIME,
	batchEndDate DATETIME,
	batchMetaData NVARCHAR(MAX),
	batchStatus INT,
	batchAuthorId INT,
	moduleId INT,
	batchSessionsJson NVARCHAR(MAX)
)
Declare @isBatchFilter bit = 0
IF @batchIds is not null
BEGIN
	CREATE TABLE #tblfilterBatches
	(
		batchId INT
	)
	INSERT INTO #tblfilterBatches
	Select value From string_split(@batchIds,',')

	IF EXISTS(Select batchId From #tblfilterBatches)
		SET @isBatchFilter = Cast(1 as bit)
END

IF(@filter = 2)
BEGIN
	INSERT INTO #userBatches
		SELECT batchId from Module_Audiences
		cross apply 
		(
			select Audience_Batch_Id as batchId

			UNION ALL

			SELECT batchId from openjson(Audience_metadata,'$.additionalBatches')
			with (
				batchId INT '$.batchId'
			)
		) mbt
		WHERE Module_ID = @moduleId AND User_Id = @userId
END

	
	SET @totalCountQuery = 'SELECT count(1)
	from Module_Batches mb
	'+ IIF((@filter = 2), ' JOIN #userBatches on mb.Batch_Id = #userBatches.batchId ','') +'
	'+IIF(@isBatchFilter = 1, 'INNER JOIN #tblfilterBatches on mb.Batch_Id = #tblfilterBatches.batchId','')+'
	WHERE mb.Batch_Status <> 1 AND mb.Module_Id = '+ CAST(@moduleId as NVARCHAR(100))

	EXEC(@totalCountQuery);

	SET @Query = 'SELECT 
	mb.Batch_Id as batchId,
	mb.Batch_Name as batchName,
	mb.Batch_Start_Date as batchStartDate,
	mb.Batch_End_Date as batchEndDate,
	mb.Batch_MetaData as batchMetaData,
	mb.Batch_Status as batchStatus,
	u.User_Id as batchAuthorId,
	mb.Module_Id as moduleId,
	(
		SELECT Batch_Id as batchId, Module_Id as moduleId,Module_SessionRecord_Id as moduleSessionRecordId,Session_Start_Date as sessionStartDate, Session_End_Date as sessionEndDate,Session_Name as sessionName,Session_metadata as Session_metadata from Batch_Sessions WHERE Batch_Id = mb.Batch_Id FOR JSON path
	) as batchSessionsJson
	from Module_Batches mb
	JOIN Users u on mb.Created_By = u.User_Id
	'+ IIF((@filter = 2), ' JOIN #userBatches on mb.Batch_Id = #userBatches.batchId ','') +'
	'+IIF(@isBatchFilter = 1, 'INNER JOIN #tblfilterBatches on mb.Batch_Id = #tblfilterBatches.batchId','')+'
	WHERE mb.Batch_Status <> 1 AND mb.Module_Id = '+ CAST(@moduleId as NVARCHAR(100)) +
	' ORDER BY mb.Batch_Id '+ @sortOrder +
	' OFFSET '+CAST(@offset as NVARCHAR(100)) +' ROWS FETCH NEXT '+CAST(@fetchCount as NVARCHAR(100)) +' ROWS ONLY'

	INSERT INTO #batchesList
			EXEC(@Query);

	SET @audiencesQuery= 'select distinct ma.User_id as participantId,
	Audience_Metadata as metaInfo,
	Email as emailId,
	Display_Name as participantName,
	ma.Module_ID as moduleId,
	ma.Participation_Log as participationLog,
	u.User_Name as userName,
	ma.Published_On as enrolledDate,
	u.First_Name as FirstName,
	u.Last_Name as LastName,
	ma.User_Id as userId
	from Module_Audiences ma
	cross apply
	(
		select ma.Audience_Batch_Id as batchId
		union all
		select batchId from openjson(ma.Audience_Metadata,''$.additionalBatches'')
		with
		(
			batchId INT ''$.batchId''
		)
	) bat
	JOIN Users u on ma.User_Id = u.User_Id
	JOIN #batchesList on bat.batchId = #batchesList.batchId
	WHERE ma.Module_ID ='+ CAST(@moduleId as NVARCHAR(100))

select batchId,
	batchName,
	batchStartDate,
	batchEndDate,
	batchMetaData,
	batchStatus,
	Users.Display_Name as batchAuthorName,
	moduleId,
	batchSessionsJson from #batchesList INNER JOIN Users ON #batchesList.batchAuthorId = Users.User_Id
EXEC(@audiencesQuery);

END
GO
---- End of Script 4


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
DECLARE @ColumnName NVARCHAR(MAX) = NULL;
DECLARE @ColumnEncrytpionEnabled BIT;
SET @ColumnEncrytpionEnabled = (SELECT JSON_VALUE(Setting_Value,'$.piiDataEncyrpted') From Application_Settings Where Setting_Id = 41);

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
u.Display_Name as [User Name],
u.User_Name as [User Id],
u.Email as [Email],
s.Skill_Name as ['+@skillTerminology_1+' Name],
IIF(ISNULL(currentSKillScore, 0) < 100, currentSKillScore, 100) as ['+@skillTerminology_1+' Score(Current)],
IIF(ISNULL(initialSkilScore, 0) < 100, initialSkilScore, 100) as ['+@skillTerminology_1+' Score(Start of '+@journeyTerminology+')],
CASE WHEN recommendedLearningHours > 0 THEN  
CASE WHEN (completedLearningHours/recommendedLearningHours)*100 > 100 THEN 100 ELSE
CAST((completedLearningHours/recommendedLearningHours)*100 AS INT) END ELSE 100  END as [% Overall Completion],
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
ORDER BY '+IIF(ISNULL(@ColumnEncrytpionEnabled,0) = 1,'['+@skillTerminology_1+' Score(Current)]','[User Name]')
EXEC(@query)
END 
GO
---- End of Script 5


UPDATE Constants_Leaderboard_Point_Definitions 
SET Description =N'Learner''s First Login of the Day' , 
Locale_Settings =N'{"Description":{"bh-ind":"BH - Learner''s First Login of the Day","th":"ไทย - Learner''s First Login of the Day"},"Category":{"bh-ind":"Gabung","th":"เข้าสู่ระบบ"}}'
Where Event_Id= 1 and Event_Name='login' AND Category = 'Login'

GO
---- End of Script 6


-- Setting to display PII message on Add users and user defined fields screen
-- default value will be false
-- need to turn true on request basis

IF (Select JSON_VALUE(Setting_Value, '$.enablePrivacyControl')  FROM Application_Settings where Setting_Id = 41) IS NULL
BEGIN
	UPDATE Application_settings
	SET Setting_Value = JSON_MODIFY(Setting_Value, '$.enablePrivacyControl', CAST('false' AS BIT))
	WHERE Setting_Id = 41
END
---- End of Script 7
