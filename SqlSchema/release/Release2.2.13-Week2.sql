CREATE OR ALTER PROCEDURE [dbo].[GetAssignmentParticipantIdsForStatus]
	@assignmentId INT,
	@adminUserId INT,
	@participantStatus INT,
	@offset INT,
	@fetchCount INT
AS

BEGIN

	--IF OBJECT_ID('tempdb..#tblAssignmentScores') IS NOT NULL  
	--    DROP TABLE #tblAssignmentScores  
	
	DECLARE @moduleId INT = (SELECT TOP 1 Module_Id FROM Module_Activities_Mapping
							WHERE Activity_ID = @assignmentId);
	DECLARE @moduleAuthor INT = (SELECT TOP 1 Module_Author FROM Modules
								WHERE Module_ID = @moduleId);
	DECLARE @allowGrading BIT = (SELECT CAST(JSON_VALUE(Grading_Settings,'$.allowGrading') as BIT) 
								FROM Assignments WHERE Assignment_Id  = @assignmentId 
								AND Grading_Settings IS NOT NULL AND LEN(Grading_Settings) > 0);

	CREATE TABLE #tblUserIds ( UserId INT )  
	INSERT INTO #tblUserIds  
	SELECT User_Id FROM Module_Audiences WHERE Module_ID = @moduleId
	and User_Id in (SELECT User_Id FROM dbo.GetAllowedUserIdsForAdminAccess(@adminUserId))  
  
	IF NOT EXISTS (SELECT 1 FROM #tblUserIds)  
	BEGIN  
		INSERT INTO #tblUserIds  
		SELECT User_Id FROM Module_Audiences  
		WHERE Module_Id = @moduleId;
	END
  
    DECLARE @EvaluatorId INT = @moduleAuthor;
	DECLARE @EvaluatorsJson NVARCHAR(MAX) = (
		SELECT JSON_QUERY(Activity_Meta_Information, '$.evaluators') FROM Activities
		WHERE Activity_Meta_Information IS NOT NULL AND LEN(Activity_Meta_Information) > 1 
		AND Activity_ID = @assignmentId
	);
	IF (@EvaluatorsJson IS NOT NULL AND
		EXISTS (SELECT value from OPENJSON(@EvaluatorsJson) WHERE value = @adminUserId))
	BEGIN
		SET @EvaluatorId = @adminUserId;
	END

	-- Create temp data set with who all graded the assignment
	CREATE TABLE #tblAssignmentGradingStatus  
	(  
		Assignment_Id INT,  
		Participant_User_Id INT,
		Participant_Status INT,
		GradedByUserId INT,
		User_Score INT NULL,
		Comment NVARCHAR(MAX) NULL
	)
	-- Inserting all graded info for module author
	INSERT INTO #tblAssignmentGradingStatus
	SELECT 
		asp.Assignment_Id,
		asp.Participant_User_Id,
		asp.Participant_Status,
		GradedByUserId as Evaluator_Id,
		SUM(UserScore) as User_Score,
		MAX(Comment) as Comment
	FROM Assignment_Participants as asp
	left outer join Question_Collection as qc on qc.Question_Context_Id=asp.Assignment_Id
	inner join Question_User_Responses as qsr on qc.Question_Id = qsr.Question_Id and qsr.User_Id = asp.Participant_User_Id
	CROSS APPLY OPENJSON(ISNULL(NULLIF(qsr.User_Response_MetaData,''),'{"grade":null,"comment":null,"gradedByUserId":0}'), '$') 
	WITH (
		UserScore decimal(18,2) '$.grade',
		Comment nvarchar(max) '$.comment',
		GradedByUserId int '$.gradedByUserId'
	)
	WHERE asp.Assignment_Id = @assignmentId 
	group by asp.Assignment_Id, asp.Participant_User_Id, asp.Participant_Status, GradedByUserId
	-- Inserting all graded info for additional evaluators
	INSERT INTO #tblAssignmentGradingStatus
	SELECT 
		asp.Assignment_Id,
		asp.Participant_User_Id,
		asp.Participant_Status,
		GradedByUserId as Evaluator_Id,
		SUM(UserScore) as User_Score,
		MAX(Comment) as Comment
	FROM Assignment_Participants as asp
	left outer join Question_Collection as qc on qc.Question_Context_Id=asp.Assignment_Id
	inner join Question_User_Responses as qsr on qc.Question_Id = qsr.Question_Id and qsr.User_Id = asp.Participant_User_Id
	CROSS APPLY OPENJSON(ISNULL(NULLIF(qsr.User_Response_MetaData,''),'[{"grade":null,"comment":null,"gradedByUserId":0}]'), '$.additionalEvaluations') 
	WITH (
		UserScore decimal(18,2) '$.grade',
		Comment nvarchar(max) '$.comment',
		GradedByUserId int '$.gradedByUserId'
	)
	WHERE asp.Assignment_Id = @assignmentId 
	group by asp.Assignment_Id, asp.Participant_User_Id, asp.Participant_Status, GradedByUserId

	-- Capture the Participant status in data set - per Review Submissions tab
	CREATE TABLE #tblAssignmentScores  
	(
	    Assignment_Id INT, 
		User_Id INT,  
		Participant_Status INT, 
		Graded_By_User_Ids NVARCHAR(MAX)
	)  

    -- For all user Ids in #tblUserIds, getting their assignment participant status.  
	INSERT INTO #tblAssignmentScores    
	SELECT      @assignmentId,
				USER_IDS.UserId,
				MAX(CASE WHEN G.Participant_Status is null THEN 0 ELSE G.Participant_Status END) AS Participant_Status,
				'[' + STRING_AGG(CAST(G.GradedByUserId AS nvarchar(MAX)), ',') + ']'
	FROM        #tblUserIds USER_IDS  
	LEFT JOIN   #tblAssignmentGradingStatus G ON G.Participant_User_Id = USER_IDS.UserId
    WHERE       G.Assignment_Id = @assignmentId
	GROUP BY    USER_IDS.UserId 

	UPDATE #tblAssignmentScores
	SET    Participant_Status = (	
			CASE WHEN @allowGrading = 1
				 THEN CASE WHEN @EvaluatorId IN (SELECT value from OPENJSON(Graded_By_User_Ids)) THEN 4 ELSE 3 END
				 ELSE CASE WHEN @EvaluatorId IN (SELECT value from OPENJSON(Graded_By_User_Ids)) THEN 6 ELSE 5 END
			END)
	WHERE Participant_Status = 2

	SELECT     Module_Audiences.User_Id  
	FROM       Module_Audiences   
	INNER JOIN Users on Module_Audiences.User_Id = Users.User_Id  
	INNER JOIN Module_Activities_Mapping on Module_Audiences.Module_Id = Module_Activities_Mapping.Module_Id  
	LEFT  JOIN #tblAssignmentScores on  Module_Activities_Mapping.Activity_Id = #tblAssignmentScores.Assignment_Id   
				AND Module_Audiences.User_Id = #tblAssignmentScores.User_Id  
	INNER JOIN #tblUserIds USER_IDS ON USER_IDS.UserId = Module_Audiences.User_Id
	WHERE Module_Activities_Mapping.Activity_Id = @assignmentId
    AND ISNULL(Participant_Status,0) = @participantStatus  
    ORDER BY (ISNULL(First_Name,'') + ' ' + ISNULL(Last_Name,''))   
	OFFSET @offset ROWS   
	FETCH NEXT @fetchCount ROWS ONLY

END


GO



CREATE OR ALTER PROCEDURE [dbo].[GetAssignmentSubmissionsCount]
	@assignmentId INT,
	@adminUserId INT
AS

BEGIN

	--IF OBJECT_ID('tempdb..#tblAssignmentScores') IS NOT NULL  
	--    DROP TABLE #tblAssignmentScores  
	
	DECLARE @moduleId INT = (SELECT TOP 1 Module_Id FROM Module_Activities_Mapping
							WHERE Activity_ID = @assignmentId);
	DECLARE @moduleAuthor INT = (SELECT TOP 1 Module_Author FROM Modules
								WHERE Module_ID = @moduleId);
	DECLARE @allowGrading BIT = (SELECT CAST(JSON_VALUE(Grading_Settings,'$.allowGrading') as BIT) 
								FROM Assignments WHERE Assignment_Id  = @assignmentId 
								AND Grading_Settings IS NOT NULL AND LEN(Grading_Settings) > 0);

	CREATE TABLE #tblUserIds ( UserId INT )  
	INSERT INTO #tblUserIds  
	SELECT User_Id FROM Module_Audiences WHERE Module_ID = @moduleId
	and User_Id in (SELECT User_Id FROM dbo.GetAllowedUserIdsForAdminAccess(@adminUserId))  
  
	IF NOT EXISTS (SELECT 1 FROM #tblUserIds)  
	BEGIN  
		INSERT INTO #tblUserIds  
		SELECT User_Id FROM Module_Audiences  
		WHERE Module_Id = @moduleId;
	END
  
    DECLARE @EvaluatorId INT = @moduleAuthor;
	DECLARE @EvaluatorsJson NVARCHAR(MAX) = (
		SELECT JSON_QUERY(Activity_Meta_Information, '$.evaluators') FROM Activities
		WHERE Activity_Meta_Information IS NOT NULL AND LEN(Activity_Meta_Information) > 1 
		AND Activity_ID = @assignmentId
	);
	IF (@EvaluatorsJson IS NOT NULL AND
		EXISTS (SELECT value from OPENJSON(@EvaluatorsJson) WHERE value = @adminUserId))
	BEGIN
		SET @EvaluatorId = @adminUserId;
	END

	-- Create temp data set with who all graded the assignment
	CREATE TABLE #tblAssignmentGradingStatus  
	(  
		Assignment_Id INT,  
		Participant_User_Id INT,
		Participant_Status INT,
		GradedByUserId INT,
		User_Score INT NULL,
		Comment NVARCHAR(MAX) NULL
	)
	-- Inserting all graded info for module author
	INSERT INTO #tblAssignmentGradingStatus
	SELECT 
		asp.Assignment_Id,
		asp.Participant_User_Id,
		asp.Participant_Status,
		GradedByUserId as Evaluator_Id,
		SUM(UserScore) as User_Score,
		MAX(Comment) as Comment
	FROM Assignment_Participants as asp
	left outer join Question_Collection as qc on qc.Question_Context_Id=asp.Assignment_Id
	inner join Question_User_Responses as qsr on qc.Question_Id = qsr.Question_Id and qsr.User_Id = asp.Participant_User_Id
	CROSS APPLY OPENJSON(ISNULL(NULLIF(qsr.User_Response_MetaData,''),'{"grade":null,"comment":null,"gradedByUserId":0}'), '$') 
	WITH (
		UserScore decimal(18,2) '$.grade',
		Comment nvarchar(max) '$.comment',
		GradedByUserId int '$.gradedByUserId'
	)
	WHERE asp.Assignment_Id = @assignmentId 
	group by asp.Assignment_Id, asp.Participant_User_Id, asp.Participant_Status, GradedByUserId
	-- Inserting all graded info for additional evaluators
	INSERT INTO #tblAssignmentGradingStatus
	SELECT 
		asp.Assignment_Id,
		asp.Participant_User_Id,
		asp.Participant_Status,
		GradedByUserId as Evaluator_Id,
		SUM(UserScore) as User_Score,
		MAX(Comment) as Comment
	FROM Assignment_Participants as asp
	left outer join Question_Collection as qc on qc.Question_Context_Id=asp.Assignment_Id
	inner join Question_User_Responses as qsr on qc.Question_Id = qsr.Question_Id and qsr.User_Id = asp.Participant_User_Id
	CROSS APPLY OPENJSON(ISNULL(NULLIF(qsr.User_Response_MetaData,''),'[{"grade":null,"comment":null,"gradedByUserId":0}]'), '$.additionalEvaluations') 
	WITH (
		UserScore decimal(18,2) '$.grade',
		Comment nvarchar(max) '$.comment',
		GradedByUserId int '$.gradedByUserId'
	)
	WHERE asp.Assignment_Id = @assignmentId 
	group by asp.Assignment_Id, asp.Participant_User_Id, asp.Participant_Status, GradedByUserId

	-- Capture the Participant status in data set - per Review Submissions tab
	CREATE TABLE #tblAssignmentScores  
	(
	    Assignment_Id INT, 
		User_Id INT,  
		Participant_Status INT, 
		Graded_By_User_Ids NVARCHAR(MAX)
	)  

    -- For all user Ids in #tblUserIds, getting their assignment participant status.  
	INSERT INTO #tblAssignmentScores    
	SELECT      @assignmentId,
				USER_IDS.UserId,
				MAX(CASE WHEN G.Participant_Status is null THEN 0 ELSE G.Participant_Status END) AS Participant_Status,
				'[' + STRING_AGG(CAST(G.GradedByUserId AS nvarchar(MAX)), ',') + ']'
	FROM        #tblUserIds USER_IDS  
	LEFT JOIN   #tblAssignmentGradingStatus G ON G.Participant_User_Id = USER_IDS.UserId
    WHERE       G.Assignment_Id = @assignmentId
	GROUP BY    USER_IDS.UserId 

	UPDATE #tblAssignmentScores
	SET    Participant_Status = (	
			CASE WHEN @allowGrading = 1
				 THEN CASE WHEN @EvaluatorId IN (SELECT value from OPENJSON(Graded_By_User_Ids)) THEN 4 ELSE 3 END
				 ELSE CASE WHEN @EvaluatorId IN (SELECT value from OPENJSON(Graded_By_User_Ids)) THEN 6 ELSE 5 END
			END)
	WHERE Participant_Status = 2
	
	SELECT  ISNULL(Participant_Status, 0) AS participantStatus, COUNT(1) AS statusCount   
	FROM   Module_Audiences   
	INNER JOIN Module_Activities_Mapping ON Module_Audiences.Module_Id = Module_Activities_Mapping.Module_Id  
	LEFT  JOIN #tblAssignmentScores ON Module_Activities_Mapping.Activity_Id = #tblAssignmentScores.Assignment_Id 
				AND Module_Audiences.User_Id = #tblAssignmentScores.User_Id  
	INNER JOIN #tblUserIds USER_IDS ON USER_IDS.UserId = Module_Audiences.User_Id
	WHERE Module_Activities_Mapping.Activity_Id = @assignmentId
	GROUP BY Participant_Status

END


GO



CREATE OR ALTER PROCEDURE [dbo].[GetOrganisationReportByUser]
	@managerId INT,
	@managerTypeId INT
AS
BEGIN

DECLARE @Query AS NVARCHAR(MAX)
DECLARE @DynamicPivotQuery1 AS NVARCHAR(MAX)
DECLARE @DynamicPivotQuery2 AS NVARCHAR(MAX)
DECLARE @DynamicPivotQuery3 AS NVARCHAR(MAX)
DECLARE @ColumnName AS NVARCHAR(MAX)
DECLARE @TableColumns AS NVARCHAR(MAX)

SELECT @ColumnName= ISNULL(@ColumnName + ',','') 
       + QUOTENAME(Field_Id)
FROM (SELECT DISTINCT Field_Id FROM Organisation_Meta_Data_Definitions) AS columnNames


SELECT @TableColumns= ISNULL(@TableColumns + ',','') 
       + columnName
FROM (SELECT DISTINCT QUOTENAME(Field_Id) + ' VARCHAR(1000)' as columnName,Field_Id FROM Organisation_Meta_Data_Definitions) AS columnNames
ORDER BY Field_Id


--IF OBJECT_ID('tempdb..#tblUserIds') IS NOT NULL
--    DROP TABLE #tblUserIds

--IF OBJECT_ID('tempdb..#tblUdfDetails') IS NOT NULL
--    DROP TABLE #tblUdfDetails

--IF OBJECT_ID('tempdb..#tblActivityScoresView') IS NOT NULL
--    DROP TABLE #tblActivityScoresView

CREATE TABLE #tblUserIds
(
User_Id INT
)

CREATE TABLE #tblActivityScoresView
(
ActivityId INT,
UserId INT,
UserScorePercentage DECIMAL,
Result NVARCHAR(10)
)

CREATE TABLE #tblUdfDetails
(
User_Id INT
)


SET @Query = 'ALTER TABLE #tblUdfDetails ADD ' + @TableColumns

EXEC(@Query)

insert into #tblUserIds
select User_Managers.User_Id from User_Managers
INNER JOIN Users on User_Managers.User_Id = Users.User_Id 
where manager_id = @managerId and Manager_Type_Id = @managerTypeId and User_Status in (1,3)

SET @Query =
N'
	insert into #tblUdfDetails
	select * from
	(
		select Users.User_Id,
		Organisation_Meta_Data_Definitions.Field_Id as fieldId,
		case when lower(Field_Type) = ''string'' then User_Meta_Data.Field_Value else List_Item_Value end as fieldValue
		from Users
		left join User_Meta_Data on Users.User_Id = User_Meta_Data.User_Id
		left join Organisation_Meta_Data_Definitions on User_Meta_Data.Field_Id = Organisation_Meta_Data_Definitions.Field_Id
		left join User_Defined_Fields_List_Master on User_Meta_Data.Field_Id = User_Defined_Fields_List_Master.Field_Id and User_Meta_Data.Field_Value = cast(User_Defined_Fields_List_Master.List_Item_Id as nvarchar(300))
		where  User_Status in (1,3) and Users.User_Id in
		(
			select User_Id from #tblUserIds
		)
	) as sourcetable
	PIVOT 
	(
		MAX(fieldValue) FOR fieldId in (' + @ColumnName + ')
	) as PivotTable

'
EXEC(@Query)

insert into #tblActivityScoresView
select * from ActivityScores_View
where UserId in
(
	select User_Id from #tblUserIds
)



select Users.User_Id as UserId,
Users.User_Name as UserName,
(First_Name + ' ' + Last_Name) as UserFullName,
(
	select count(distinct Skill_Id) from Skill_Users_Mapping 
	where 
	User_Id = Users.User_Id AND 
	EXISTS
	(
		SELECT Module_Id FROM Modules
		WHERE Modules.Skill_Id = Skill_Users_Mapping.Skill_Id and (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1)) 
	)
) as SkillCount,
(
	select count(distinct Module_Audiences.Module_ID) from Module_Audiences INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
	where User_Id = Users.User_Id AND (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1)) 
) as ModuleCount,
(
	select COUNT(Module_ID) from
	(
		SELECT distinct Module_Audiences.Module_ID FROM Module_Audiences
		INNER JOIN Modules On Module_Audiences.Module_ID = Modules.Module_ID
		INNER JOIN Module_Activities_Mapping ON Module_Audiences.Module_ID = Module_Activities_Mapping.Module_ID
		INNER JOIN Learner_Activity_Analytics  ON Module_Activities_Mapping.Activity_ID = Learner_Activity_Analytics.Activity_ID AND Module_Audiences.User_ID = Learner_Activity_Analytics.User_ID
		WHERE (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1))
		AND Modules.Module_Type = 1 and Module_Audiences.User_Id = Users.User_Id 
			
		UNION

		SELECT distinct Module_Audiences.Module_ID FROM Module_Audiences
		INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
		WHERE (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1))
		AND Modules.Module_Type IN (2,3)
		AND Module_Audiences.Completion_Percentage > 0
		AND User_Id = Users.User_Id 

		UNION

		SELECT distinct Module_Audiences.Module_ID FROM Module_Audiences
		INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
		WHERE (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1))
		AND Modules.Module_Type = 4
		AND Module_Audiences.Is_Complete = 1
		AND User_Id = Users.User_Id 
	)a
) as ParticipationCount,
(
	SELECT COUNT(distinct Module_Audiences.Module_ID) FROM Module_Audiences
	INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID and Is_Complete = 1
	WHERE (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1)) AND User_Id = Users.User_Id 
) as CompletionCount,
(
	SELECT COUNT(DISTINCT Activities.Activity_ID) FROM Activities 
	INNER JOIN Module_Activities_Mapping on Activities.Activity_Id = Module_Activities_Mapping.Activity_Id
	INNER JOIN Module_Audiences on Module_Activities_Mapping.Module_ID = Module_Audiences.Module_ID
	INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
	where User_Id = Users.User_Id 
	and (Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like '%thetrainingarcade.com%'))
) as AssesmentCount,
1 as AssesmentUserCount,
ISNULL
(
(
	SELECT COUNT(distinct Module_Activities_Mapping.Activity_Id) FROM Module_Audiences
	INNER JOIN Modules On Module_Audiences.Module_ID = Modules.Module_ID
	INNER JOIN Module_Activities_Mapping ON Module_Audiences.Module_ID = Module_Activities_Mapping.Module_ID
	INNER JOIN #tblActivityScoresView  ON Module_Activities_Mapping.Activity_ID = #tblActivityScoresView.activityId AND Module_Audiences.User_ID = #tblActivityScoresView.UserId
	WHERE (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1)) and #tblActivityScoresView.Result = 'Pass'
	AND Module_Audiences.User_Id = Users.User_Id 
),0) as PassCount,
ISNULL
(
(
	SELECT AVG(UserScorePercentage) FROM Module_Audiences
	INNER JOIN Modules On Module_Audiences.Module_ID = Modules.Module_ID
	INNER JOIN Module_Activities_Mapping ON Module_Audiences.Module_ID = Module_Activities_Mapping.Module_ID
	INNER JOIN #tblActivityScoresView  ON Module_Activities_Mapping.Activity_ID = #tblActivityScoresView.activityId AND Module_Audiences.User_ID = #tblActivityScoresView.UserId
	WHERE (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1)) 
	AND Module_Audiences.User_Id = Users.User_Id 
),0) as AverageScore,
#tblUdfDetails.*,
(
	select First_Name + ' ' + Last_Name from Users where User_Id = User_Managers.Manager_Id
) as ReporteeOf,
Manager_Type_Name as ReporteeType,
User_Managers.Manager_Type_Id as ManagerTypeId,
cast
(
	(
		case when exists(select user_Id from User_Managers where manager_id=Users.User_Id  and Manager_Type_Id = @managerTypeId)
		then 1
		else 0
		end
	)
as bit) as HasReportees,
( 
	select 
	distinct User_Managers.Manager_Type_Id as ManagerTypeId,
	Manager_Type_Name as ManagerTypeName
	from User_Managers
	inner join Manager_Type_Definitions
	on User_Managers.Manager_Type_Id = Manager_Type_Definitions.Manager_Type_Id
	where Manager_Id = Users.User_Id 
	FOR JSON PATH
) as ManagerTypesEligible
from Users
left join #tblUdfDetails on Users.User_Id = #tblUdfDetails.User_Id
left join User_Managers on Users.User_Id = User_Managers.User_Id
left join Manager_Type_Definitions on User_Managers.Manager_Type_Id = Manager_Type_Definitions.Manager_Type_Id
where Users.User_Id in
(
	select User_Id from #tblUserIds
)
order by (First_Name + ' ' + Last_Name) 

END


GO



/****** Object:  StoredProcedure [dbo].[GetOrganisationReportByUserForActivity]    Script Date: 1/30/2020 2:42:45 PM ******/
DROP PROCEDURE [dbo].[GetOrganisationReportByUserForActivity]
GO
/****** Object:  StoredProcedure [dbo].[GetOrganisationReportByUserForActivity]    Script Date: 1/30/2020 2:42:45 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO



CREATE PROCEDURE [dbo].[GetOrganisationReportByUserForActivity]
	@managerId INT,
	@managerTypeId INT,
	@reporteeType INT,
	@activityId INT
	
AS
BEGIN

--IF OBJECT_ID('tempdb..#cteUserManager') IS NOT NULL
--    DROP TABLE #cteUserManager

--IF OBJECT_ID('tempdb..#cteModuleAudiences') IS NOT NULL
--    DROP TABLE #cteModuleAudiences




CREATE TABLE #cteUserManager
(
User_Id INT
)


CREATE TABLE #cteModuleAudiences
(
User_Id INT
);

WITH cteUserManager
AS 
(
	select User_Managers.User_Id from User_Managers
	INNER JOIN Users on User_Managers.User_Id = Users.User_Id
	where Manager_Id=@managerId and Manager_Type_Id = @managerTypeId and User_Status in (1,3)
	UNION ALL
	select User_Managers.User_Id from User_Managers
	INNER JOIN cteUserManager ON User_Managers.Manager_Id = cteUserManager.User_Id
	INNER JOIN Users on User_Managers.User_Id = Users.User_Id
	WHERE User_Managers.manager_id != @managerId and Manager_Type_Id = @managerTypeId and @reporteeType = 2 and User_Status in (1,3)
)
insert into #cteUserManager

select * from cteUserManager

insert into #cteModuleAudiences

select 
distinct User_Id
from Module_Audiences
INNER JOIN Module_Activities_Mapping ON Module_Audiences.Module_ID = Module_Activities_Mapping.Module_ID
where User_Id in
(
	select User_Id from #cteUserManager
) AND Activity_Id = @activityId


select 
Users.User_Id as UserId,
Users.User_Name as UserName,
(Users.First_Name + ' ' + Users.Last_Name) as UserFullName,
(
	select MIN(Start_Time) from Learner_Activity_Analytics where Activity_Id = @activityId AND User_Id = Users.User_Id
) as ActivityStartDate,
(
	case
	when exists (select Is_Complete from Learner_Activity_Completion where Activity_Id = @activityId AND User_Id = Users.User_Id and Is_Complete = 1)
	then 
		(select MAX(End_Time) from Learner_Activity_Analytics where Activity_Id = @activityId AND User_Id = Users.User_Id)
	else
		null
	end
) as ActivityEndDate,
(
	select UserScorePercentage from ActivityScores_View where ActivityId = @activityId AND UserId = Users.User_Id
) as ActivityScore,
(
	select Result from ActivityScores_View where ActivityId = @activityId AND UserId = Users.User_Id
) as ActivityResult,
cast(
	(
		case
		when exists (select Is_Complete from Learner_Activity_Completion where Activity_Id = @activityId AND User_Id = Users.User_Id and Is_Complete = 1)
		then 
			1
		else
			0
		end
	)
as bit) as IsActivityCompleted
from Users
where User_Id in 
(
	select User_Id from #cteModuleAudiences
)
order by (ISNULL(First_Name,'') + ISNULL(Last_Name,''))


END

GO



/****** Object:  StoredProcedure [dbo].[GetOrganisationReportByUserForUDF]    Script Date: 1/30/2020 2:42:45 PM ******/
DROP PROCEDURE [dbo].[GetOrganisationReportByUserForUDF]
GO
/****** Object:  StoredProcedure [dbo].[GetOrganisationReportByUserForUDF]    Script Date: 1/30/2020 2:42:45 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER OFF
GO

CREATE PROCEDURE [dbo].[GetOrganisationReportByUserForUDF]
	@managerId INT,
	@managerTypeId INT,
	@reporteeType INT,
	@fieldId INT,
	@fieldValue INT
AS
BEGIN
	
	DECLARE @DynamicPivotQuery AS NVARCHAR(MAX)
	DECLARE @ColumnName AS NVARCHAR(MAX)

	SELECT @ColumnName= ISNULL(@ColumnName + ',','') 
		   + QUOTENAME(Field_Id)
	FROM (SELECT DISTINCT Field_Id FROM Organisation_Meta_Data_Definitions) AS columnNames

	SET @DynamicPivotQuery = 
	N'
	WITH cteUserManager
	AS 
	(
		select User_Id from User_Managers where Manager_Id = ' + cast(@managerId as varchar(50)) + ' and Manager_Type_Id = ' + cast(@managerTypeId as varchar(50)) + '
		UNION ALL
		select user_managers.User_Id from User_Managers
		INNER JOIN cteUserManager ON User_Managers.Manager_Id = cteUserManager.User_Id
		WHERE User_Managers.manager_id != ' + cast(@managerId as varchar(50)) + ' and Manager_Type_Id = ' + cast(@managerTypeId as varchar(50)) + ' and ' + cast(@reporteeType as varchar(50)) + ' = 2
	),
	tblUserDetails
	AS
	(
		select * from
		(
			select 
			First_Name,
			Last_Name,
			Users.User_Id,
			User_Name,
			Email,
			Organisation_Meta_Data_Definitions.Field_Id as fieldId,
			case when lower(Field_Type) = ''string'' then User_Meta_Data.Field_Value else List_Item_Value end as fieldValue
			from Users
			left join User_Meta_Data on Users.User_Id = User_Meta_Data.User_Id
			left join Organisation_Meta_Data_Definitions on User_Meta_Data.Field_Id = Organisation_Meta_Data_Definitions.Field_Id
			left join User_Defined_Fields_List_Master on User_Meta_Data.Field_Id = User_Defined_Fields_List_Master.Field_Id and User_Meta_Data.Field_Value = cast(User_Defined_Fields_List_Master.List_Item_Id as nvarchar(300))
			where Users.user_id in 
			(
				select distinct User_Id from cteUserManager
			) and User_Status in (1,3)
		) as sourcetable
		PIVOT 
		(
			MAX(fieldValue) FOR fieldId in (' + @ColumnName + ')
		) as PivotTable
	)

	SELECT 
	tblUserDetails.User_Id as UserId,
	tblUserDetails.User_Name as UserName,
	(tblUserDetails.First_Name + '' '' + tblUserDetails.Last_Name) as UserFullName,
	Module_Name as ModuleName,
	Modules.Module_Id as ModuleId,
	case when Completion_Percentage > 100 then 100 else ROUND(Completion_Percentage,0) end as CompletionPercentage,
	Published_On as PublishedOn,
	Completed_On as CompletedOn,
	(
		SELECT Activity_Name,UserScorePercentage,Result FROM Module_Audiences
		INNER JOIN Module_Activities_Mapping ON Module_Audiences.Module_ID = Module_Activities_Mapping.Module_ID
		INNER JOIN ActivityScores_View  ON Module_Activities_Mapping.Activity_ID = ActivityScores_View.activityId AND Module_Audiences.User_ID = ActivityScores_View.UserId
		INNER JOIN Activities ON ActivityScores_View.activityId = Activities.Activity_Id
		WHERE Module_Audiences.Module_Id = Modules.Module_Id
		and Module_Audiences.User_Id = tblUserDetails.User_Id
		FOR JSON PATH  
	) as AssesmentDetail,
	' + @ColumnName + '
	FROM Module_Audiences
	INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
	INNER JOIN tblUserDetails on Module_Audiences.User_Id = tblUserDetails.User_Id
	WHERE (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1)) AND
	Module_Audiences.User_Id in 
	(
		select distinct User_Id from User_Meta_Data 
		where Field_Id = ' + ISNULL(cast(@fieldId as varchar(100)),'0') + ' and
		Field_Value = ''' + ISNULL(cast(@fieldValue as varchar(100)),'0') + '''
	)
	'

	EXEC(@DynamicPivotQuery)

END


GO



/****** Object:  StoredProcedure [dbo].[GetOrganisationReportCompletionDetailsForModule]    Script Date: 1/30/2020 2:42:45 PM ******/
DROP PROCEDURE [dbo].[GetOrganisationReportCompletionDetailsForModule]
GO
/****** Object:  StoredProcedure [dbo].[GetOrganisationReportCompletionDetailsForModule]    Script Date: 1/30/2020 2:42:45 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER OFF
GO

	

CREATE PROCEDURE [dbo].[GetOrganisationReportCompletionDetailsForModule]
	@managerId INT,
	@managerTypeId INT,
	@reporteeType INT,
	@moduleId INT,
	@skillId INT = null
AS
BEGIN

DECLARE @DynamicPivotQuery AS NVARCHAR(MAX)
DECLARE @ColumnName AS NVARCHAR(MAX)

SELECT @ColumnName= ISNULL(@ColumnName + ',','') 
       + QUOTENAME(Field_Id)
FROM (SELECT DISTINCT Field_Id FROM Organisation_Meta_Data_Definitions) AS columnNames

SET @DynamicPivotQuery = 
N'
WITH cteUserManager
AS 
(
	select User_Managers.User_Id from User_Managers 
	INNER JOIN Users on User_Managers.User_Id = Users.User_Id
	where Manager_Id = ' + cast(@managerId as varchar(50)) + ' and Manager_Type_Id = ' + cast(@managerTypeId as varchar(50)) + '  and User_Status in (1,3)
	UNION ALL
	select User_Managers.User_Id from User_Managers
	INNER JOIN cteUserManager ON User_Managers.Manager_Id = cteUserManager.User_Id
	INNER JOIN Users on User_Managers.User_Id = Users.User_Id
	WHERE User_Managers.manager_id != ' + cast(@managerId as varchar(50)) + ' and Manager_Type_Id = ' + cast(@managerTypeId as varchar(50)) + ' and ' + cast(@reporteeType as varchar(50)) + ' = 2  and User_Status in (1,3)
)

select * from
(
	SELECT 
	Users.User_Id as UserId,
	Users.User_Name as UserName,
	(Users.First_Name + '' '' + Users.Last_Name) as UserFullName,
	Modules.Module_Id as ModuleId,
	Module_Name as ModuleName,
	Module_Type as ModuleType,
	(
		case
			when Enrollment_Type = 1 then ''Push Enrollment''
			when Enrollment_Type = 2 then ''Self Enrolled''
			when Enrollment_Type = 3 then ''Manager Enrolled''
		end
	) as EnrollmentType,
	Modules.Skill_Id as SkillId,
	Skill_Name as SkillName,
	Completion_Percentage as CompletionPercentage,
	Published_On as PublishedOn,
	(
		case when Module_Type = 1 then
			(
				select MIN(Start_Time) from Learner_Activity_Analytics
				INNER JOIN Module_Activities_Mapping ON Learner_Activity_Analytics.Activity_Id = Module_Activities_Mapping.Activity_Id
				WHERE Module_Activities_Mapping.Module_Id = Modules.Module_Id
				AND Learner_Activity_Analytics.User_Id = Users.User_Id
			)
		else
		null
		end
	) as StartedOn,
	Completed_On as CompletedOn,
	(
		SELECT Activities.Activity_Id,Activity_Name,UserScorePercentage,Result FROM Module_Audiences
		INNER JOIN Module_Activities_Mapping ON Module_Audiences.Module_ID = Module_Activities_Mapping.Module_ID
		INNER JOIN Activities ON Module_Activities_Mapping.Activity_Id = Activities.Activity_Id
		LEFT JOIN ActivityScores_View  ON Module_Activities_Mapping.Activity_ID = ActivityScores_View.activityId AND Module_Audiences.User_ID = ActivityScores_View.UserId
		WHERE Module_Audiences.Module_Id = Modules.Module_Id
		and Module_Audiences.User_Id = Users.User_Id
		and (Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%''))
		FOR JSON PATH, INCLUDE_NULL_VALUES 
	) as AssesmentDetail,
	Organisation_Meta_Data_Definitions.Field_Id as fieldId,
	case when lower(Field_Type) = ''string'' then User_Meta_Data.Field_Value else List_Item_Value end as fieldValue
	FROM Module_Audiences
	INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
	INNER JOIN Skills on Modules.Skill_Id = Skills.Skill_Id
	INNER JOIN Users on Module_Audiences.User_Id = Users.User_Id
	LEFT JOIN User_Meta_Data on Users.User_Id = User_Meta_Data.User_Id
	INNER JOIN Organisation_Meta_Data_Definitions on User_Meta_Data.Field_Id = Organisation_Meta_Data_Definitions.Field_Id
	LEFT JOIN User_Defined_Fields_List_Master on User_Meta_Data.Field_Id = User_Defined_Fields_List_Master.Field_Id and User_Meta_Data.Field_Value = cast(User_Defined_Fields_List_Master.List_Item_Id as nvarchar(300))
	WHERE (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1)) AND 
	Modules.Module_Id = ' + ISNULL(cast(@moduleId as varchar(50)),'Modules.Module_Id') + ' AND 
	Modules.Skill_Id = ' + ISNULL(cast(@skillId as varchar(50)),'Modules.Skill_Id') + ' AND 
	Users.User_Id in
	(
		select User_Id from cteUserManager
	)
)as sourcetable
PIVOT
(
	MAX(fieldValue) FOR fieldId in (' + @ColumnName + ')
) as PivotTable'

EXEC(@DynamicPivotQuery)

END


GO



