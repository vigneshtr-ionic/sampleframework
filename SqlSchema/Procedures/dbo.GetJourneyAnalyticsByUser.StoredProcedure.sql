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
JU.User_Id,
M.Module_ID,
MA.Is_Complete
FROM  Journey_Users AS JU
JOIN  Journey_Skills_Plan AS JSP ON JSP.Journey_Id = JU.Journey_Id
JOIN Skills AS S ON JSP.Skill_Id = S.Skill_Id
JOIN Modules AS M ON m.Skill_ID = S.Skill_ID OR ( M.All_Skill_IDS IS NULL OR (ISJSON(M.All_Skill_IDS) = 1 AND EXISTS(SELECT Value FROM OPENJSON(M.All_Skill_IDS,'$') WHERE Value = S.Disprz_Skill_Id)) )
JOIN Module_Audiences AS MA ON MA.Module_ID = M.Module_ID AND JU.User_Id = MA.User_Id
JOIN Journey_Skill_Enrollments AS JSE ON JSE.Skill_Id = S.Skill_Id AND JSE.User_Id = JU.User_Id AND JSE.Journey_Id = @journeyId
WHERE  MA.Published_On > @journeyLaunchedDate AND JU.Journey_Id = @journeyId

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