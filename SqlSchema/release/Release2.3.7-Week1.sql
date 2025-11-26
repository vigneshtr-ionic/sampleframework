

CREATE OR ALTER  PROCEDURE [dbo].[GetDetailsOnWhatsNewForLearner]      
 @userID INT
AS      
BEGIN    
	/* total skills and my skills count */    
	SELECT COUNT(DISTINCT Skills.Skill_ID) As Total_Skills,  
           COALESCE(SUM(CASE WHEN (sku.User_Id = @userID AND sku.User_Context_Id = 2) THEN 1 
		                     ELSE 0 
					    END),0) AS My_Skills_Count   
	FROM Skills
	INNER JOIN Skill_Users_Mapping AS sku ON Skills.Skill_ID=sku.Skill_ID;    
  
	--journey details    
	SELECT DATA.Journey_Id, 
           COUNT(DATA.Module_ID) AS Module_Count,
		   COALESCE(SUM(CASE WHEN DATA.Is_Complete = 1 THEN 1 
						     ELSE 0 
					    END), 0) AS Completed_Modules_Count      
	FROM (
		-- Std Journey (Type = 1) query
		SELECT ju.Journey_Id as Journey_Id, ma.Module_ID, ma.Is_Complete       
		FROM Journey_Users AS ju 
		INNER JOIN Learner_Journeys J ON J.Journey_Id = ju.Journey_Id 
		INNER JOIN Journey_Modules AS jm ON ju.Journey_Id = jm.Journey_Id 
		LEFT OUTER JOIN Module_Audiences as ma ON ma.Module_ID = jm.Module_Id 
		AND ma.User_Id = ju.User_Id 
		WHERE ju.User_Id = @userID AND J.Journey_Type = 1 
		UNION
		-- Adaptive Journey (Type = 2) query
		SELECT ju.Journey_Id as Journey_Id, 1, 0 
		FROM Journey_Users AS ju 
		INNER JOIN Learner_Journeys J ON J.Journey_Id = ju.Journey_Id 
		WHERE ju.User_Id = @userID AND J.Journey_Type = 2 AND (JSON_VALUE(Journey_MetaData, '$.isPublished') = cast(1 as bit))
	) DATA
	GROUP BY DATA.Journey_Id     
 
	--Teams details    
	CREATE TABLE #MyTeamIds ( Team_Id INT );  
	INSERT INTO #MyTeamIds  
	SELECT DISTINCT Team_Id   
	FROM   Teams   
	WHERE  (Created_By = @userID OR   
		Team_Id IN (SELECT Team_Id FROM Team_Members where Member_Id = @userID and Member_Status=2))
		AND Is_Disabled!=1;  
  
	SELECT COUNT(DISTINCT Teams.Team_ID) AS count,
	Member_Status as memberStatus
	FROM Teams 
	INNER JOIN Team_Members as tm on tm.Team_Id=Teams.Team_Id
	WHERE Is_Disabled!=1 AND tm.Member_Id=@userID
	GROUP BY Member_Status;
	
	SELECT COUNT(*) AS Team_Members_Enrollment_Count  
	FROM   Module_Audiences   
	WHERE  User_Id IN (
		SELECT DISTINCT Member_Id FROM Team_Members   
		WHERE Team_Id IN (SELECT Team_Id FROM #MyTeamIds) 
		AND Member_Id != @userID AND Member_Status=2
		)
	AND  ((DATEDIFF(day, Published_On, GETUTCDATE()) <= 7) OR (DATEDIFF(day, Completed_On, GETUTCDATE()) <= 7))
   
	--Leaderboard points earned since last login    
	DECLARE @lastDate DATETIME;
	DECLARE @prevDate DATETIME;

	SELECT TOP 1 @lastDate=Event_Date FROM Leaderboard_Log   
	WHERE User_Id = @userID AND Event_Identifier = 'onUserLogin'   
	ORDER BY Event_Date DESC;

	SELECT @prevDate=Event_Date
	FROM Leaderboard_Log   
	WHERE User_Id = @userID AND Event_Identifier = 'onUserLogin'   
	ORDER BY Event_Date DESC   
	OFFSET 1 ROW FETCH NEXT 1 ROW ONLY

	IF @prevDate IS NOT NULL
		SELECT COALESCE(SUM(Points_Earned),0) AS Leaderboard_Points_Earned   
		FROM   Leaderboard_Log   
		WHERE  User_Id = @userID   
		AND    Event_Date >  @prevDate AND Event_Date <= @lastDate;
	    -- Current Login date
	ELSE
		SELECT Score AS Leaderboard_Points_Earned
		FROM Leaderboard
		WHERE User_Id= @userID;


	--Buzz Posts
	--Buzz Posts Temp table
	CREATE TABLE #tmpBuzzPosts
	(
		buzzPostId int not null,
		buzzPostContent nvarchar(max) not null,
		buzzPostContextId int not null,
		buzzPostShareType int not null,
		buzzPostContextType int not null,
		buzzPostType int not null,
		buzzPostMetaData nvarchar(max) not null,
		createdOn datetime not null,
		updatedOn datetime not null,
		createdBy int not null,
		status int not null,
		viewCount int not null,
		audioReplyCount int not null,
		videoReplyCount int not null,
		textReplyCount int not null,
		attachmentsJson nvarchar(max),
		isUnRead BIT not null,
		authorName nvarchar(200),
		authorProfileImage nvarchar(500),
		commentedText nvarchar(max),
		contextName nvarchar(200),
		businessRoleName nvarchar(200)	
	);

	--Get All Buzz Posts with Count

	INSERT INTO #tmpBuzzPosts
	EXEC GetBuzzPostsForCorp @userId,null,null,1,0,100,0,1,null,null,null,0,0,0,null;

	--Get Buzz Post Counts Based On Share Type
	SELECT buzzPostShareType AS buzzPostShareType,
	Count(*) AS count
	FROM #tmpBuzzPosts WHERE DATEDIFF(day,updatedOn,GETUTCDATE()) <= 7 AND isUnRead=1
	AND (createdBy != @userID OR (textReplyCount>0 OR audioReplyCount>0 OR videoReplyCount>0)) GROUP BY buzzPostShareType;

	--Other Team Counts
	SELECT COUNT(Team_Id) FROM Teams
	WHERE Team_Id NOT IN (SELECT Team_Id FROM #MyTeamIds);
	
END  
GO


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
urs.Role_Fitment_Score as currentRoleScore,
(
	SELECT TOP(1) Role_Fitment_Score FROM User_Role_Scores_History WHERE User_Id = ju.User_Id AND Updated_On >='''+CAST(@journeyLaunchedDate as nvarchar(150))+''' ORDER BY Updated_On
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
urs.Role_Fitment_Score as [Role Score(Current)],
(
	SELECT TOP(1) Role_Fitment_Score FROM User_Role_Scores_History WHERE User_Id = ju.User_Id AND Updated_On >='''+CAST(@journeyLaunchedDate as nvarchar(150))+''' ORDER BY Updated_On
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
currentSKillScore as ['+@skillTerminology_1+' Score(Current)],
initialSkilScore as ['+@skillTerminology_1+' Score(Start of '+@journeyTerminology+')],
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


IF COL_LENGTH('Evaluation_Runs', 'Evaluation_End_Date') IS NULL
BEGIN
Alter Table Evaluation_Runs
Add Evaluation_End_Date DATETIME;
END
GO

IF COL_LENGTH('Evaluation_Runs_Deleted', 'Administred_To') IS NULL
BEGIN
Alter Table Evaluation_Runs_Deleted
Add Administred_To NVARCHAR(50);
END
GO

IF COL_LENGTH('Evaluation_Runs_Deleted', 'User_Attributes') IS NULL
BEGIN
Alter Table Evaluation_Runs_Deleted
Add User_Attributes NVARCHAR(MAX);
END
GO

IF COL_LENGTH('Evaluation_Runs_Deleted', 'Evaluation_End_Date') IS NULL
BEGIN
Alter Table Evaluation_Runs_Deleted
Add Evaluation_End_Date DATETIME;
END
GO


CREATE OR ALTER PROCEDURE Evaluations_GetEvaluteesForEvaluationCategory
@userId INT,
@evaluationId INT,
@evaluationRunId INT,
@evaluationCategory INT
AS

BEGIN

select
Evaluatee_User_Id as EvaluteeUserId,
User_Name as EvaluteeUserName,
CONCAT(First_Name,' ',Last_Name) as EvaluteeName,
Profile_Pic as EvaluteeImage,
(
	select
	Evaluation_Response_Id as EvaluationResponseId,
	Evaluation_Responses.Evaluation_Id as EvaluationId,
	Evaluation_Run_Id as EvaluationRunId,
	Evaluator_User_Id as EvaluatorUserId,
	Evaluatee_User_Id as EvaluteeUserId,
	Evaluation_Responses.Evaluation_Question_Id as EvaluationQuestionId,
	Evaluation_Responses.Points,
	Evaluation_Questions.Points as TotalPoints,
	Yes_Or_No as YesOrNo,
	Choice,
	Response_Text as ResponseText,
	Evaluation_Skill_Id as SkillId
	from
	Evaluation_Responses
	inner join Evaluation_Questions on Evaluation_Responses.Evaluation_Id = Evaluation_Questions.Evaluation_Id and Evaluation_Responses.Evaluation_Question_Id = Evaluation_Questions.Evaluation_Question_Id
	where Evaluation_Responses.Evaluation_Id = @evaluationId
	and Evaluation_Run_Id = @evaluationRunId
	and Evaluator_User_Id = @userId
	and Evaluatee_User_Id = Evaluation_Audiences.Evaluatee_User_Id
	FOR JSON PATH
) as Responses
from
Evaluations
inner join Evaluation_Runs on Evaluations.Evaluation_Id = Evaluation_Runs.Evaluation_Id
inner join Evaluation_Audiences on Evaluations.Evaluation_Id = Evaluation_Audiences.Evaluation_Id and Evaluation_Runs.Evaluation_Run_Id = Evaluation_Audiences.Evaluation_Run_Id
inner join Users on Evaluation_Audiences.Evaluatee_User_Id = Users.User_Id
where 
Evaluations.Evaluation_Id = @evaluationId and 
Evaluation_Audiences.Evaluation_Run_Id = @evaluationRunId and
Evaluator_User_Id = @userId and 
Evaluation_Type = 2
and Evaluation_Category = @evaluationCategory
and 
((Evaluation_Runs.Evaluation_End_Date is null and (Evaluation_Audiences.Evaluation_End_Date is null or GETUTCDATE() <= Evaluation_Audiences.Evaluation_End_Date))
or GETUTCDATE() <= Evaluation_Runs.Evaluation_End_Date)

END

GO


 CREATE OR ALTER PROCEDURE [dbo].[Evaluations_InsertEvaluationRun]

	@evaluationId INT,

	@evaluationRunType INT,

	@evaluationRunEntityId INT,

	@evaluationRunDescription NVARCHAR(200),

	@evaluationRunLaunchDate DATETIME,

	@audienceCount INT,

	@audienceCompleted INT,

	@userAttributes NVARCHAR(MAX),

	@localeText NVARCHAR(MAX),
 
	@evaluationEndDate DATETIME

AS

BEGIN



DECLARE @evaluationRunId INT

INSERT INTO Evaluation_Runs

(

	Evaluation_Id,

	Evaluation_Run_Type,

	Evaluation_Run_Entity_Id,

	Evaluation_Run_Description,

	Evaluation_Run_Launch_Date,

    Audience_Count,

    Audience_Completed,

	User_Attributes,

    Updated_On,

	Locale_Text,

	Evaluation_End_Date

)

VALUES

(

	@evaluationId,

	@evaluationRunType,

	@evaluationRunEntityId,

	@evaluationRunDescription,

	@evaluationRunLaunchDate,

    @audienceCount,

    @audienceCompleted,

	@userAttributes,

    GETUTCDATE(),

	@localeText,

	@evaluationEndDate

)



SET @evaluationRunId = (SELECT CAST(SCOPE_IDENTITY() AS INT));

DECLARE @loopCounter INT = 1

WHILE @loopCounter <= 3

BEGIN

    INSERT INTO Evaluation_Aggregations

    (

	    Evaluation_Id,

	    Evaluation_Run_Id,

	    Evaluation_Question_Id,

        External_Question_Id,

        Aggregation_Type,

        Aggregation_Value,

        Choices,

        Updated_On

    )

    select

	Evaluation_Id,

	@evaluationRunId,

	Evaluation_Question_Id,

	External_Question_Id,

	@loopCounter,

	0,

	case 

	when Evaluation_Question_Type = 1 and @loopCounter in (1,3) then 

    (

        (

		    select cast(n as varchar(3)) as label,0 as aggregateValue 

			from (values(1),(2),(3),(4),(5),(6),(7),(8),(9),(10))a(n) where n < = Points

			FOR JSON PATH

	    )

    ) 

	when Evaluation_Question_Type = 2 and @loopCounter in (1,3) then 

    (

        (

		    select * from

		    (

			    select 'yes' as label,0 as aggregateValue

			    UNION

			    select 'no' as label,0 as aggregateValue

		    )a

		    FOR JSON PATH

	    )

    )

    when Evaluation_Question_Type = 3 and @loopCounter in (1,3) then

    (

        select label, 0 as aggregateValue



        from OPENJSON(Choices)

        WITH

        (

            label NVARCHAR(500) '$.label'

        )



        FOR JSON PATH

    )



    end,

	GETUTCDATE()

    from Evaluation_Questions

    WHERE Evaluation_Id =  @evaluationId



    SET @loopCounter = @loopCounter + 1

END



DECLARE @entityId INT

DECLARE @evaluationType INT



select @entityId = Evaluation_Entity_Id,@evaluationType = Evaluation_Type from Evaluations where Evaluation_Id = @evaluationId



IF @evaluationType = 1

BEGIN

	INSERT INTO Evaluation_Audiences

	(

		Evaluation_Id,

		Evaluation_Run_Id,

		Evaluator_User_Id,

		Evaluatee_User_Id,

		Evaluation_Category,

		Evaluation_Status,

		Updated_On

	)

	select

	@evaluationId,

	@evaluationRunId,

	User_Id,

	User_Id,

	1,

	0,

	GETUTCDATE()

	from

	Module_Audiences 

	where 

	Module_ID = @entityId AND

	(

		@evaluationRunEntityId is null 

		or 

		(

			Audience_Metadata is not null and 

			Audience_Metadata <> '' and 

			ISJSON(Audience_Metadata) > 0 and 

			CAST(JSON_VALUE(Audience_Metadata,'$.batchId') as int) = @evaluationRunEntityId

		)

	)

END

IF NULLIF(@userAttributes,'') is null

BEGIN

	 UPDATE Evaluation_Runs SET User_Attributes = 

	 (

		select Target_Criteria from Evaluations where Evaluation_Id = @evaluationId

	 ) 

	 where Evaluation_Id = @evaluationId and Evaluation_Run_Id = @evaluationRunId

END





IF @evaluationType = 4

BEGIN 

INSERT INTO Evaluation_Audiences

	(

		Evaluation_Id,

		Evaluation_Run_Id,

		Evaluator_User_Id,

		Evaluatee_User_Id,

		Evaluation_Category,

		Evaluation_Status,

		Updated_On

	)

	select

	@evaluationId,

	@evaluationRunId,

	User_Id,

	User_Id,

	1,

	0,

	GETUTCDATE()

	from

	Journey_Users 

	where 

	Journey_Id = @entityId AND

	@evaluationRunEntityId is null 

END



select  @evaluationRunId;



END
GO


-- Adding new widget config for newSearch
IF NOT EXISTS(select 1 FROM Application_Settings where Setting_Id = 34 
	AND JSON_QUERY(Setting_Value, '$.learnerLandingPage.default.widgets') LIKE '%learnerSearch%')
BEGIN
	Declare @allowedFilterFacets nvarchar(max) = JSON_QUERY('[{"fieldName":"PARTNER_NAME","type":1},{"fieldName":"ESTIMATED_DURATION","type":2},{"fieldName":"LANGUAGES","type":2}]');
	UPDATE Application_Settings 
	SET Setting_Value = 
		JSON_MODIFY(Setting_Value, 'append $.learnerLandingPage.default.widgets', 
			JSON_QUERY('{ "componentId": "learnerSearch", "title": "Learner Search", "allowedFilterFacets":' + @allowedFilterFacets + '}')
		) 
	where Setting_Id = 34
END
GO

-- Adding new widgetorder config for newSearch
/* IF NOT EXISTS(select 1 FROM Application_Settings where Setting_Id = 34 
AND JSON_QUERY(Setting_Value, '$.learnerLandingPage.default.widgetsOrdering') LIKE '%learnerSearch%')
BEGIN
Declare @json nvarchar(max) = (SELECT JSON_QUERY(Setting_Value, '$.learnerLandingPage.default.widgetsOrdering') From Application_Settings Where Setting_Id = 34);
Declare @jsonnew nvarchar(max) = '["learnerSearch"]';
SELECT @jsonnew = JSON_MODIFY(
   @jsonnew,
   'append $',
   [value]
)
FROM OPENJSON(@json)
	UPDATE Application_Settings 
	SET Setting_Value = 
		JSON_MODIFY(Setting_Value, '$.learnerLandingPage.default.widgetsOrdering', JSON_QUERY(@jsonnew)) 
	where Setting_Id = 34
END
GO*/
