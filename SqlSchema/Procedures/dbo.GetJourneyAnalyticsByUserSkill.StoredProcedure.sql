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
WHERE jse.Journey_Id =@journeyId and suma.User_Context_Id = 2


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