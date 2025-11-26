


Update Application_Settings set Setting_Value = JSON_MODIFY(Setting_Value,'$.journeyFeatureConfiguration.isDripJourneyEnabled ',CAST(0 AS BIT)) where Setting_Id = 42
GO

Update Application_Settings set Setting_Value = JSON_MODIFY(Setting_Value,'$.journeyFeatureConfiguration.journeySequenceWebUrl ',N'https://standardjourneys-mfe.disprz.com/#/sequence-modules') where Setting_Id = 42
GO


INSERT INTO Journey_Mandatory_Learning(Journey_Id,Learning_Item_Type,Learning_Item_Id,Meta_Data,Updated_On,Skill_Id,Order_No,Launch_Day)
Select 
jm.Journey_Id,
1,
cast(jm.Module_Id as nvarchar(400)),
'',
jm.Updated_On,
m.Skill_ID,
jm.Order_No,
null
FROM
Journey_Modules jm
INNER JOIN Modules m on m.Module_ID = jm.Module_Id
LEFT OUTER JOIN Journey_Mandatory_Learning jml ON  jml.Journey_Id = jm.Journey_Id where jml.Journey_Id is null
GO
---- End of Script 1


/****** Object:  StoredProcedure [dbo].[UpdateJourneySummaryForUser]    Script Date: 14-12-2021 16:43:00 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
ALTER         PROCEDURE [dbo].[UpdateJourneySummaryForUser]
	@userIds NVARCHAR(MAX),
	@journeyId INT
AS
BEGIN

DECLARE @userId INT;

--drop table if exists #tmpJourneyElement
--drop table if exists #tmpJourneyEvaluationInfo
--drop table if exists #tmpUserIds
--drop table if exists #tmpJourneySummary

CREATE TABLE #tmpJourneyElement
(
	elementId INT,
	isComplete BIT,
	userId INT
)

CREATE TABLE #tmpJourneyEvaluationInfo
(
	Journey_Id INT,
	Evaluation_Id INT,
	Evaluation_Run_Id INT,
	User_Id INT
)

CREATE TABLE #tmpUserIds
(
	userId INT
)

INSERT INTO #tmpUserIds
Select CAST(value as INT) from string_split(@userIds,',')

DECLARE @elementCount INT = (Select count(1) From Journey_Mandatory_Learning WHERE Journey_Id = @journeyId)

IF @elementCount > 0
BEGIN

	INSERT INTO #tmpJourneyElement
	Select
	jm.Learning_Item_Id,
	ma.Is_Complete,
	ma.User_Id
	From
	Journey_Mandatory_Learning jm
	INNER JOIN Module_Audiences ma ON jm.Learning_Item_Id = ma.Module_ID
	INNER JOIN #tmpUserIds ON ma.User_Id = #tmpUserIds.userId
	WHERE jm.Journey_Id = @journeyId and jm.Learning_Item_Type = 1

	INSERT INTO #tmpJourneyElement
	Select
	jm.Learning_Item_Id,
	aa.Is_Complete,
	aa.User_Id
	From
	Journey_Mandatory_Learning jm
	INNER JOIN Artifacts ar on ar.Id = jm.Learning_Item_Id
	INNER JOIN Artifact_Audiences aa ON ar.Artifact_Id = aa.Artifact_Id
	INNER JOIN #tmpUserIds ON aa.User_Id = #tmpUserIds.userId
	WHERE jm.Journey_Id = @journeyId and jm.Learning_Item_Type = 2

	INSERT INTO #tmpJourneyEvaluationInfo
	Select
	jm.Journey_Id,
	Evaluation_Id,
	Evaluation_Run_Id,
	ju.User_Id
	From 
	Journey_Mandatory_Learning jm
	INNER JOIN Journey_Users ju on jm.Journey_Id = ju.Journey_Id
	CROSS APPLY OPENJSON(ju.Journey_User_Meta)
	WITH(
		EvaluationRuns nvarchar(MAX)  '$.evaluationRuns' AS JSON
	)
	CROSS APPLY OPENJSON(EvaluationRuns) WITH (
		LaunchDay INT '$.launchDay',
		Evaluation nvarchar(max) '$.evaluations' AS JSON
	)
	CROSS APPLY OPENJSON(Evaluation) WITH (
		Evaluation_Id INT '$.evaluationId',
		Evaluation_Run_Id INT '$.evaluationRunId'
	)
	GROUP BY jm.Journey_Id, Evaluation_Id, Evaluation_Run_Id, ju.User_Id

	INSERT INTO #tmpJourneyElement
	Select
	ea.Evaluation_Id,
	case when AVG(ea.Evaluation_Status) = 1 then 1 else 0 end,
	ea.Evaluatee_User_Id
	From
	Journey_Mandatory_Learning jm
	INNER JOIN #tmpJourneyEvaluationInfo je on je.Journey_Id = jm.Journey_Id and jm.Learning_Item_Id = je.Evaluation_Id
	INNER JOIN Evaluation_Audiences ea on ea.Evaluation_Id = je.Evaluation_Id and ea.Evaluation_Run_Id = je.Evaluation_Run_Id and ea.Evaluatee_User_Id = je.User_Id
	INNER JOIN #tmpUserIds ON ea.Evaluatee_User_Id = #tmpUserIds.userId
	WHERE jm.Journey_Id = @journeyId and jm.Learning_Item_Type = 4
	GROUP BY ea.Evaluation_Id, ea.Evaluation_Run_Id, ea.Evaluatee_User_Id

	CREATE TABLE #tmpJourneySummary
	(
		Journey_Id INT,
		User_Id INT,
		Learning_Items_Assigned INT,
		Learning_Items_Completed INT,
		Learning_Items_Count INT,
		Is_Complete INT
	)

	INSERT INTO #tmpJourneySummary
		SELECT 
		@journeyId,
		userId,
		(SELECT COUNT(1) FROM #tmpJourneyElement where userId = #tmpUserIds.userId)
		,(SELECT ISNULL(SUM( CASE WHEN isComplete = 1 THEN 1 ELSE 0 END),0) FROM #tmpJourneyElement where userId = #tmpUserIds.userId)
		,@elementCount
		,(SELECT CASE WHEN (SUM( CASE WHEN isComplete = 1 THEN 1 ELSE 0 END) = @elementCount)  THEN 1 ELSE 0 END FROM #tmpJourneyElement where userId = #tmpUserIds.userId)
		FROM #tmpUserIds

	--Updating existing records
	UPDATE Journey_User_Summary
		SET Is_Complete =  #tmpJourneySummary.Is_Complete,
		Learning_Items_Assigned = #tmpJourneySummary.Learning_Items_Assigned,
		Learning_Items_Completed = #tmpJourneySummary.Learning_Items_Completed,
		Learning_Items_Count =  #tmpJourneySummary.Learning_Items_Count
		FROM Journey_User_Summary
		JOIN #tmpJourneySummary on Journey_User_Summary.User_Id = #tmpJourneySummary.User_Id
		WHERE Journey_User_Summary.Journey_Id = @journeyId
		
	--Inserting records if not already present in the table
	INSERT INTO Journey_User_Summary(Journey_Id,User_Id,Learning_Items_Assigned,Learning_Items_Completed,Learning_Items_Count,Is_Complete)
	SELECT 
	#tmpJourneySummary.Journey_Id,
	#tmpJourneySummary.User_Id,
	#tmpJourneySummary.Learning_Items_Assigned,
	#tmpJourneySummary.Learning_Items_Completed,
	#tmpJourneySummary.Learning_Items_Count,
	#tmpJourneySummary.Is_Complete
	from #tmpJourneySummary
	LEFT JOIN Journey_User_Summary on #tmpJourneySummary.Journey_Id = Journey_User_Summary.Journey_Id
	AND #tmpJourneySummary.User_Id = Journey_User_Summary.User_Id
	WHERE Journey_User_Summary.User_Id IS NULL
END
ELSE
	BEGIN
	INSERT INTO #tmpUserIds
	Select CAST(value as INT) from string_split(@userIds,',')
	--Updating the Existing Records Counts to 0 when Journey has no Items.
	UPDATE Journey_User_Summary
		SET Is_Complete =  0,
		Learning_Items_Assigned = 0,
		Learning_Items_Completed = 0,
		Learning_Items_Count =  0
		FROM Journey_User_Summary
		JOIN #tmpUserIds on Journey_User_Summary.User_Id = #tmpUserIds.userId
		WHERE Journey_User_Summary.Journey_Id = @journeyId
	END
END
GO
---- End of Script 2


CREATE OR ALTER   PROCEDURE [dbo].[GetSkillsForUserAndProgram]
    @userId INT,
    @programId INT,
    @programCategoryId INT = NULL
AS
BEGIN

    CREATE TABLE #tblExplorableModuleIds (Skill_Id INT NULL DEFAULT 0, Module_Id INT NOT NULL);
    INSERT INTO #tblExplorableModuleIds (Module_Id)
    EXEC [AssessModuleAccessibilityForLearners] null, @userId,@programId;

    UPDATE #tblExplorableModuleIds  
 SET    #tblExplorableModuleIds.Skill_Id = Modules.Skill_ID  
 FROM   #tblExplorableModuleIds
        INNER JOIN Modules ON #tblExplorableModuleIds.Module_Id = Modules.Module_ID;

    SELECT
        Skills.Skill_ID as skillId,
        Skill_Name as name,
        Skill_Description as description,
        Skill_Image_URL as imageUrl,
        Skill_Learners_Count as learnersCount,
        Skill_Modules_Count as modulesCount,
        (case when Skill_Learners_Count > 0 then Skill_Learners_Count - 1 else 0 end) as peersCount,
        Skill_Masters_Count as skillMastersCount,
        Program_Name as programName,
        Program_Description as programDescription,
        Programs.Program_Id as programId,
        Program_Category_Id as programCategoryId,
        Program_Categories.Category_Name as programCategoryName,
        Skill_User_Role_Name AS skillUserRoleName,
        Current_Competency_Level as competencyLevel,
        cast(1 as bit) as isAccessible,
        Is_User_Self_Enrolled as isSelfEnrolled,
        (SELECT COUNT(Module_Id) FROM #tblExplorableModuleIds Where Skill_Id = Skill_Users_Mapping.Skill_Id) as explorableModulesCount,
		CASE WHEN Skill_Users_Mapping.Meta_Data is not null and Skill_Users_Mapping.Meta_Data <> '' and ISJSON(Skill_Users_Mapping.Meta_Data) > 0 AND JSON_Value(Skill_Users_Mapping.Meta_Data,'$.isSkillPinned') IS NOT NULL
        THEN JSON_Value(Skill_Users_Mapping.Meta_Data,'$.isSkillPinned')  ELSE CAST(0 as bit)  END as isSkillPinned
    from Skill_Users_Mapping
        inner join Skills on Skill_Users_Mapping.Skill_Id = Skills.Skill_Id
        inner join Programs on Skills.Program_Id = Programs.Program_Id
        left join Program_Categories on Program_Categories.Category_Id = Programs.Program_Category_Id
    where User_Id = @userId
        and User_Context_Id = 2
        and Programs.Program_Id = ISNULL(@programId,Programs.Program_Id)
        and ( @programCategoryId IS NULL or Program_Categories.Category_Id = @programCategoryId )
        
END 
GO
---- End of Script 3


CREATE OR ALTER           FUNCTION [dbo].[GetStandardJourneyCompletionForUser]
 ( @userId INT, @journeyId INT ) 
RETURNS DECIMAL(18,2)
AS
BEGIN
DECLARE @completionPercentage DECIMAL(18,2) = 0;

DECLARE @journeyLearningItemCount INT = (SELECT COUNT(1) FROM Journey_Mandatory_Learning WHERE Journey_Id = @journeyId)

IF(@journeyLearningItemCount > 0)
BEGIN	

DECLARE @UserItemCompletions TABLE (
		id NVARCHAR(MAX), isComplete INT
	);


INSERT INTO @UserItemCompletions
SELECT
Learning_Item_Id,
CASE 
WHEN Learning_Item_Type = 1 
THEN 
	(SELECT CASE WHEN is_complete = 1 THEN 1 ELSE 0 END From Module_audiences WHERE Module_id = CAST(Learning_Item_Id as INT) AND User_id = @userId)
WHEN Learning_Item_Type = 2 
THEN
	(SELECT CASE WHEN is_complete = 1 THEN 1 ELSE 0 END From Artifact_Audiences aa
	INNER JOIN Artifacts a ON aa.artifact_id = a.Artifact_Id
	WHERE a.id = CAST(Learning_Item_Id as INT) AND aa.User_id = @userId)
WHEN Learning_Item_Type = 4
THEN
	(SELECT CASE WHEN Evaluation_Status = 1 THEN 1 ELSE 0 END From Evaluation_Audiences WHERE Evaluation_Run_Id = CAST(Learning_Item_Id as INT) AND Evaluator_User_Id = @userId  AND Evaluatee_User_Id = @userId)
END
FROM Journey_Mandatory_Learning  WHERE Journey_Id = @journeyId

	DECLARE @journeyItemsCompletedCount INT = 
	(
		SELECT SUM(isComplete) FROM @UserItemCompletions
	)

	SET @completionPercentage =  @journeyItemsCompletedCount/@journeyLearningItemCount
END

return @completionPercentage * 100
END
GO
---- End of Script 4


/****** Object:  StoredProcedure [dbo].[UpdateJourneySummaryForUser]    Script Date: 14-12-2021 16:43:00 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
ALTER         PROCEDURE [dbo].[UpdateJourneySummaryForUser]
	@userIds NVARCHAR(MAX),
	@journeyId INT
AS
BEGIN

DECLARE @userId INT;

--drop table if exists #tmpJourneyElement
--drop table if exists #tmpJourneyEvaluationInfo
--drop table if exists #tmpUserIds
--drop table if exists #tmpJourneySummary

CREATE TABLE #tmpJourneyElement
(
	elementId INT,
	isComplete BIT,
	userId INT
)

CREATE TABLE #tmpJourneyEvaluationInfo
(
	Journey_Id INT,
	Evaluation_Id INT,
	Evaluation_Run_Id INT,
	User_Id INT
)

CREATE TABLE #tmpUserIds
(
	userId INT
)

INSERT INTO #tmpUserIds
Select CAST(value as INT) from string_split(@userIds,',')

DECLARE @elementCount INT = (Select count(1) From Journey_Mandatory_Learning WHERE Journey_Id = @journeyId)

IF @elementCount > 0
BEGIN

	INSERT INTO #tmpJourneyElement
	Select
	jm.Learning_Item_Id,
	ma.Is_Complete,
	ma.User_Id
	From
	Journey_Mandatory_Learning jm
	INNER JOIN Module_Audiences ma ON jm.Learning_Item_Id = ma.Module_ID
	INNER JOIN #tmpUserIds ON ma.User_Id = #tmpUserIds.userId
	WHERE jm.Journey_Id = @journeyId and jm.Learning_Item_Type = 1

	INSERT INTO #tmpJourneyElement
	Select
	jm.Learning_Item_Id,
	aa.Is_Complete,
	aa.User_Id
	From
	Journey_Mandatory_Learning jm
	INNER JOIN Artifacts ar on ar.Id = jm.Learning_Item_Id
	INNER JOIN Artifact_Audiences aa ON ar.Artifact_Id = aa.Artifact_Id
	INNER JOIN #tmpUserIds ON aa.User_Id = #tmpUserIds.userId
	WHERE jm.Journey_Id = @journeyId and jm.Learning_Item_Type = 2

	INSERT INTO #tmpJourneyEvaluationInfo
	Select
	jm.Journey_Id,
	Evaluation_Id,
	Evaluation_Run_Id,
	ju.User_Id
	From 
	Journey_Mandatory_Learning jm
	INNER JOIN Journey_Users ju on jm.Journey_Id = ju.Journey_Id
	CROSS APPLY OPENJSON(ju.Journey_User_Meta)
	WITH(
		EvaluationRuns nvarchar(MAX)  '$.evaluationRuns' AS JSON
	)
	CROSS APPLY OPENJSON(EvaluationRuns) WITH (
		LaunchDay INT '$.launchDay',
		Evaluation nvarchar(max) '$.evaluations' AS JSON
	)
	CROSS APPLY OPENJSON(Evaluation) WITH (
		Evaluation_Id INT '$.evaluationId',
		Evaluation_Run_Id INT '$.evaluationRunId'
	)
	GROUP BY jm.Journey_Id, Evaluation_Id, Evaluation_Run_Id, ju.User_Id

	INSERT INTO #tmpJourneyElement
	Select
	ea.Evaluation_Id,
	case when AVG(ea.Evaluation_Status) = 1 then 1 else 0 end,
	ea.Evaluatee_User_Id
	From
	Journey_Mandatory_Learning jm
	INNER JOIN #tmpJourneyEvaluationInfo je on je.Journey_Id = jm.Journey_Id and jm.Learning_Item_Id = je.Evaluation_Id
	INNER JOIN Evaluation_Audiences ea on ea.Evaluation_Id = je.Evaluation_Id and ea.Evaluation_Run_Id = je.Evaluation_Run_Id and ea.Evaluatee_User_Id = je.User_Id
	INNER JOIN #tmpUserIds ON ea.Evaluatee_User_Id = #tmpUserIds.userId
	WHERE jm.Journey_Id = @journeyId and jm.Learning_Item_Type = 4
	GROUP BY ea.Evaluation_Id, ea.Evaluation_Run_Id, ea.Evaluatee_User_Id

	CREATE TABLE #tmpJourneySummary
	(
		Journey_Id INT,
		User_Id INT,
		Learning_Items_Assigned INT,
		Learning_Items_Completed INT,
		Learning_Items_Count INT,
		Is_Complete INT
	)

	INSERT INTO #tmpJourneySummary
		SELECT 
		@journeyId,
		userId,
		(SELECT COUNT(1) FROM #tmpJourneyElement where userId = #tmpUserIds.userId)
		,(SELECT ISNULL(SUM( CASE WHEN isComplete = 1 THEN 1 ELSE 0 END),0) FROM #tmpJourneyElement where userId = #tmpUserIds.userId)
		,@elementCount
		,(SELECT CASE WHEN (SUM( CASE WHEN isComplete = 1 THEN 1 ELSE 0 END) = @elementCount)  THEN 1 ELSE 0 END FROM #tmpJourneyElement where userId = #tmpUserIds.userId)
		FROM #tmpUserIds

	--Updating existing records
	UPDATE Journey_User_Summary
		SET Is_Complete =  #tmpJourneySummary.Is_Complete,
		Learning_Items_Assigned = #tmpJourneySummary.Learning_Items_Assigned,
		Learning_Items_Completed = #tmpJourneySummary.Learning_Items_Completed,
		Learning_Items_Count =  #tmpJourneySummary.Learning_Items_Count
		FROM Journey_User_Summary
		JOIN #tmpJourneySummary on Journey_User_Summary.User_Id = #tmpJourneySummary.User_Id
		WHERE Journey_User_Summary.Journey_Id = @journeyId
		
	--Inserting records if not already present in the table
	INSERT INTO Journey_User_Summary(Journey_Id,User_Id,Learning_Items_Assigned,Learning_Items_Completed,Learning_Items_Count,Is_Complete)
	SELECT 
	#tmpJourneySummary.Journey_Id,
	#tmpJourneySummary.User_Id,
	#tmpJourneySummary.Learning_Items_Assigned,
	#tmpJourneySummary.Learning_Items_Completed,
	#tmpJourneySummary.Learning_Items_Count,
	#tmpJourneySummary.Is_Complete
	from #tmpJourneySummary
	LEFT JOIN Journey_User_Summary on #tmpJourneySummary.Journey_Id = Journey_User_Summary.Journey_Id
	AND #tmpJourneySummary.User_Id = Journey_User_Summary.User_Id
	WHERE Journey_User_Summary.User_Id IS NULL
END
ELSE
	BEGIN
	INSERT INTO #tmpUserIds
	Select CAST(value as INT) from string_split(@userIds,',')
	--Updating the Existing Records Counts to 0 when Journey has no Items.
	UPDATE Journey_User_Summary
		SET Is_Complete =  0,
		Learning_Items_Assigned = 0,
		Learning_Items_Completed = 0,
		Learning_Items_Count =  0
		FROM Journey_User_Summary
		JOIN #tmpUserIds on Journey_User_Summary.User_Id = #tmpUserIds.userId
		WHERE Journey_User_Summary.Journey_Id = @journeyId
	END
END
GO
---- End of Script 5


/****** Object:  StoredProcedure [dbo].[UpdateJourneySummaryForUser]    Script Date: 14-12-2021 16:43:00 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
ALTER         PROCEDURE [dbo].[UpdateJourneySummaryForUser]
	@userIds NVARCHAR(MAX),
	@journeyId INT
AS
BEGIN

DECLARE @userId INT;

--drop table if exists #tmpJourneyElement
--drop table if exists #tmpJourneyEvaluationInfo
--drop table if exists #tmpUserIds
--drop table if exists #tmpJourneySummary

CREATE TABLE #tmpJourneyElement
(
	elementId INT,
	isComplete BIT,
	userId INT
)

CREATE TABLE #tmpJourneyEvaluationInfo
(
	Journey_Id INT,
	Evaluation_Id INT,
	Evaluation_Run_Id INT,
	User_Id INT
)

CREATE TABLE #tmpUserIds
(
	userId INT
)

INSERT INTO #tmpUserIds
Select CAST(value as INT) from string_split(@userIds,',')

DECLARE @elementCount INT = (Select count(1) From Journey_Mandatory_Learning WHERE Journey_Id = @journeyId)

IF @elementCount > 0
BEGIN

	INSERT INTO #tmpJourneyElement
	Select
	jm.Learning_Item_Id,
	ma.Is_Complete,
	ma.User_Id
	From
	Journey_Mandatory_Learning jm
	INNER JOIN Module_Audiences ma ON jm.Learning_Item_Id = ma.Module_ID
	INNER JOIN #tmpUserIds ON ma.User_Id = #tmpUserIds.userId
	WHERE jm.Journey_Id = @journeyId and jm.Learning_Item_Type = 1

	INSERT INTO #tmpJourneyElement
	Select
	jm.Learning_Item_Id,
	aa.Is_Complete,
	aa.User_Id
	From
	Journey_Mandatory_Learning jm
	INNER JOIN Artifacts ar on ar.Id = jm.Learning_Item_Id
	INNER JOIN Artifact_Audiences aa ON ar.Artifact_Id = aa.Artifact_Id
	INNER JOIN #tmpUserIds ON aa.User_Id = #tmpUserIds.userId
	WHERE jm.Journey_Id = @journeyId and jm.Learning_Item_Type = 2

	INSERT INTO #tmpJourneyEvaluationInfo
	Select
	jm.Journey_Id,
	Evaluation_Id,
	Evaluation_Run_Id,
	ju.User_Id
	From 
	Journey_Mandatory_Learning jm
	INNER JOIN Journey_Users ju on jm.Journey_Id = ju.Journey_Id
	CROSS APPLY OPENJSON(ju.Journey_User_Meta)
	WITH(
		EvaluationRuns nvarchar(MAX)  '$.evaluationRuns' AS JSON
	)
	CROSS APPLY OPENJSON(EvaluationRuns) WITH (
		LaunchDay INT '$.launchDay',
		Evaluation nvarchar(max) '$.evaluations' AS JSON
	)
	CROSS APPLY OPENJSON(Evaluation) WITH (
		Evaluation_Id INT '$.evaluationId',
		Evaluation_Run_Id INT '$.evaluationRunId'
	)
	GROUP BY jm.Journey_Id, Evaluation_Id, Evaluation_Run_Id, ju.User_Id

	INSERT INTO #tmpJourneyElement
	Select
	ea.Evaluation_Id,
	case when AVG(ea.Evaluation_Status) = 1 then 1 else 0 end,
	ea.Evaluatee_User_Id
	From
	Journey_Mandatory_Learning jm
	INNER JOIN #tmpJourneyEvaluationInfo je on je.Journey_Id = jm.Journey_Id and jm.Learning_Item_Id = je.Evaluation_Id
	INNER JOIN Evaluation_Audiences ea on ea.Evaluation_Id = je.Evaluation_Id and ea.Evaluation_Run_Id = je.Evaluation_Run_Id and ea.Evaluatee_User_Id = je.User_Id
	INNER JOIN #tmpUserIds ON ea.Evaluatee_User_Id = #tmpUserIds.userId
	WHERE jm.Journey_Id = @journeyId and jm.Learning_Item_Type = 4
	GROUP BY ea.Evaluation_Id, ea.Evaluation_Run_Id, ea.Evaluatee_User_Id

	CREATE TABLE #tmpJourneySummary
	(
		Journey_Id INT,
		User_Id INT,
		Learning_Items_Assigned INT,
		Learning_Items_Completed INT,
		Learning_Items_Count INT,
		Is_Complete INT
	)

	INSERT INTO #tmpJourneySummary
		SELECT 
		@journeyId,
		userId,
		(SELECT COUNT(1) FROM #tmpJourneyElement where userId = #tmpUserIds.userId)
		,(SELECT ISNULL(SUM( CASE WHEN isComplete = 1 THEN 1 ELSE 0 END),0) FROM #tmpJourneyElement where userId = #tmpUserIds.userId)
		,@elementCount
		,(SELECT CASE WHEN (SUM( CASE WHEN isComplete = 1 THEN 1 ELSE 0 END) = @elementCount)  THEN 1 ELSE 0 END FROM #tmpJourneyElement where userId = #tmpUserIds.userId)
		FROM #tmpUserIds

	--Updating existing records
	UPDATE Journey_User_Summary
		SET Is_Complete =  #tmpJourneySummary.Is_Complete,
		Learning_Items_Assigned = #tmpJourneySummary.Learning_Items_Assigned,
		Learning_Items_Completed = #tmpJourneySummary.Learning_Items_Completed,
		Learning_Items_Count =  #tmpJourneySummary.Learning_Items_Count
		FROM Journey_User_Summary
		JOIN #tmpJourneySummary on Journey_User_Summary.User_Id = #tmpJourneySummary.User_Id
		WHERE Journey_User_Summary.Journey_Id = @journeyId
		
	--Inserting records if not already present in the table
	INSERT INTO Journey_User_Summary(Journey_Id,User_Id,Learning_Items_Assigned,Learning_Items_Completed,Learning_Items_Count,Is_Complete)
	SELECT 
	#tmpJourneySummary.Journey_Id,
	#tmpJourneySummary.User_Id,
	#tmpJourneySummary.Learning_Items_Assigned,
	#tmpJourneySummary.Learning_Items_Completed,
	#tmpJourneySummary.Learning_Items_Count,
	#tmpJourneySummary.Is_Complete
	from #tmpJourneySummary
	LEFT JOIN Journey_User_Summary on #tmpJourneySummary.Journey_Id = Journey_User_Summary.Journey_Id
	AND #tmpJourneySummary.User_Id = Journey_User_Summary.User_Id
	WHERE Journey_User_Summary.User_Id IS NULL
END
ELSE
	BEGIN
	INSERT INTO #tmpUserIds
	Select CAST(value as INT) from string_split(@userIds,',')
	--Updating the Existing Records Counts to 0 when Journey has no Items.
	UPDATE Journey_User_Summary
		SET Is_Complete =  0,
		Learning_Items_Assigned = 0,
		Learning_Items_Completed = 0,
		Learning_Items_Count =  0
		FROM Journey_User_Summary
		JOIN #tmpUserIds on Journey_User_Summary.User_Id = #tmpUserIds.userId
		WHERE Journey_User_Summary.Journey_Id = @journeyId
	END
END
GO
---- End of Script 6


/****** Object:  StoredProcedure [dbo].[UpdateJourneySummaryForUser]    Script Date: 14-12-2021 16:43:00 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
ALTER         PROCEDURE [dbo].[UpdateJourneySummaryForUser]
	@userIds NVARCHAR(MAX),
	@journeyId INT
AS
BEGIN

DECLARE @userId INT;

--drop table if exists #tmpJourneyElement
--drop table if exists #tmpJourneyEvaluationInfo
--drop table if exists #tmpUserIds
--drop table if exists #tmpJourneySummary

CREATE TABLE #tmpJourneyElement
(
	elementId INT,
	isComplete BIT,
	userId INT
)

CREATE TABLE #tmpJourneyEvaluationInfo
(
	Journey_Id INT,
	Evaluation_Id INT,
	Evaluation_Run_Id INT,
	User_Id INT
)

CREATE TABLE #tmpUserIds
(
	userId INT
)

INSERT INTO #tmpUserIds
Select CAST(value as INT) from string_split(@userIds,',')

DECLARE @elementCount INT = (Select count(1) From Journey_Mandatory_Learning WHERE Journey_Id = @journeyId)

IF @elementCount > 0
BEGIN

	INSERT INTO #tmpJourneyElement
	Select
	jm.Learning_Item_Id,
	ma.Is_Complete,
	ma.User_Id
	From
	Journey_Mandatory_Learning jm
	INNER JOIN Module_Audiences ma ON jm.Learning_Item_Id = ma.Module_ID
	INNER JOIN #tmpUserIds ON ma.User_Id = #tmpUserIds.userId
	WHERE jm.Journey_Id = @journeyId and jm.Learning_Item_Type = 1

	INSERT INTO #tmpJourneyElement
	Select
	jm.Learning_Item_Id,
	aa.Is_Complete,
	aa.User_Id
	From
	Journey_Mandatory_Learning jm
	INNER JOIN Artifacts ar on ar.Id = jm.Learning_Item_Id
	INNER JOIN Artifact_Audiences aa ON ar.Artifact_Id = aa.Artifact_Id
	INNER JOIN #tmpUserIds ON aa.User_Id = #tmpUserIds.userId
	WHERE jm.Journey_Id = @journeyId and jm.Learning_Item_Type = 2

	INSERT INTO #tmpJourneyEvaluationInfo
	Select
	jm.Journey_Id,
	Evaluation_Id,
	Evaluation_Run_Id,
	ju.User_Id
	From 
	Journey_Mandatory_Learning jm
	INNER JOIN Journey_Users ju on jm.Journey_Id = ju.Journey_Id
	CROSS APPLY OPENJSON(ju.Journey_User_Meta)
	WITH(
		EvaluationRuns nvarchar(MAX)  '$.evaluationRuns' AS JSON
	)
	CROSS APPLY OPENJSON(EvaluationRuns) WITH (
		LaunchDay INT '$.launchDay',
		Evaluation nvarchar(max) '$.evaluations' AS JSON
	)
	CROSS APPLY OPENJSON(Evaluation) WITH (
		Evaluation_Id INT '$.evaluationId',
		Evaluation_Run_Id INT '$.evaluationRunId'
	)
	GROUP BY jm.Journey_Id, Evaluation_Id, Evaluation_Run_Id, ju.User_Id

	INSERT INTO #tmpJourneyElement
	Select
	ea.Evaluation_Id,
	case when AVG(ea.Evaluation_Status) = 1 then 1 else 0 end,
	ea.Evaluatee_User_Id
	From
	Journey_Mandatory_Learning jm
	INNER JOIN #tmpJourneyEvaluationInfo je on je.Journey_Id = jm.Journey_Id and jm.Learning_Item_Id = je.Evaluation_Id
	INNER JOIN Evaluation_Audiences ea on ea.Evaluation_Id = je.Evaluation_Id and ea.Evaluation_Run_Id = je.Evaluation_Run_Id and ea.Evaluatee_User_Id = je.User_Id
	INNER JOIN #tmpUserIds ON ea.Evaluatee_User_Id = #tmpUserIds.userId
	WHERE jm.Journey_Id = @journeyId and jm.Learning_Item_Type = 4
	GROUP BY ea.Evaluation_Id, ea.Evaluation_Run_Id, ea.Evaluatee_User_Id

	CREATE TABLE #tmpJourneySummary
	(
		Journey_Id INT,
		User_Id INT,
		Learning_Items_Assigned INT,
		Learning_Items_Completed INT,
		Learning_Items_Count INT,
		Is_Complete INT
	)

	INSERT INTO #tmpJourneySummary
		SELECT 
		@journeyId,
		userId,
		(SELECT COUNT(1) FROM #tmpJourneyElement where userId = #tmpUserIds.userId)
		,(SELECT ISNULL(SUM( CASE WHEN isComplete = 1 THEN 1 ELSE 0 END),0) FROM #tmpJourneyElement where userId = #tmpUserIds.userId)
		,@elementCount
		,(SELECT CASE WHEN (SUM( CASE WHEN isComplete = 1 THEN 1 ELSE 0 END) = @elementCount)  THEN 1 ELSE 0 END FROM #tmpJourneyElement where userId = #tmpUserIds.userId)
		FROM #tmpUserIds

	--Updating existing records
	UPDATE Journey_User_Summary
		SET Is_Complete =  #tmpJourneySummary.Is_Complete,
		Learning_Items_Assigned = #tmpJourneySummary.Learning_Items_Assigned,
		Learning_Items_Completed = #tmpJourneySummary.Learning_Items_Completed,
		Learning_Items_Count =  #tmpJourneySummary.Learning_Items_Count
		FROM Journey_User_Summary
		JOIN #tmpJourneySummary on Journey_User_Summary.User_Id = #tmpJourneySummary.User_Id
		WHERE Journey_User_Summary.Journey_Id = @journeyId
		
	--Inserting records if not already present in the table
	INSERT INTO Journey_User_Summary(Journey_Id,User_Id,Learning_Items_Assigned,Learning_Items_Completed,Learning_Items_Count,Is_Complete)
	SELECT 
	#tmpJourneySummary.Journey_Id,
	#tmpJourneySummary.User_Id,
	#tmpJourneySummary.Learning_Items_Assigned,
	#tmpJourneySummary.Learning_Items_Completed,
	#tmpJourneySummary.Learning_Items_Count,
	#tmpJourneySummary.Is_Complete
	from #tmpJourneySummary
	LEFT JOIN Journey_User_Summary on #tmpJourneySummary.Journey_Id = Journey_User_Summary.Journey_Id
	AND #tmpJourneySummary.User_Id = Journey_User_Summary.User_Id
	WHERE Journey_User_Summary.User_Id IS NULL
END
ELSE
	BEGIN
	INSERT INTO #tmpUserIds
	Select CAST(value as INT) from string_split(@userIds,',')
	--Updating the Existing Records Counts to 0 when Journey has no Items.
	UPDATE Journey_User_Summary
		SET Is_Complete =  0,
		Learning_Items_Assigned = 0,
		Learning_Items_Completed = 0,
		Learning_Items_Count =  0
		FROM Journey_User_Summary
		JOIN #tmpUserIds on Journey_User_Summary.User_Id = #tmpUserIds.userId
		WHERE Journey_User_Summary.Journey_Id = @journeyId
	END
END
GO
---- End of Script 7


IF COL_LENGTH('Artifact_Audiences', 'Started_On') IS NULL
    BEGIN
        ALTER TABLE [dbo].[Artifact_Audiences]
            ADD Started_On datetime NULL
    END
GO

IF COL_LENGTH('Artifact_Audiences_DELETED', 'Started_On') IS NULL
    BEGIN
        ALTER TABLE [dbo].[Artifact_Audiences_DELETED]
            ADD Started_On datetime NULL
    END
GO
---- End of Script 8


Update Artifact_Audiences set  Started_On = Enrolled_On where Started_On is null
Go
---- End of Script 9


/****** Object:  StoredProcedure [dbo].[DeleteUsers]    Script Date: 07/04/21 9:14:36 PM ******/
DROP PROCEDURE [dbo].[DeleteUsers]
GO
/****** Object:  StoredProcedure [dbo].[DeleteUsers]    Script Date: 07/04/21 9:14:36 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE    PROCEDURE [dbo].[DeleteUsers]    
 @userIds NVARCHAR(max),    
 @isK12 INT    
AS  
      
BEGIN      
      
BEGIN TRY      
 BEGIN TRANSACTION      
  DECLARE @adminUserId INT      
  DECLARE @tblUserIds TABLE (UserId INT)      
  INSERT INTO @tblUserIds SELECT Item FROM UTIL_SplitString(@userIds, ',')      
  SET @adminUserId = (SELECT TOP 1 User_Id FROM Users WHERE User_Id NOT IN (SELECT UserId FROM @tblUserIds) AND (User_Contexts LIKE '%3%' OR User_Contexts LIKE '%7%'))      
      
  DECLARE @whereConditionForUser_Id NVARCHAR(MAX)      
  SET @whereConditionForUser_Id = 'WHERE User_Id IN (' + @userIds + ')'      
      
  DECLARE @whereConditionForParticipant_Id NVARCHAR(MAX)      
  SET @whereConditionForParticipant_Id = 'WHERE Participant_Id IN (' + @userIds + ')'      
      
  DECLARE @whereConditionForStudent_Parent_Mapping NVARCHAR(MAX)      
  SET @whereConditionForStudent_Parent_Mapping = 'WHERE Student_User_Id IN (' + @userIds + ') OR Parent_User_Id IN (' + @userIds + ')'      
      
  DECLARE @whereConditionForStudent_User_Id NVARCHAR(MAX)      
  SET @whereConditionForStudent_User_Id = 'WHERE Student_User_Id IN (' + @userIds + ')'      
      
  DECLARE @whereConditionForJourney_Id NVARCHAR(MAX)      
  SET @whereConditionForJourney_Id = 'WHERE Journey_Id IN (SELECT Journey_Id FROM  Learner_Journeys WHERE Created_By IN (' + @userIds + '))'      
      
  DECLARE @whereConditionForCreated_By NVARCHAR(MAX)      
  SET @whereConditionForCreated_By = 'WHERE Created_By IN (' + @userIds + ')'      
      
  DECLARE @whereConditionForMember_Id NVARCHAR(MAX)      
  SET @whereConditionForMember_Id = 'WHERE Member_Id IN (' + @userIds + ')'      
      
  DECLARE @whereConditionForAdmin_User_Id NVARCHAR(MAX)      
  SET @whereConditionForAdmin_User_Id = 'WHERE Admin_User_Id IN (' + @userIds + ')'      
      
  DECLARE @whereConditionForUser_IdOrManager_Id NVARCHAR(MAX)      
  SET @whereConditionForUser_IdOrManager_Id = 'WHERE User_Id IN (' + @userIds + ') OR Manager_Id IN (' + @userIds + ')'      
      
  DECLARE @whereConditionForParticipant_User_Id NVARCHAR(MAX)      
  SET @whereConditionForParticipant_User_Id = 'WHERE Participant_User_Id IN (' + @userIds + ')'      
      
  DECLARE @whereConditionForDownloaded_By NVARCHAR(MAX)      
  SET @whereConditionForDownloaded_By = 'WHERE Downloaded_By IN (' + @userIds + ')'      
      
  DECLARE @whereConditionForView_Id NVARCHAR(MAX)      
  SET @whereConditionForView_Id = 'WHERE View_Id IN (SELECT View_Id FROM BuzzPost_Views WHERE User_Id IN (' + @userIds + '))'      
      
  DECLARE @whereConditionForAttachment_Id NVARCHAR(MAX)      
  SET @whereConditionForAttachment_Id = 'WHERE Attachment_Id IN (SELECT Attachment_Id FROM File_Attachments WHERE Uploaded_By IN (' + @userIds + '))'      
      
  DECLARE @whereConditionForUploaded_By NVARCHAR(MAX)      
  SET @whereConditionForUploaded_By = 'WHERE Uploaded_By IN (' + @userIds + ')'      
      
  DECLARE @whereConditionForModuleBatchInstructor NVARCHAR(MAX)    
  SET @whereConditionForModuleBatchInstructor = 'WHERE Instructor_User_Id IN (' + @userIds + ')'    
  
  DECLARE @whereConditionForEvaluatorUserId NVARCHAR(MAX)    
  SET @whereConditionForEvaluatorUserId = 'WHERE Evaluator_User_Id IN (' + @userIds + ')'

  DECLARE @whereConditionForEvaluateeUserId NVARCHAR(MAX)    
  SET @whereConditionForEvaluateeUserId = 'WHERE Evaluatee_User_Id IN (' + @userIds + ')'  
      
  UPDATE Programs SET Program_Created_By = @adminUserId WHERE Program_Created_By IN (SELECT UserId FROM @tblUserIds)      
  UPDATE Modules SET Module_Author = @adminUserId WHERE Module_Author IN (SELECT UserId FROM @tblUserIds)    
  UPDATE Module_Batches SET Created_By = @adminUserId WHERE Created_By IN (SELECT UserId FROM @tblUserIds)  
  UPDATE Skills SET Skill_Created_By = @adminUserId WHERE Skill_Created_By IN (SELECT UserId FROM @tblUserIds)      
  Update Question_User_Responses SET User_Response_MetaData = JSON_MODIFY(User_Response_MetaData,'$.gradedByUserId',@adminUserId)  Where 
	User_Response_MetaData IS NOT NULL 
	AND User_Response_MetaData <> '' 
	AND ISJSON(User_Response_MetaData) = 1
	AND JSON_VALUE(User_Response_MetaData,'$.gradedByUserId') IN (SELECT UserId FROM @tblUserIds)  
      
    IF @isK12 = 1      
    BEGIN      
      -- check if user has created courses and transfer ownership      
      UPDATE Courses SET Course_Created_By = @adminUserId WHERE Course_Created_By IN (SELECT UserId FROM @tblUserIds)      
      
      -- check if user has created batches and transfer ownership      
      UPDATE Batches SET Batch_Created_By = @adminUserId WHERE Batch_Created_By IN (SELECT UserId FROM @tblUserIds)      
      
      UPDATE Lesson_Topics SET Topic_Created_By = @adminUserId WHERE Topic_Created_By IN (SELECT UserId FROM @tblUserIds)      
      
      UPDATE Lessons SET Lesson_Created_By = @adminUserId WHERE Lesson_Created_By IN (SELECT UserId FROM @tblUserIds)      
      
      EXEC InsertToDeletedTable 'Batches_User_Mapping',@whereConditionForUser_Id;      
      DELETE FROM Batches_User_Mapping WHERE User_Id IN (SELECT UserId FROM @tblUserIds);      
      
      EXEC InsertToDeletedTable 'Course_User_Mapping',@whereConditionForUser_Id;      
      DELETE FROM Course_User_Mapping WHERE User_Id IN (SELECT UserId FROM @tblUserIds);      
      
      EXEC InsertToDeletedTable 'Learner_Class_Participation',@whereConditionForParticipant_Id;      
      DELETE FROM Learner_Class_Participation WHERE Participant_Id IN (SELECT UserId FROM @tblUserIds);      
      
      EXEC InsertToDeletedTable 'Student_Parent_Mapping',@whereConditionForStudent_Parent_Mapping;      
      DELETE FROM Student_Parent_Mapping WHERE Student_User_Id IN (SELECT UserId FROM @tblUserIds) OR Parent_User_Id IN (SELECT UserId FROM @tblUserIds);      
      
      EXEC InsertToDeletedTable 'GradeBook_Custom_Component_Student_Scores',@whereConditionForStudent_User_Id;      
      DELETE FROM GradeBook_Custom_Component_Student_Scores  WHERE Student_User_Id IN (SELECT UserId FROM @tblUserIds);      
    END      
    ELSE      
    BEGIN      
      UPDATE Teams SET Created_By = @adminUserId WHERE Created_By IN (SELECT UserId FROM @tblUserIds)   
	      
      Update Document_Activity_Details SET Created_By = @adminUserId WHERE Created_By IN (SELECT UserId FROM @tblUserIds);  
      
      EXEC InsertToDeletedTable 'Learner_Module_Summary',@whereConditionForUser_Id;      
      DELETE FROM Learner_Module_Summary WHERE User_Id IN (SELECT UserId FROM @tblUserIds);       
      
      EXEC InsertToDeletedTable 'Learner_Skill_Analytics',@whereConditionForUser_Id;      
      DELETE FROM Learner_Skill_Analytics WHERE User_Id IN (SELECT UserId FROM @tblUserIds);    

     
   EXEC InsertToDeletedTable 'Module_Nomination_Invitees',@whereConditionForUser_Id;      
      DELETE FROM Module_Nomination_Invitees WHERE User_Id IN (SELECT UserId FROM @tblUserIds);   
      
      EXEC InsertToDeletedTable 'Module_Audiences',@whereConditionForUser_Id;      
      DELETE FROM Module_Audiences WHERE User_Id IN (SELECT UserId FROM @tblUserIds);      
    
      EXEC InsertToDeletedTable 'User_Certificates',@whereConditionForUser_Id;      
      DELETE FROM User_Certificates WHERE User_Id IN (SELECT UserId FROM @tblUserIds);    
      
      EXEC InsertToDeletedTable 'Module_Batch_Instructors', @whereConditionForModuleBatchInstructor;    
      DELETE FROM Module_Batch_Instructors WHERE Instructor_User_Id IN (SELECT UserId FROM @tblUserIds);    
    
      EXEC InsertToDeletedTable 'Participant_Activity_Engagement_Analytics',@whereConditionForParticipant_Id;      
      DELETE FROM Participant_Activity_Engagement_Analytics WHERE Participant_Id IN (SELECT UserId FROM @tblUserIds);      
      
      EXEC InsertToDeletedTable 'Skill_Users_Mapping',@whereConditionForUser_Id;      
      DELETE FROM Skill_Users_Mapping WHERE User_Id IN (SELECT UserId FROM @tblUserIds);      
      
      EXEC InsertToDeletedTable 'Journey_User_Module_Sequencing',@whereConditionForJourney_Id;      
      DELETE FROM Journey_User_Module_Sequencing WHERE Journey_Id IN (SELECT Journey_Id FROM  Learner_Journeys WHERE Created_By IN (SELECT UserId FROM @tblUserIds));      
      
      EXEC InsertToDeletedTable 'Journey_Modules',@whereConditionForJourney_Id;      
      DELETE FROM Journey_Modules WHERE Journey_Id IN (SELECT Journey_Id FROM  Learner_Journeys WHERE Created_By IN (SELECT UserId FROM @tblUserIds));      
      
      EXEC InsertToDeletedTable 'Journey_Users',@whereConditionForJourney_Id;      
      DELETE FROM Journey_Users WHERE Journey_Id IN (SELECT Journey_Id FROM  Learner_Journeys WHERE Created_By IN (SELECT UserId FROM @tblUserIds));      
      
      EXEC InsertToDeletedTable 'Learner_Journeys',@whereConditionForCreated_By;      
      DELETE FROM Learner_Journeys WHERE Created_By IN (SELECT UserId FROM @tblUserIds);      
      
      EXEC InsertToDeletedTable 'Team_Members',@whereConditionForMember_Id;      
      DELETE FROM Team_Members WHERE Member_Id IN (SELECT UserId FROM @tblUserIds);      
      
      EXEC InsertToDeletedTable 'User_Managers',@whereConditionForUser_IdOrManager_Id;      
      DELETE FROM User_Managers WHERE User_Id IN (SELECT UserId FROM @tblUserIds) OR Manager_Id IN (SELECT UserId FROM @tblUserIds);      
      
      EXEC InsertToDeletedTable 'Admin_User_Data_Access_Restrictions',@whereConditionForAdmin_User_Id;     
      DELETE FROM Admin_User_Data_Access_Restrictions WHERE Admin_User_Id IN (SELECT UserId FROM @tblUserIds);      
    END      
      
    UPDATE Quizzes SET Quiz_Author = @adminUserId WHERE Quiz_Author IN (SELECT UserId FROM @tblUserIds)      
    UPDATE Assignments SET Created_By = @adminUserId WHERE Created_By IN (SELECT UserId FROM @tblUserIds)      
      
    EXEC InsertToDeletedTable 'Feedback_Responses',@whereConditionForUser_Id;      
    DELETE FROM Feedback_Responses WHERE User_Id IN (SELECT UserId FROM @tblUserIds);      
      
    EXEC InsertToDeletedTable 'Leaderboard_Log',@whereConditionForUser_Id;      
    DELETE FROM Leaderboard_Log WHERE User_Id IN (SELECT UserId FROM @tblUserIds);      
      
    EXEC InsertToDeletedTable 'Leaderboard',@whereConditionForUser_Id;      
    DELETE FROM Leaderboard WHERE User_Id IN (SELECT UserId FROM @tblUserIds);          
      
    EXEC InsertToDeletedTable 'Learner_Activity_Analytics',@whereConditionForUser_Id;      
    DELETE FROM Learner_Activity_Analytics WHERE User_Id IN (SELECT UserId FROM @tblUserIds);      
      
    EXEC InsertToDeletedTable 'Learner_Activity_Completion',@whereConditionForUser_Id;      
    DELETE FROM Learner_Activity_Completion WHERE User_Id IN (SELECT UserId FROM @tblUserIds);      
      
    EXEC InsertToDeletedTable 'Activity_View_Log',@whereConditionForUser_Id;      
    DELETE FROM Activity_View_Log WHERE User_Id IN (SELECT UserId FROM @tblUserIds);      
      
    EXEC InsertToDeletedTable 'Quiz_Participant_Answers',@whereConditionForParticipant_User_Id;      
    DELETE FROM Quiz_Participant_Answers WHERE Participant_User_Id IN (SELECT UserId FROM @tblUserIds);      
      
    EXEC InsertToDeletedTable 'Quiz_Participants',@whereConditionForParticipant_User_Id;      
    DELETE FROM Quiz_Participants WHERE Participant_User_Id IN (SELECT UserId FROM @tblUserIds);      
      
    EXEC InsertToDeletedTable 'User_Device_Notification_Register',@whereConditionForUser_Id;      
    DELETE FROM User_Device_Notification_Register WHERE User_Id IN (SELECT UserId FROM @tblUserIds);      
      
    EXEC InsertToDeletedTable 'User_Content_Download_Log',@whereConditionForDownloaded_By;      
    DELETE FROM User_Content_Download_Log WHERE Downloaded_By IN (SELECT UserId FROM @tblUserIds);      
      
    EXEC InsertToDeletedTable 'User_Meta_Data',@whereConditionForUser_Id;      
    DELETE FROM User_Meta_Data WHERE User_Id IN (SELECT UserId FROM @tblUserIds);      
      
    EXEC InsertToDeletedTable 'User_Preference',@whereConditionForUser_Id;      
    DELETE FROM User_Preference WHERE User_Id IN (SELECT UserId FROM @tblUserIds);      
      
 EXEC InsertToDeletedTable 'User_Password_History',@whereConditionForUser_Id;      
    DELETE FROM User_Password_History WHERE User_Id IN (SELECT UserId FROM @tblUserIds);      
  
 EXEC InsertToDeletedTable 'User_Password_Log',@whereConditionForUser_Id;      
    DELETE FROM User_Password_Log WHERE User_Id IN (SELECT UserId FROM @tblUserIds);      
      
    EXEC InsertToDeletedTable 'User_Sessions',@whereConditionForUser_Id;      
    DELETE FROM User_Sessions WHERE User_Id IN (SELECT UserId FROM @tblUserIds);      
      
    EXEC InsertToDeletedTable 'User_Product_Permissions',@whereConditionForUser_Id;      
    DELETE FROM User_Product_Permissions WHERE User_Id IN (SELECT UserId FROM @tblUserIds);      
      
    EXEC InsertToDeletedTable 'Notifications',@whereConditionForUser_Id;      
    DELETE FROM Notifications WHERE User_Id IN (SELECT UserId FROM @tblUserIds);      
      
    EXEC InsertToDeletedTable 'BuzzPost_Comments',@whereConditionForView_Id;      
    DELETE FROM BuzzPost_Comments WHERE View_Id IN (SELECT View_Id FROM BuzzPost_Views WHERE User_Id IN (SELECT UserId FROM @tblUserIds));      
      
    EXEC InsertToDeletedTable 'BuzzPost_Views',@whereConditionForUser_Id;      
    DELETE FROM BuzzPost_Views WHERE User_Id IN (SELECT UserId FROM @tblUserIds);      
      
    EXEC InsertToDeletedTable 'BuzzPost_Audience',@whereConditionForUser_Id;      
    DELETE FROM BuzzPost_Audience WHERE User_Id IN (SELECT UserId FROM @tblUserIds);      
      
    EXEC InsertToDeletedTable 'Assignment_Participants',@whereConditionForParticipant_User_Id;      
    DELETE FROM Assignment_Participants WHERE Participant_User_Id IN (SELECT UserId FROM @tblUserIds);      
      
    EXEC InsertToDeletedTable 'Question_User_Responses',@whereConditionForUser_Id;      
    DELETE FROM Question_User_Responses WHERE User_Id IN (SELECT UserId FROM @tblUserIds);      
      
    EXEC InsertToDeletedTable 'File_Attachment_Pages',@whereConditionForAttachment_Id;      
    DELETE FROM File_Attachment_Pages WHERE Attachment_Id IN (SELECT Attachment_Id FROM File_Attachments WHERE Uploaded_By IN (SELECT UserId FROM @tblUserIds));      
      
    EXEC InsertToDeletedTable 'File_Attachments',@whereConditionForUploaded_By;      
    DELETE FROM File_Attachments WHERE Uploaded_By IN (SELECT UserId FROM @tblUserIds);       
      
 EXEC InsertToDeletedTable 'Password_Reset_Link_Audit_Log',@whereConditionForUser_Id;   
 DELETE FROM Password_Reset_Link_Audit_Log WHERE User_Id IN (SELECT UserId FROM @tblUserIds);  
  
 EXEC InsertToDeletedTable 'Journey_Users',@whereConditionForUser_Id;      
    DELETE FROM Journey_Users WHERE User_Id IN (SELECT UserId FROM @tblUserIds);  
  
 EXEC InsertToDeletedTable 'Wallet_Transactions',@whereConditionForUser_Id;      
    DELETE FROM Wallet_Transactions WHERE User_Id IN (SELECT UserId FROM @tblUserIds);  
  
 EXEC InsertToDeletedTable 'Wallet_User_Allocations',@whereConditionForUser_Id;      
    DELETE FROM Wallet_User_Allocations WHERE User_Id IN (SELECT UserId FROM @tblUserIds);  
  
 EXEC InsertToDeletedTable 'User_Restricted_Devices',@whereConditionForUser_Id;      
    DELETE FROM User_Restricted_Devices WHERE User_Id IN (SELECT UserId FROM @tblUserIds);  
  
 EXEC InsertToDeletedTable 'Learning_Context_User_Mapping',@whereConditionForUser_Id;      
      DELETE FROM Learning_Context_User_Mapping WHERE User_Id IN (SELECT UserId FROM @tblUserIds);   
     
    DELETE FROM Metrics_Value WHERE User_Id IN (SELECT UserId FROM @tblUserIds);  
  
   -- Will be removed once we migrated to Metrics 2.0
	IF OBJECT_ID ('Metrics_Summary', 'U') IS NOT NULL
	BEGIN
		DELETE FROM Metrics_Summary WHERE User_Id IN (SELECT UserId FROM @tblUserIds);  
	END

	DELETE FROM UDF_Summary WHERE User_Id IN (SELECT UserId FROM @tblUserIds);    
     
  -- Coaching Tables --  
  CREATE TABLE #coachingSessions  
  (  
    coachingId INT  
  );  
  
  INSERT INTO #coachingSessions  
  Select Coaching_Id from Coaching_Sessions WHERE Coach_User_Id IN (Select userId from @tblUserIds) OR Coachee_User_Id IN (Select userId from @tblUserIds)  
  
  Delete Coaching_Skill_Mapping where Coaching_Id IN (Select coachingId from #coachingSessions)  
  
  Delete Coaching_Attachments where Coaching_Id IN (Select coachingId from #coachingSessions)  
  
  Delete Coaching_Module_Mapping where Coaching_Id IN (Select coachingId from #coachingSessions)  
  
  Delete Coaching_Sessions where  Coaching_Id IN (Select coachingId from #coachingSessions)  
  
  
  
  -- Coaching Tables --  
  
 --- Evaluations Delete Start  
  
 --- Deleting for Evalutaion Type 1 (Module evaluation), Type 2 (360 degree) ,Type 3 (Standalone) and Type 4 (Journey). We will delete the response since the user no longer available in the system.  
 --- We will delete the response and audience records.  
 EXEC InsertToDeletedTable 'Evaluation_Responses',@whereConditionForEvaluatorUserId; 
 DELETE Evaluation_Responses from  
 Evaluation_Responses inner join Evaluations on Evaluation_Responses.Evaluation_Id = Evaluations.Evaluation_Id  
 where Evaluation_Type in (1,2,3,4) and Evaluator_User_Id  IN (SELECT UserId FROM @tblUserIds);    
  
 EXEC InsertToDeletedTable 'Evaluation_Responses',@whereConditionForEvaluateeUserId;  
 DELETE Evaluation_Responses from  
 Evaluation_Responses inner join Evaluations on Evaluation_Responses.Evaluation_Id = Evaluations.Evaluation_Id  
 where Evaluation_Type = 2 and Evaluatee_User_Id  IN (SELECT UserId FROM @tblUserIds);
  
 EXEC InsertToDeletedTable 'Evaluation_Audiences',@whereConditionForEvaluatorUserId;
 DELETE Evaluation_Audiences from  
 Evaluation_Audiences inner join Evaluations on Evaluation_Audiences.Evaluation_Id = Evaluations.Evaluation_Id  
 where Evaluation_Type in (1,2,3,4) and Evaluator_User_Id  IN (SELECT UserId FROM @tblUserIds);    

 --Deleting Evaluation Type 2 (360 degree)
 DELETE Evaluation_Audiences_Import from  
 Evaluation_Audiences_Import inner join Evaluations on Evaluation_Audiences_Import.Evaluation_Id = Evaluations.Evaluation_Id  
 where Evaluation_Type = 2 and Evaluator_User_Id  IN (SELECT UserId FROM @tblUserIds) OR Evaluatee_User_Id  IN (SELECT UserId FROM @tblUserIds)  

 EXEC InsertToDeletedTable 'Evaluation_Audiences',@whereConditionForEvaluateeUserId;     
 DELETE Evaluation_Audiences from  
 Evaluation_Audiences inner join Evaluations on Evaluation_Audiences.Evaluation_Id = Evaluations.Evaluation_Id  
 where Evaluation_Type = 2 and Evaluatee_User_Id  IN (SELECT UserId FROM @tblUserIds);  

  
	--- Evaluations Delete End    
  
    DELETE FROM Leaderboard_Redemption_Log WHERE User_Id IN (SELECT UserId FROM @tblUserIds);   
  
    EXEC InsertToDeletedTable 'Users',@whereConditionForUser_Id;      
    DELETE FROM Users WHERE User_Id IN (SELECT UserId FROM @tblUserIds);    
  
 COMMIT TRANSACTION      
END TRY      
BEGIN CATCH      
 IF(@@TRANCOUNT > 0)      
  ROLLBACK TRANSACTION;      
 THROW      
END CATCH      
      
END

  
GO
---- End of Script 10


Update Artifact_Audiences set  Started_On = Enrolled_On where Started_On is null
Go
---- End of Script 11


IF COL_LENGTH('Journey_Mandatory_Learning', 'Mandatory_Item_Id') IS NULL
    BEGIN
        ALTER TABLE [dbo].[Journey_Mandatory_Learning]
            ADD Mandatory_Item_Id INT IDENTITY
    END
GO
---- End of Script 12
