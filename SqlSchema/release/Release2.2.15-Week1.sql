UPDATE Application_Settings set Setting_Value = JSON_MODIFY(Setting_Value,'$.clientDefaults.contentLanguages',JSON_QUERY('[]')) where Setting_Id = 42
GO




IF COL_LENGTH('Module_Activities_Mapping', 'Mapping_Meta_Data') IS NULL
BEGIN
Alter Table Module_Activities_Mapping
Add Mapping_Meta_Data VARCHAR(MAX);
END
GO

IF COL_LENGTH('Module_Activities_Mapping_DELETED', 'Mapping_Meta_Data') IS NULL
BEGIN
Alter Table Module_Activities_Mapping_DELETED
Add Mapping_Meta_Data VARCHAR(MAX);
END
GO


DECLARE @id INT
DECLARE @type INT
DECLARE @moduleId INT
DECLARE @randomNumber INT
DECLARE @getid CURSOR

SET @getid = CURSOR FOR
SELECT Module_Activities_Mapping.Activity_Id,Activity_Type_ID,Module_ID
FROM   Module_Activities_Mapping
JOIN Activities on Module_Activities_Mapping.Activity_ID = Activities.Activity_ID
Where Mapping_Meta_Data IS NULL 

OPEN @getid
FETCH NEXT
FROM @getid INTO @id,@type,@moduleId
WHILE @@FETCH_STATUS = 0
BEGIN
    SET @randomNumber = floor(rand()*1000000-1)
    Update Module_Activities_Mapping set Mapping_Meta_Data = '{"contentLanguage":"en","groupId":"'+CAST(@moduleId AS VARCHAR(20))+'-'+CAST(@type AS VARCHAR(20))+'-'+CAST(CAST((DATEDIFF(S, '19700101', GETDATE()) + @randomNumber) AS bigint) AS nvarchar(20))+'"}' where Activity_ID = @id AND Module_ID = @moduleId 
    FETCH NEXT
    FROM @getid INTO @id,@type,@moduleId
END

CLOSE @getid
DEALLOCATE @getid
GO


-- Adding new widget config for pendingEvaluations
IF NOT EXISTS(select 1 FROM Application_Settings where Setting_Id = 34 
	AND JSON_QUERY(Setting_Value, '$.learnerLandingPage.default.widgets') LIKE '%pendingEvaluations%')
BEGIN
	UPDATE Application_Settings 
	SET Setting_Value = 
		JSON_MODIFY(Setting_Value, 'append $.learnerLandingPage.default.widgets', 
			JSON_QUERY('{ "componentId": "pendingEvaluations", "title": "Your Feedback is Important" }')
		) 
	where Setting_Id = 34
END
GO

-- New App Setting for People Evaluation under System Settings JSON - Setting 42
IF (SELECT CAST(JSON_QUERY(Setting_Value, '$.peopleEvaluationConfiguration') AS NVARCHAR(500)) FROM Application_settings WHERE Setting_Id = 42) IS NULL
BEGIN
	PRINT 'Adding new setting for People Evaluation under Setting_Id = 42';
	UPDATE Application_settings
	SET Setting_Value = JSON_MODIFY(Setting_Value, '$.peopleEvaluationConfiguration', 
		JSON_QUERY(N'{ "surveysEnabled" : false, "skillBasedAssessmentsEnabled": false, "evaluationsWebUrl": "https://disprzevaluationsweb.azurewebsites.net/" }')
	)
	WHERE Setting_Id = 42;
END
ELSE 
	PRINT 'Setting for People Evaluation already present under Setting_Id = 42';
GO





IF NOT EXISTS(SELECT * FROM Constants_Notification_Types where Notification_Type_Id = 42)
BEGIN
INSERT INTO Constants_Notification_Types
(Notification_Type_Name,Notification_Text,MetaData,Locale_Settings)
VALUES
('ASSIGNMENT_REOPENED','Your subjective assessment \"{0}\" under \"{1}\" have been reopened.',null,'');
END
GO


UPDATE Constants_Notification_Types
SET Notification_Text = 'Your subjective assessment "{0}" under "{1}" has been reopened.'
WHERE Notification_Type_Id = 42
GO


IF NOT EXISTS(SELECT 1 FROM sys.columns 
          WHERE Name = N'All_Skill_Ids'
          AND Object_ID = Object_ID(N'dbo.modules'))
BEGIN

ALTER TABLE modules
ADD All_Skill_Ids nvarchar(MAX);


ALTER TABLE Modules_Deleted
ADD All_Skill_Ids nvarchar(MAX);

END
GO


Update Modules
set All_Skill_Ids = '['+ Convert(nvarchar(50),Disprz_Skill_id)+']'
from Modules as m
join Skills as s on M.skill_id = s.skill_id
where s.Disprz_Skill_id is not null and All_Skill_Ids is null
GO


-- New App Setting for KPI Management under System Settings JSON - Setting 42
IF (SELECT CAST(JSON_QUERY(Setting_Value, '$.kpiConfiguration') AS NVARCHAR(500)) FROM Application_settings WHERE Setting_Id = 42) IS NULL
BEGIN
	PRINT 'Adding new setting for KPI Management under Setting_Id = 42';
	UPDATE Application_settings
	SET Setting_Value = JSON_MODIFY(Setting_Value, '$.kpiConfiguration', 
		JSON_QUERY(N'{ "kpiWebUrl": "https://kpimanagementweb.azurewebsites.net/" }')
	)
	WHERE Setting_Id = 42;
END
ELSE 
	PRINT 'Setting for KPI Management already present under Setting_Id = 42';
GO


IF OBJECT_ID ('Metrics_Mapping', 'U') IS NULL
BEGIN
   CREATE TABLE Metrics_Mapping
	(
		Mapping_Id INT IDENTITY(1,1),
		Mapping_Name NVARCHAR(300),
		Updated_On DATETIME
	);
END

GO

IF OBJECT_ID ('Metrics_Udf_Mapping', 'U') IS NULL
BEGIN
   CREATE TABLE Metrics_Udf_Mapping
	(
		Mapping_Id INT,
		Field_Id INT,
		List_Item_Id varchar(800),
		Updated_On DATETIME
	);
	CREATE CLUSTERED INDEX ClIndx_Metrics_Udf_Mapping_Mapping_Id_Field_Id_List_Item_Id ON Metrics_Udf_Mapping (Mapping_Id,Field_Id,List_Item_Id);
END

GO

IF OBJECT_ID ('Metrics_Master_Mapping', 'U') IS NULL
BEGIN
   CREATE TABLE Metrics_Master_Mapping
	(
		Mapping_Id INT,
		Metric_Id INT,
		Updated_On DATETIME
	);
	CREATE CLUSTERED INDEX ClIndx_Metrics_Master_Mapping_Mapping_Id_Metric_Id ON Metrics_Master_Mapping (Mapping_Id,Metric_Id);
	ALTER TABLE Metrics_Master_Mapping ADD FOREIGN KEY (Metric_Id) REFERENCES Metrics_Master(Metric_Id);
END

GO




IF NOT EXISTS(SELECT 1 FROM sys.columns 
          WHERE Name = N'Metric_Category'
          AND Object_ID = Object_ID(N'dbo.Metrics_Master'))
BEGIN
 ALTER TABLE Metrics_Master
ADD Metric_Category nvarchar(200) 
END

IF NOT EXISTS(SELECT 1 FROM sys.columns 
          WHERE Name = N'Metric_Periodicity'
          AND Object_ID = Object_ID(N'dbo.Metrics_Mapping'))
BEGIN
ALTER TABLE Metrics_Mapping
ADD Metric_Periodicity nvarchar(200) 
END


IF  EXISTS(SELECT 1 FROM sys.columns 
          WHERE Name = N'Metric_Periodicity'
          AND Object_ID = Object_ID(N'dbo.Metrics_Master_Mapping'))
BEGIN
ALTER TABLE Metrics_Master_Mapping
DROP COLUMN Metric_Periodicity 
END


SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

IF OBJECT_ID ('Module_Completion_Analytics_Archive', 'U') IS NULL
BEGIN
CREATE TABLE [dbo].[Module_Completion_Analytics_Archive](
	[Global_Row_Id] [timestamp] NOT NULL,
	[ModuleId] [int] NOT NULL,
	[User_Id] [int] NOT NULL,
	[Analytics] [nvarchar](max) NOT NULL,
	[Archived_On] [datetime] NOT NULL
 CONSTRAINT [PK_Module_Completion_Analytics_Archive] PRIMARY KEY CLUSTERED 
(
	[Global_Row_Id] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
) ON [PRIMARY] TEXTIMAGE_ON [PRIMARY]


ALTER TABLE [dbo].[Module_Completion_Analytics_Archive] ADD  CONSTRAINT [DF_Module_Completion_Analytics_Archive_Updated_On]  DEFAULT (getutcdate()) FOR [Archived_On]

END
GO



IF NOT EXISTS
	(
		select [type],templateId from
		Application_Settings 
		CROSS APPLY 
		(
			select [type],templateId
			from
			OPENJSON(Setting_Value,'$.smsProviderConfiguration.providerConfig.messageTemplates')
			WITH 
			(
			[type] varchar(2000) '$.type',
			templateId varchar(2000) '$.templateId'
			)
		)a
		where Setting_Id = 42 and [type] = 'LIVE_MODULE_STARTED_FOR_ATTENDEE' and templateId = '5fd823d3993e9c670f32e796'
	)
	BEGIN
		update Application_Settings
		set 
		Setting_Value = JSON_MODIFY(Setting_Value,'append $.smsProviderConfiguration.providerConfig.messageTemplates',
							JSON_QUERY('{"type":"LIVE_MODULE_STARTED_FOR_ATTENDEE","templateId":"5fd823d3993e9c670f32e796"}'))
		where Setting_Id = 42
	END
GO

/****** Object:  View [dbo].[Assignment_Grades_View]    Script Date: 23/11/20 1:46:48 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER   VIEW [dbo].[Assignment_Grades_View] AS      

-- Assignment Activity Grades from Assignment_Scores_View
SELECT Activity_Id AS ActivityId, 
       User_Id AS UserId, 
	   CASE WHEN Total_Score > 0 THEN CAST (100 * Avg_Score / Total_Score AS DECIMAL(18,2)) ELSE CAST(100 AS DECIMAL(18,2)) END  AS UserScorePercentage,
	   'Pass' AS Result -- Treating default as 'Pass', as that functionality is not there in Assignment
FROM   Assignment_Scores_View
WHERE  Participant_Status = 4 -- SUBMITTED_AND_GRADED

GO



CREATE OR ALTER   PROCEDURE [dbo].[FilterUserIds]
	@udfFilterJson NVARCHAR(MAX),
	@managerId INT,
	@managerTypeId INT,
	@fetchNestedReportees BIT,
	@userId INT,
	@adminUserId INT,
	@firstName NVARCHAR(100),
	@lastName NVARCHAR(100),
	@userName NVARCHAR(150),
	@email NVARCHAR(150),
	@userContexts NVARCHAR(50),
	@userStatus INT,
	@journeyId INT,
	@includeInActiveUsers BIT,
	@searchText NVARCHAR(150)
AS
BEGIN

--DROP TABLE IF EXISTS #tblFilteredUserIds

DECLARE @Query AS NVARCHAR(MAX)
DECLARE @UdfFilterQuery AS NVARCHAR(MAX)

CREATE TABLE #tblFilteredUserIds
(
User_Id INT
)

SET @Query = ''
DECLARE @managerUserStatus INT
IF @managerId is not null and @managerTypeId is not null
BEGIN
	SET @managerUserStatus = (select User_Status from Users where User_Id = @managerId)
	IF ISNULL(@fetchNestedReportees,0) = 0
	BEGIN
		SET @Query = @Query + N'{insertQuery}
		select DISTINCT User_Id from User_Managers where Manager_Id = ' + cast(@managerId as varchar(10)) + ' and Manager_Type_Id = ' + cast(@managerTypeId as varchar(10)) 
		+ ' and (' + cast(@managerUserStatus as varchar(10)) + ' <> 2 or ' + cast(ISNULL(@includeInActiveUsers,0) as varchar(5)) + ' = 1)'
	END
	ELSE
	BEGIN
		SET @Query = @Query + N'
		WITH cteUserManager
		AS 
		(
			select User_Managers.User_Id from User_Managers
			INNER JOIN Users on User_Managers.User_Id = Users.User_Id
			where Manager_Id = ' + cast(@managerId as varchar(10)) + ' and Manager_Type_Id = ' + cast(@managerTypeId as varchar(10)) + ' and (' + cast(@managerUserStatus as varchar(10)) + ' <> 2 or ' + cast(ISNULL(@includeInActiveUsers,0) as varchar(5)) + ' = 1) and (User_Status <> 2 or ' + cast(ISNULL(@includeInActiveUsers,0) as varchar(5)) + ' = 1)
			UNION ALL
			select User_Managers.User_Id from User_Managers
			INNER JOIN cteUserManager ON User_Managers.Manager_Id = cteUserManager.User_Id
			INNER JOIN Users on User_Managers.User_Id = Users.User_Id
			WHERE User_Managers.manager_id != ' + cast(@managerId as varchar(10)) + ' and Manager_Type_Id = ' + cast(@managerTypeId as varchar(10)) + '
			and (' + cast(@managerUserStatus as varchar(10)) + ' <> 2 or ' + cast(ISNULL(@includeInActiveUsers,0) as varchar(5)) + ' = 1) and (User_Status <> 2 or ' + cast(ISNULL(@includeInActiveUsers,0) as varchar(5)) + ' = 1)
		)
		{insertQuery}
		select DISTINCT User_Id from cteUserManager'
	END
END
ELSE IF @managerId is not null
BEGIN
	SET @managerUserStatus = (select User_Status from Users where User_Id = @managerId)
	IF ISNULL(@fetchNestedReportees,0) = 0
	BEGIN
		SET @Query = @Query + N'{insertQuery}
		select DISTINCT User_Id from User_Managers where  Manager_Id = ' + cast(@managerId as varchar(10)) + ' and (' + cast(@managerUserStatus as varchar(10)) + ' <> 2 or ' + cast(ISNULL(@includeInActiveUsers,0) as varchar(5)) + ' = 1)'
	END
	ELSE
	BEGIN
		SET @Query = @Query + N'
		WITH cteUserManager
		AS 
		(
			select User_Managers.User_Id,User_Managers.Manager_Type_Id from User_Managers
			INNER JOIN Users on User_Managers.User_Id = Users.User_Id
			where Manager_Id = ' + cast(@managerId as varchar(10)) + ' and (' + cast(@managerUserStatus as varchar(10)) + ' <> 2 or ' + cast(ISNULL(@includeInActiveUsers,0) as varchar(5)) + ' = 1) and (User_Status <> 2 or ' + cast(ISNULL(@includeInActiveUsers,0) as varchar(5)) + ' = 1)
			UNION ALL
			select User_Managers.User_Id,User_Managers.Manager_Type_Id from User_Managers
			INNER JOIN cteUserManager ON User_Managers.Manager_Id = cteUserManager.User_Id  and User_Managers.Manager_Type_Id = cteUserManager.Manager_Type_Id
			INNER JOIN Users on User_Managers.User_Id = Users.User_Id
			WHERE User_Managers.manager_id != ' + cast(@managerId as varchar(10)) + '
			and (' + cast(@managerUserStatus as varchar(10)) + ' <> 2 or ' + cast(ISNULL(@includeInActiveUsers,0) as varchar(5)) + ' = 1) and (User_Status <> 2 or ' + cast(ISNULL(@includeInActiveUsers,0) as varchar(5)) + ' = 1)
		)
		{insertQuery}
		select DISTINCT User_Id from cteUserManager'
	END
END
ELSE IF @managerTypeId is not null
BEGIN
	SET @managerUserStatus = (select User_Status from Users where User_Id = @managerId)
	IF ISNULL(@fetchNestedReportees,0) = 0
	BEGIN
		SET @Query = @Query + N'{insertQuery}
		select DISTINCT User_Id from User_Managers where  Manager_Type_Id = ' + cast(@managerTypeId as varchar(10))  + ' and (' + cast(@managerUserStatus as varchar(10)) + ' <> 2 or ' + cast(ISNULL(@includeInActiveUsers,0) as varchar(5)) + ' = 1)'
	END
	ELSE
	BEGIN
		SET @Query = @Query + N'
		WITH cteUserManager
		AS 
		(
			select User_Managers.User_Id,User_Managers.Manager_Id from User_Managers
			INNER JOIN Users on User_Managers.User_Id = Users.User_Id
			where Manager_Type_Id = ' + cast(@managerTypeId as varchar(10)) + ' and (' + cast(@managerUserStatus as varchar(10)) + ' <> 2 or ' + cast(ISNULL(@includeInActiveUsers,0) as varchar(5)) + ' = 1) and (User_Status <> 2 or ' + cast(ISNULL(@includeInActiveUsers,0) as varchar(5)) + ' = 1)
			UNION ALL
			select User_Managers.User_Id,User_Managers.Manager_Id from User_Managers
			INNER JOIN cteUserManager ON User_Managers.Manager_Id = cteUserManager.User_Id
			INNER JOIN Users on User_Managers.User_Id = Users.User_Id
			WHERE User_Managers.manager_id != cteUserManager.Manager_Id and Manager_Type_Id = ' + cast(@managerTypeId as varchar(10)) + '
			and (' + cast(@managerUserStatus as varchar(10)) + ' <> 2 or ' + cast(ISNULL(@includeInActiveUsers,0) as varchar(5)) + ' = 1) and (User_Status <> 2 or or ' + cast(ISNULL(@includeInActiveUsers,0) as varchar(5)) + ' = 1)
		)
		{insertQuery}
		select DISTINCT User_Id from cteUserManager'
	END
END



IF @udfFilterJson is NOT NULL
BEGIN
	IF @Query <> ''
	BEGIN
		SET @Query = @Query + ' INTERSECT '
	END
	ELSE
	BEGIN
		SET @Query = '{insertQuery}'
	END
	SELECT @UdfFilterQuery= ISNULL(@UdfFilterQuery + ' INTERSECT ','') 
			+ filterQuery
	FROM (
		select 
		'select 
		distinct User_Id 
		from UDF_Summary 
		where '
		+
		case when fieldValue is null
		then
			'Field_Value_' + cast(fieldId as varchar(10)) + ' is null '
		else
			'Field_Value_' + cast(fieldId as varchar(10)) + ' in ( select Item from dbo.UTIL_SplitString(''' + ISNULL(fieldValue,'null') + ''','','') ' + ')' 
		end
		as filterQuery from OPENJSON(@udfFilterJson)
		WITH 
		(   
			fieldId   NVARCHAR(20)   '$.fieldId',  
			fieldValue  NVARCHAR(300)  '$.fieldValue'
		)as udfFilter
		inner join Organisation_Meta_Data_Definitions on udfFilter.fieldId = Organisation_Meta_Data_Definitions.Field_ID
	) AS filters

	SET @Query = @Query + @UdfFilterQuery
END

IF @userId is not null
BEGIN
	IF @Query <> ''
	BEGIN
		SET @Query = @Query + ' INTERSECT '
	END
	ELSE
	BEGIN
		SET @Query = '{insertQuery}'
	END
	SET @Query = @Query + N'select ' + cast(@userId as varchar(10)) + ' as User_Id'
END

IF @adminUserId is not null and (SELECT COUNT(User_Id) from GetAllowedUserIdsForAdminAccess(@adminUserId)) > 0 
BEGIN
	IF @Query <> ''
	BEGIN
		SET @Query = @Query + ' INTERSECT '
	END
	ELSE
	BEGIN
		SET @Query = '{insertQuery}'
	END
	SET @Query = @Query + N'SELECT User_Id from GetAllowedUserIdsForAdminAccess(' + cast(@adminUserId as varchar(10)) + ')'
END

IF @firstName is not null
BEGIN
	IF @Query <> ''
	BEGIN
		SET @Query = @Query + ' INTERSECT '
	END
	ELSE
	BEGIN
		SET @Query = '{insertQuery}'
	END
	SET @Query = @Query + N'SELECT User_Id from Users where First_Name like ''%' + @firstName + '%'''
END

IF @lastName is not null
BEGIN
	IF @Query <> ''
	BEGIN
		SET @Query = @Query + ' INTERSECT '
	END
	ELSE
	BEGIN
		SET @Query = '{insertQuery}'
	END
	SET @Query = @Query + N'SELECT User_Id from Users where Last_Name like ''%' + @lastName + '%'''
END

IF @userName is not null
BEGIN
	IF @Query <> ''
	BEGIN
		SET @Query = @Query + ' INTERSECT '
	END
	ELSE
	BEGIN
		SET @Query = '{insertQuery}'
	END
	SET @Query = @Query + N'SELECT User_Id from Users where User_Name like ''%' + @userName + '%'''
END

IF @searchText is not null
BEGIN
	IF @Query <> ''
	BEGIN
		SET @Query = @Query + ' INTERSECT '
	END
	ELSE
	BEGIN
		SET @Query = '{insertQuery}'
	END
	SET @Query = @Query + N'SELECT User_Id from Users where ( first_name like ''%' + @searchText + '%'' 
			or last_name like ''%' + @searchText + '%'' 
			or user_name like ''%' + @searchText + '%'' 
			or email like ''%' + @searchText + '%'' ) '
END

IF @email is not null
BEGIN
	IF @Query <> ''
	BEGIN
		SET @Query = @Query + ' INTERSECT '
	END
	ELSE
	BEGIN
		SET @Query = '{insertQuery}'
	END
	SET @Query = @Query + N'SELECT User_Id from Users where Email like ''%' + @email + '%'''
END

IF @userContexts is not null
BEGIN
	IF @Query <> ''
	BEGIN
		SET @Query = @Query + ' INTERSECT '
	END
	ELSE
	BEGIN
		SET @Query = '{insertQuery}'
	END
	SET @Query = @Query + 
	N'SELECT User_Id from Users where ISJSON(User_Contexts) = 1 
	and  
	exists
	(
		select
		1
		from
		OPENJSON(User_Contexts,''$'') as userContext INNER JOIN OPENJSON(''' + @userContexts + ''',''$'') as filterUserContext  on userContext.value = filterUserContext.value
	)
	'
END


IF @userStatus is not null
BEGIN
	IF @Query <> ''
	BEGIN
		SET @Query = @Query + ' INTERSECT '
	END
	ELSE
	BEGIN
		SET @Query = '{insertQuery}'
	END
	SET @Query = @Query + N'SELECT User_Id from Users where User_Status = ' + cast(@userStatus as varchar(1))
END

IF @Query <> ''
BEGIN
	SET @Query = REPLACE(@Query, '{insertQuery}', 'insert into #tblFilteredUserIds ');
	print @Query
	EXEC(@Query)
END
ELSE
BEGIN
	insert into #tblFilteredUserIds
	select User_Id from Users
END

IF @journeyId IS NOT NULL
BEGIN
	DELETE #tblFilteredUserIds FROM #tblFilteredUserIds 
	left join journey_users on #tblFilteredUserIds.User_Id = journey_users.User_Id and journey_id = @journeyId
	WHERE  journey_users.User_Id is null

END

select #tblFilteredUserIds.User_Id from #tblFilteredUserIds
inner join Users on #tblFilteredUserIds.User_Id = Users.User_Id
where (User_Status != 2 or ISNULL(@includeInActiveUsers,0) = 1)

END

GO



CREATE OR ALTER VIEW [dbo].[FlashCard_Analytics_By_User_View] AS      

SELECT	CONCAT(u.First_Name, ' ', u.Last_Name) User_Full_Name,
		ts.Started_On,
		lc.completed_on Completed_On,
		CASE WHEN Total_Time_Spent IS NOT NULL AND Total_Time_Spent != '' 
			THEN CAST(Total_Time_Spent as bigint) ELSE CAST(0 AS bigint) END as Total_Time_Spent,
		CASE WHEN q.Score IS NOT NULL AND q.Score != '' 
			THEN CAST(q.Score as bigint) ELSE CAST(0 AS bigint) END as Score,
		a.Activity_Id,
		u.User_Id
FROM users u
INNER JOIN (
	SELECT	SUM(CAST(Time_Spent AS bigint)) Total_Time_Spent,
			MIN(Started_On) Started_On,
			activity_id,
			user_id
	FROM (
		SELECT	MAX(value) Time_Spent,
				MIN(Start_Time) Started_On,
				a.activity_id,
				user_id, 
				[KEY]
		FROM Learner_Activity_analytics la
		INNER JOIN activities a on a.activity_id = la.activity_id
		CROSS APPLY
		OPENJSON(Meta_Data,'$')
		WHERE ISJSON(Meta_Data) = 1
		AND a.activity_type_id = 12
		GROUP BY a.activity_id, user_id, [KEY]
	) la GROUP BY Activity_ID, User_Id
) ts on ts.user_id = u.user_id
INNER JOIN activities a on a.activity_id = ts.activity_id
LEFT JOIN Learner_Activity_Completion lc on ts.Activity_Id = lc.Activity_Id AND ts.User_Id = lc.User_Id
LEFT JOIN (
	SELECT	SUM(CONVERT(INT, ISNULL(JSON_VALUE(qr.user_response_metadata, '$.score'), 0))) score,
			qr.user_id,
			qc.question_context_type, 
			qc.question_context_id activity_id
	FROM question_collection qc
	INNER JOIN Question_User_Responses qr on qc.Question_Id = qr.Question_Id
	WHERE qc.question_context_type = 3
	GROUP BY qr.user_id, qc.question_context_type, qc.question_context_id
) q on q.user_id = u.user_id AND ts.activity_id = q.activity_id

GO





/****** Object:  StoredProcedure [dbo].[GetActivitityDetailsForModule]    Script Date: 1/30/2020 2:42:45 PM ******/
DROP PROCEDURE [dbo].[GetActivitityDetailsForModule]
GO
/****** Object:  StoredProcedure [dbo].[GetActivitityDetailsForModule]    Script Date: 1/30/2020 2:42:45 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

--3

-- The below procedure change is part of performance improvement task on QA listing.

CREATE   PROCEDURE [dbo].[GetActivitityDetailsForModule]
	@moduleId INT,
	@adminUserId INT = 0
AS

BEGIN

--DROP TABLE IF EXISTS #tblAllowedUserIds

DECLARE @allowedUserIdsForAdminAccessCount INT 

CREATE TABLE #tblAllowedUserIds
(
	User_Id INT
)

SET @allowedUserIdsForAdminAccessCount = (SELECT Count(User_Id) FROM dbo.GetAllowedUserIdsForAdminAccess(@adminUserId));

IF @allowedUserIdsForAdminAccessCount > 0
BEGIN

	insert into #tblAllowedUserIds
	SELECT User_Id from GetAllowedUserIdsForAdminAccess(@adminUserId)

END

select
Activities.Activity_Id as ActivityId,
Activity_Name as ActivityName,
Activity_Type_Id as ActivityTypeId,
Mapping_Meta_Data as mappingMetadata,
Activity_Volume as volume,
COUNT(DISTINCT Module_Audiences.User_Id) as UserCount,
COUNT(DISTINCT Learner_Activity_Completion.User_Id) as CompletionCount,
COUNT(DISTINCT case when Learner_Activity_Completion.User_Id is null and Learner_Activity_Analytics.User_Id is not null then Learner_Activity_Analytics.User_Id else null end) as InProgressCount,
COUNT(DISTINCT case when Learner_Activity_Analytics.User_Id is null then Learner_Activity_Analytics.User_Id else null end) as NotStartedCount
from
Module_Audiences 
inner join Module_Activities_Mapping on Module_Audiences.Module_Id = Module_Activities_Mapping.Module_Id
inner join Activities on Module_Activities_Mapping.Activity_ID = Activities.Activity_ID
left join Learner_Activity_Analytics on Activities.Activity_ID = Learner_Activity_Analytics.Activity_Id and Module_Audiences.User_Id = Learner_Activity_Analytics.User_Id
left join Learner_Activity_Completion on Activities.Activity_ID = Learner_Activity_Completion.Activity_Id and Module_Audiences.User_Id = Learner_Activity_Completion.User_Id
where Module_Audiences.Module_Id = @moduleId
AND
(
	@allowedUserIdsForAdminAccessCount = 0
	OR
	Module_Audiences.User_Id IN (SELECT User_Id from  #tblAllowedUserIds)
)
group by Activities.Activity_Id,Activity_Name,Activity_Type_Id,Activity_Volume,Mapping_Meta_Data

END

GO



CREATE OR ALTER       PROCEDURE [dbo].[GetAssignmentAnalytics]
	@assignmentIds NVARCHAR(MAX),
	@isPaginated bit = 0,
	@adminUserId INT,
	@offSet INT = 0,
	@rowCount INT = 100,
	@isUDFFilterToBeApplied bit = 0,
	@udfFilterJson NVARCHAR(MAX) = null,
	@totalUserCount INT = 0 OUTPUT,
	@viewType INT = 10,
	@isReport BIT = 0,
	@firstName NVARCHAR(100) = null,
	@lastName NVARCHAR(100) = null,
	@userName NVARCHAR(150) = null,
	@email NVARCHAR(150) = null,
	@searchText NVARCHAR(150) = null
AS
BEGIN

CREATE TABLE #tblActivityIds
(
  Activity_ID INT
);

INSERT INTO #tblActivityIds
   SELECT VALUE from string_split(@assignmentIds,',');

	DECLARE @Query AS NVARCHAR(MAX);

	CREATE TABLE #tblGradings
	(
	  assignmentId INT,
	  totalGrading decimal(18,2)
	);

	DECLARE @moduleId INT = (SELECT TOP 1 Module_Id FROM Module_Activities_Mapping
							WHERE Activity_ID = (Select top 1 Activity_ID from #tblActivityIds));

	CREATE TABLE #tblFilteredUserIds
	(
	User_Id INT
	)
	insert into #tblFilteredUserIds
	EXEC FilterUserIds @udfFilterJson,null,null,null,null,@adminUserId,@firstName,@lastName,@userName,@email,null,null,null,null,@searchText

	CREATE TABLE #tblUserIds ( UserId INT )
	  
	INSERT INTO #tblUserIds  
	SELECT DISTINCT Module_Audiences.User_Id FROM Module_Audiences 
	INNER JOIN #tblFilteredUserIds ON #tblFilteredUserIds.User_Id = Module_Audiences.User_Id
	WHERE Module_ID = @moduleId


	DECLARE @ColumnName AS NVARCHAR(MAX)
	DECLARE @TableColumns AS NVARCHAR(MAX)


	SELECT @ColumnName= ISNULL(@ColumnName + ',','') 
			+ QUOTENAME(Field_Name)
	FROM (SELECT DISTINCT Field_Name,Field_Id FROM Organisation_Meta_Data_Definitions) AS columnNames;


	SELECT @TableColumns= ISNULL(@TableColumns + ',','') 
			+ columnName
	FROM (SELECT DISTINCT QUOTENAME(Field_Name) + ' VARCHAR(1000)' as columnName,Field_Id FROM Organisation_Meta_Data_Definitions) AS columnNames

	CREATE TABLE #tblUserDetails
	(
	User_Id INT,
	First_Name NVARCHAR(200),
	Last_Name NVARCHAR(200),
	User_Name NVARCHAR(300),
	Email NVARCHAR(300),
	User_Status INT
	)
	SET @Query = 'ALTER TABLE #tblUserDetails ADD ' + @TableColumns
	EXEC(@Query)
	
	SET @Query =
	N'
	insert into #tblUserDetails
	select * from
	(
	select 
	Users.User_Id,
	First_Name,
	Last_Name,
	User_Name,
	Email,
	User_Status,
	Organisation_Meta_Data_Definitions.Field_Name as fieldName,
	case when lower(Field_Type) = ''string'' then User_Meta_Data.Field_Value else List_Item_Value end as fieldValue
	from Users
	left join User_Meta_Data on Users.User_Id = User_Meta_Data.User_Id
	left join Organisation_Meta_Data_Definitions on User_Meta_Data.Field_Id = Organisation_Meta_Data_Definitions.Field_Id
	left join User_Defined_Fields_List_Master on User_Meta_Data.Field_Id = User_Defined_Fields_List_Master.Field_Id and User_Meta_Data.Field_Value = cast(User_Defined_Fields_List_Master.List_Item_Id as nvarchar(300))
	INNER JOIN #tblUserIds USER_IDS ON USER_IDS.UserId = Users.User_Id
	) as sourcetable
	PIVOT 
	(
	MAX(fieldValue) FOR fieldName in (' + @ColumnName + ')
	) as PivotTable
	'
	EXEC(@Query)


INSERT INTO #tblGradings
		select Assignment_Id,SUM(cast(ROUND(maxPoint,2) as decimal(18,2))) from Assignments 
		JOIN #tblActivityIds on Assignment_Id = #tblActivityIds.Activity_ID	
		CROSS APPLY
		OPENJSON(Grading_Settings,'$.grades')
		WITH
		(
			maxPoint VARCHAR(10) '$.maxPoint'
		)
		where 
		Grading_Settings is not null and
		Grading_Settings <> '' and
		ISJSON(Grading_Settings) > 0 and
		ISNULL(maxPoint,'') <> '' 
		group by Assignment_Id


	CREATE TABLE #tblAssignmentUserScores
	(
		User_Id int,
		Assignment_Id INT,
		Total_Score decimal(18,2),
		User_Score decimal(18,2),
		Participant_Status int
	)

	INSERT INTO #tblAssignmentUserScores
	SELECT 
	User_Id as User_Id,
	Assignment_Scores_View.Activity_Id as Assignment_Id,
	(select top 1 totalGrading from #tblGradings where assignmentId = Assignment_Scores_View.Activity_Id) as Total_Score,
	Avg_Score as User_Score,
	CASE WHEN Avg_Score IS NOT NULL THEN 4 ELSE Participant_Status END as Participant_Status
	from Assignment_Scores_View 
	JOIN #tblActivityIds on Assignment_Scores_View.Activity_Id = #tblActivityIds.Activity_ID

	INSERT INTO #tblAssignmentUserScores
	SELECT 
	UserId as User_Id,
	Assignment_Id,
	(select top 1 totalGrading from #tblGradings Where assignmentId = Assignment_Id) as Total_Score,
	NULL as User_Score,
	0 as Participant_Status
	FROM #tblUserIds 
	left join #tblAssignmentUserScores ON #tblUserIds.UserId = #tblAssignmentUserScores.User_Id
	WHERE #tblAssignmentUserScores.User_Id IS NULL

	DECLARE @filterQuery NVARCHAR(MAX) = '';
	IF @viewType = 10
	Begin
		SET @totalUserCount =  (SELECT COUNT(User_Id) FROM #tblAssignmentUserScores)
	End
	ELSE 
	Begin
		SET @totalUserCount =  (SELECT COUNT(User_Id) FROM #tblAssignmentUserScores where Participant_Status =  @viewType)
		SET @filterQuery = ' where Participant_Status = '+cast(@viewType as varchar(10))+' '
	END

	DECLARE @aliasForUserFullName NVARCHAR(100) = case when @isReport = 1 then '[User Name]' else '[User Full Name]' end
	DECLARE @aliasForUserName NVARCHAR(100) = case when @isReport = 1 then '[User Id]' else '[User Name]' end


	SET @Query = 
	N'	
	select 
	participantUser.First_Name + '' '' + participantUser.Last_Name as '+@aliasForUserFullName+',
	participantUser.User_Name as '+@aliasForUserName+',
	'+case when @isReport = 0
	then
	'participantUser.User_Id,'
	else  '' end +'
	participantUser.Email as [User Email],
	Total_Score as [Total Score],
	case when Participant_Status = 3 then 0 else User_Score end as [User Score],
	case when Participant_Status = 0 then
	''Not Started''
	when Participant_Status = 1 then
	''In Progress''
	when Participant_Status = 3 then
	''Submitted and Not Graded''
	when Participant_Status = 4 then
	''Submitted and Graded'' else
		null
	end as [Participant Status],
	Module_Audiences.Published_On as [Enrolled On],
	case when Participant_Status != 0 then
	(
		SELECT MIN(Start_Time) from Learner_Activity_Analytics where Activity_Id IN ('+ @assignmentIds +') and USER_ID = #tblAssignmentUserScores.User_Id
	)else
		null
	end as [Started On],
	Learner_Activity_Completion.Completed_On as [Completed On],
	'+ @ColumnName + '
	from #tblAssignmentUserScores 
	LEFT JOIN Module_Audiences on #tblAssignmentUserScores.User_Id = Module_Audiences.User_Id and Module_Audiences.Module_ID = '+ (cast( @moduleId as varchar(10))) +'
	LEFT JOIN Learner_Activity_Completion on #tblAssignmentUserScores.User_Id = Learner_Activity_Completion.User_Id and Learner_Activity_Completion.Activity_Id IN ('+ @assignmentIds +')
	INNER JOIN #tblUserDetails as participantUser ON participantUser.User_Id = #tblAssignmentUserScores.User_Id
	'+@filterQuery + case when @isPaginated = 1
	then
	'
	order by (ISNULL(First_Name,'''') + '' '' + ISNULL(Last_Name,''''))
	OFFSET '+cast(@offSet as varchar(20))+' ROWS 
	FETCH NEXT '+cast(@rowCount as varchar(20))+' ROWS ONLY
	'
	else '	order by participantUser.First_Name + '' '' + participantUser.Last_Name' end
	+
	''

	EXEC(@Query)

END


GO



CREATE OR ALTER PROCEDURE [dbo].[GetBuzzPostsForCorp]
	@userId INT,
	@programId INT,
	@latestBuzzId INT,
	@buzzPostType INT,
	@offset INT,
	@rowCount INT,
	@totalBuzzCount INT = 0 OUTPUT,
	@returnData BIT = 1,
	@contextIds NVARCHAR(MAX),
	@relevanceFilters NVARCHAR(MAX),
	@shareType INT,
	@isDraftIncluded BIT = 1,
	@sortType INT = 0,
	@dateFilterType INT = 0,
	@searchText NVARCHAR(MAX)

AS
BEGIN

--IF((@contextIds IS NOT NULL AND @contextIds != '') AND (ISNULL(@shareType,0) = 0))
 --THROW 50001,'Share type cannot be 0, when context IDs are passed',1

declare @inludeAllShareTypes BIT = 0;
DECLARE @Query AS NVARCHAR(MAX);
DECLARE @OrderByQuery AS NVARCHAR(MAX);
DECLARE @OrdeByType AS NVARCHAR(100);
DECLARE @DateFilterQuery AS NVARCHAR(MAX);
DECLARE @RelevanceQuery AS NVARCHAR(MAX);
DECLARE @CommentedQuery AS NVARCHAR(MAX) = '';
DECLARE @searchQuery AS NVARCHAR(MAX);
DECLARE @getAllPosts BIT = 0;

IF(@shareType IS NULL)
 SET @inludeAllShareTypes = 1;

IF(@relevanceFilters IS NULL OR LEN(@relevanceFilters) = 0)
 SET @getAllPosts = 1;

DECLARE @tblContextIdsCount INT = 0;
DECLARE @tblContextIds table(Context_Id int);
DECLARE @tblRelevanceIds table(Relevance_Id int);
if (@contextIds IS NOT NULL and LEN(@contextIds) > 0)
BEGIN
	insert into @tblContextIds SELECT Item FROM UTIL_SplitString(@contextIds,',');
	select @tblContextIdsCount = COUNT(*) FROM @tblContextIds;
END

if (@relevanceFilters IS NOT NULL and LEN(@relevanceFilters) > 0)
BEGIN
	insert into @tblRelevanceIds SELECT Item FROM UTIL_SplitString(@relevanceFilters,',');
END

DECLARE @canIncludeMyPosts BIT = 0;
DECLARE @canIncludeOtherPosts BIT = 0;
DECLARE @canIncludeCommentedPosts BIT = 0;

IF EXISTS(Select top 1 * from @tblRelevanceIds where Relevance_Id = 1)
BEGIN
SET @canIncludeMyPosts = 1;
End

IF EXISTS(Select top 1 * from @tblRelevanceIds where Relevance_Id = 2)
 BEGIN
SET @canIncludeOtherPosts = 1;
END

IF EXISTS(Select top 1 * from @tblRelevanceIds where Relevance_Id = 3)
BEGIN 
SET @canIncludeCommentedPosts = 1;
END


IF(@canIncludeMyPosts = 1 AND @canIncludeOtherPosts = 1)
BEGIN
SET @getAllPosts = 1;
END

IF OBJECT_ID('tempdb..#tblProgramIds') IS NOT NULL
    DROP TABLE #tblProgramIds

IF OBJECT_ID('tempdb..#tblBuzzPosts') IS NOT NULL
    DROP TABLE #tblBuzzPosts

	
CREATE TABLE #tblProgramIds
(
Program_Id INT
)

CREATE TABLE #tblBuzzPosts
(
BuzzPost_Id INT,
contextId INT,
Updated_On DATETIME,
Created_By INT,
Status INT,
contextName NVARCHAR(300)
)

CREATE TABLE #tblProgramBuzzPosts
(
BuzzPost_Id INT,
contextId INT,
Updated_On DATETIME,
Created_By INT,
Status INT,
contextName NVARCHAR(300)
)

CREATE TABLE #tblSkillBuzzPosts
(
BuzzPost_Id INT,
contextId INT,
Updated_On DATETIME,
Created_By INT,
Status INT,
contextName NVARCHAR(300)
)


CREATE TABLE #tblDirectProgramBuzzPosts
(
BuzzPost_Id INT,
contextId INT,
Updated_On DATETIME,
Created_By INT,
Status INT,
contextName NVARCHAR(300)
)


CREATE TABLE #tblTeamBuzzPosts
(
BuzzPost_Id INT,
contextId INT,
Updated_On DATETIME,
Created_By INT,
Status INT,
contextName NVARCHAR(300)
)


CREATE TABLE #tblOpenBuzzPosts
(
BuzzPost_Id INT,
contextId INT,
Updated_On DATETIME,
Created_By INT,
Status INT,
contextName NVARCHAR(300)
)

CREATE TABLE #tblDirectBuzzPosts
(
BuzzPost_Id INT,
contextId INT,
Updated_On DATETIME,
Created_By INT,
Status INT,
contextName NVARCHAR(300)
)

CREATE TABLE #tblDraftPosts
(
BuzzPost_Id INT,
contextId INT,
Updated_On DATETIME,
Created_By INT,
Status INT,
contextName NVARCHAR(300)
)


CREATE TABLE #tblRelevancePosts
(
 BuzzPost_Id INT
)

CREATE TABLE #tmpBuzzPostss
(
uniqueId int IDENTITY(1,1) PRIMARY KEY ,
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

CREATE TABLE #tmpUniqueBuzzPostIds
(
	buzzPostId int not null,
)


IF @programId IS NOT NULL
	insert into #tblProgramIds
	select @programId as Program_Id;
ELSE
	insert into #tblProgramIds
	select  DISTINCT Program_Id from Skill_Users_Mapping
	inner join Skills on Skill_Users_Mapping.Skill_Id = Skills.Skill_Id
	where User_Id = @userId;


--insert into #tblBuzzPosts

/* Program Level BuzzPosts */
IF @inludeAllShareTypes = 1 OR @shareType = 1
BEGIN
Insert into #tblProgramBuzzPosts
select 
BuzzPosts.BuzzPost_Id,
BuzzPosts.Buzz_Context_Id,
BuzzPosts.Updated_On,
BuzzPosts.Created_By,
BuzzPosts.Status,
(
	select top 1 Program_Name from Programs where Program_Id = BuzzPosts.Buzz_Context_Id
)  as contextName
from BuzzPosts
where BuzzPost_Share_Type = 1 and 
(
	(@tblContextIdsCount = 0 AND Buzz_Context_Id in (select Program_Id from #tblProgramIds)) 
	OR 
	Buzz_Context_Id IN (SELECT Context_Id from @tblContextIds)
)
and Status = 2 and BuzzPost_Type = @buzzPostType and BuzzPosts.BuzzPost_Id > ISNULL(@latestBuzzId,0)
END
/* Skill Level BuzzPosts */
IF @inludeAllShareTypes = 1 OR @shareType = 3
BEGIN
Insert into #tblSkillBuzzPosts
select 
BuzzPosts.BuzzPost_Id,
BuzzPosts.Buzz_Context_Id,
BuzzPosts.Updated_On,
BuzzPosts.Created_By,
BuzzPosts.Status,
Skill_Name as contextName
from BuzzPosts
inner join Skill_Users_Mapping on BuzzPosts.Buzz_Context_Id = Skill_Users_Mapping.Skill_ID and BuzzPost_Share_Type = 3
inner join Skills on Skill_Users_Mapping.Skill_Id = Skills.Skill_Id
where BuzzPost_Share_Type = 3 and Skill_Users_Mapping.User_Id = @userId and  
(
	(@tblContextIdsCount = 0) 
	OR 
	Buzz_Context_Id IN (SELECT Context_Id from @tblContextIds)
)
and Status = 2 and BuzzPost_Type = @buzzPostType and BuzzPosts.BuzzPost_Id > ISNULL(@latestBuzzId,0)
END
/* Direct Posts to specific Users inside a program */
IF @inludeAllShareTypes = 1 OR @shareType = 2 OR @shareType = 1 /* Checking shareType 1 here inorder to list buzz under the program*/
BEGIN
Insert into #tblDirectProgramBuzzPosts
select 
BuzzPosts.BuzzPost_Id,
BuzzPosts.Buzz_Context_Id,
BuzzPosts.Updated_On,	
BuzzPosts.Created_By,
BuzzPosts.Status,
null as contextName
from BuzzPosts
inner join BuzzPost_Audience on BuzzPosts.BuzzPost_Id = BuzzPost_Audience.BuzzPost_Id
where BuzzPost_Share_Type = 2 and (BuzzPost_Audience.User_Id = @userId or
BuzzPosts.Created_By = @userId)
and (BuzzPost_Type != 1 or Buzz_Context_Id in (select Program_Id from #tblProgramIds))
and Status = 2 and BuzzPost_Type = @buzzPostType and BuzzPosts.BuzzPost_Id > ISNULL(@latestBuzzId,0)
END
/* Team Level BuzzPosts */
IF @inludeAllShareTypes = 1 OR @shareType = 4
BEGIN
Insert into #tblTeamBuzzPosts
select 
BuzzPosts.BuzzPost_Id,
BuzzPosts.Buzz_Context_Id,
BuzzPosts.Updated_On,
BuzzPosts.Created_By,
BuzzPosts.Status,
Team_Name as contextName
from BuzzPosts
inner join Team_Members on BuzzPosts.Buzz_Context_Id = Team_Members.Team_Id and BuzzPost_Share_Type = 4
inner join Teams on Team_Members.Team_Id = Teams.Team_Id
where BuzzPost_Share_Type =  4 and 
(
	@tblContextIdsCount = 0
	OR 
	Teams.Team_Id IN (SELECT Context_Id from @tblContextIds)
)
and Member_Id = @userId and Member_Status = 2 
and Status = 2 and BuzzPost_Type = @buzzPostType and BuzzPosts.BuzzPost_Id > ISNULL(@latestBuzzId,0)
END
/* Open to all system users - Type BuzzPosts */
IF @inludeAllShareTypes = 1 OR @shareType = 5
BEGIN
Insert into #tblSkillBuzzPosts
select 
BuzzPosts.BuzzPost_Id,
BuzzPosts.Buzz_Context_Id,
BuzzPosts.Updated_On,
BuzzPosts.Created_By,
BuzzPosts.Status,
null as contextName
from BuzzPosts
where BuzzPost_Share_Type = 5 
and Status = 2 and BuzzPost_Type = @buzzPostType and BuzzPosts.BuzzPost_Id > ISNULL(@latestBuzzId,0)
END
/* Specific system Users - BuzzPosts */
IF @inludeAllShareTypes = 1 OR @shareType = 6
BEGIN
Insert into #tblSkillBuzzPosts 

select 
BuzzPosts.BuzzPost_Id,
BuzzPosts.Buzz_Context_Id,
BuzzPosts.Updated_On,
BuzzPosts.Created_By,
BuzzPosts.Status,
null as contextName
from BuzzPosts
inner join BuzzPost_Audience on BuzzPosts.BuzzPost_Id = BuzzPost_Audience.BuzzPost_Id
where BuzzPost_Share_Type = 6 and (BuzzPost_Audience.User_Id = @userId or
(BuzzPosts.Created_By = @userId and BuzzPost_MetaData not like '%journey%'))
and Status = 2 and BuzzPost_Type = @buzzPostType and BuzzPosts.BuzzPost_Id > ISNULL(@latestBuzzId,0)
END

/* Draft Buzz created by the current user */
IF @isDraftIncluded = 1
BEGIN
Insert into #tblDraftPosts
select 
BuzzPosts.BuzzPost_Id,
BuzzPosts.Buzz_Context_Id,
BuzzPosts.Updated_On,
BuzzPosts.Created_By,
BuzzPosts.Status,
null as contextName
from BuzzPosts
where (@inludeAllShareTypes = 1 OR BuzzPosts.BuzzPost_Share_Type = @shareType)  AND
(
	@tblContextIdsCount = 0 
	OR 
	(BuzzPosts.Buzz_Context_Id IN (SELECT Context_Id from @tblContextIds))
)
AND BuzzPosts.Created_By = @userId and Status = 1 and BuzzPosts.BuzzPost_Id > ISNULL(@latestBuzzId,0)
END
/* Results Table */
BEGIN
INSERT INTO #tblBuzzPosts
  Select * from #tblProgramBuzzPosts
union
  Select * from #tblSkillBuzzPosts
union
  Select * from #tblDirectBuzzPosts
union 
  Select * from #tblDirectProgramBuzzPosts
union
  Select * from #tblTeamBuzzPosts
union 
  Select * from #tblOpenBuzzPosts
union
  Select * from #tblDraftPosts
END


SET @totalBuzzCount = (select COUNT(1) from #tblBuzzPosts)
SET @OrdeByType = case when @sortType%2 = 0 then 'asc' else 'desc' end;

SET @OrderByQuery = 
					(Case 
						when @sortType < 2 then 'order by BuzzPosts.Status,isUnRead desc,BuzzPosts.Updated_On desc'
						when @sortType < 4 then 'order by BuzzPosts.Updated_On '+@OrdeByType
						when @sortType < 6 then 'order by BuzzPosts.Created_On '+@OrdeByType
						when @sortType < 8 then 'order by BuzzPosts.View_Count '+@OrdeByType
						when @sortType < 10 then 'order by BuzzPosts.Text_Reply_Count '+@OrdeByType
					else '' end);
SET @DateFilterQuery = 
						(case 
						when @dateFilterType = 2 then 'where DATEDIFF(DAY,BuzzPosts.created_On,CURRENT_TIMESTAMP)= 0'  -- Today
						when @dateFilterType = 1 then 'where DATEDIFF(DAY,BuzzPosts.created_On,CURRENT_TIMESTAMP)=1' -- Yesterday
						when @dateFilterType = 4 then 'where DATEDIFF(DAY,BuzzPosts.created_On,CURRENT_TIMESTAMP)<=7' -- Last 7 days
						when @dateFilterType = 5 then 'where DATEDIFF(DAY,BuzzPosts.created_On,CURRENT_TIMESTAMP)<=30' -- Last 30 days
						when @dateFilterType = 6 then 'where DATEDIFF(DAY,BuzzPosts.created_On,CURRENT_TIMESTAMP)<=90' -- Last 90 days
						when @dateFilterType = 7 then 'where DATEDIFF(DAY,BuzzPosts.created_On,CURRENT_TIMESTAMP)<=180' -- Last 180 days
						when @dateFilterType = 8 then 'where DATEDIFF(DAY,BuzzPosts.created_On,CURRENT_TIMESTAMP)<=365' -- Last 365 days
						when @dateFilterType = 9 then 'where DATEDIFF(DAY,BuzzPosts.created_On,CURRENT_TIMESTAMP)>365' -- Before 365 days
						else '' end);

IF(@canIncludeCommentedPosts = 1 AND @getAllPosts != 1)
BEGIN
  INSERT INTO #tblRelevancePosts 
  Select DISTINCT BuzzPost_Comments.BuzzPost_Id from BuzzPost_Comments
	join BuzzPost_Views on BuzzPost_Comments.View_Id = BuzzPost_Views.View_Id
	where BuzzPost_Views.User_Id = @userId
END

IF(@canIncludeMyPosts = 1 AND @getAllPosts != 1)
BEGIN
INSERT INTO  #tblRelevancePosts 
Select BuzzPost_Id from #tblBuzzPosts where Created_By = @userId AND Status = 2 -- Shoud not include Drafts
END

IF(@canIncludeOtherPosts = 1 AND @getAllPosts != 1)
BEGIN
INSERT INTO #tblRelevancePosts 
Select BuzzPost_Id from #tblBuzzPosts where Created_By != @userId
END

IF((@searchText IS NULL OR @searchText = ''))
SET @searchQuery = '';
ELSE IF((@DateFilterQuery IS NOT NULL AND @DateFilterQuery != ''))
SET @searchQuery = ' and BuzzPosts.BuzzPost_Content LIKE ''%'+@searchText+'%'' '
ELSE 
SET @searchQuery = ' where BuzzPosts.BuzzPost_Content LIKE ''%'+@searchText+'%'' '

IF(@getAllPosts != 1)
BEGIN
 SET @CommentedQuery = ' INNER JOIN #tblRelevancePosts ON BuzzPosts.BuzzPost_Id = #tblRelevancePosts.BuzzPost_Id '
END

SET @Query = 
'
INSERT INTO #tmpBuzzPostss
select 
BuzzPosts.BuzzPost_Id as buzzPostId,
BuzzPost_Content as buzzPostContent,
Buzz_Context_Id as buzzPostContextId,
BuzzPost_Share_Type as buzzPostShareType,
Buzz_Context_Type as buzzPostContextType,
BuzzPost_Type as buzzPostType,
BuzzPost_MetaData as buzzPostMetaData,
BuzzPosts.Created_On createdOn,
BuzzPosts.Updated_On as updatedOn,
BuzzPosts.Created_By as createdBy,
BuzzPosts.Status as status,
View_Count as viewCount,
Audio_Reply_Count as audioReplyCount,
Video_Reply_Count as videoReplyCount,
Text_Reply_Count as textReplyCount,
( 
	select 
	BuzzPost_Id as buzzPostId,
	Attachment_Id as attachmentId,
	Attachment_MetaData as attachmentMetaData,
	File_Extn as fileExtension,
	Orginal_File_Url as fileUrl,
	Is_Downloadable as isDownloadable
	from BuzzPost_Attachments
	where BuzzPost_Id = BuzzPosts.BuzzPost_Id
	FOR JSON PATH
) as attachmentsJson,
cast((

	 case when BuzzPosts.Created_By = '+cast(@userId as varchar(20))+' 
	 AND 
	(
		(
			not exists
			(
				select View_Id from BuzzPost_Views where BuzzPost_Id = BuzzPosts.BuzzPost_Id and User_Id = '+cast(@userId as varchar(20))+' 
			) 
			and
			exists
			(
				select Comment_Id from BuzzPost_Comments where BuzzPost_Id = BuzzPosts.BuzzPost_Id 
			)
		) 
		OR 
		(
			(select top 1 Viewed_On from BuzzPost_Views where BuzzPost_Id = BuzzPosts.BuzzPost_Id  and User_Id = '+cast(@userId as varchar(20))+'  order by Viewed_On desc)
			<
			-- Latest comment posted by other users
			(select top 1 buzzcomment.Commented_On from BuzzPost_Comments buzzcomment JOIN BuzzPost_Views buzzView on 
			buzzcomment.View_Id = buzzView.View_Id  where buzzcomment.BuzzPost_Id = BuzzPosts.BuzzPost_Id AND
			buzzView.User_Id != '+cast(@userId as varchar(20))+'  order by buzzcomment.Commented_On desc)
		)
	)
	then 1
	
	
	when Buzzposts.Created_By != '+cast(@userId as varchar(20))+' 
	AND 

	not exists
	(
		select View_Id from BuzzPost_Views where BuzzPost_Id = BuzzPosts.BuzzPost_Id and User_Id = '+cast(@userId as varchar(20))+' 
	)	
	then 1

	else 0

	end
) as bit) as isUnRead,
(First_Name + ''  '' + Last_Name) as authorName,
Profile_Pic as authorProfileImage,
null as commentedText,
contextName,
(
	select Role_Name from Business_Roles
	where Role_Id in
	(
		select Role_Id from User_Business_Role_Mapping where User_Id = Users.User_Id
	)
) as businessRoleName
from #tblBuzzPosts
inner join BuzzPosts  on #tblBuzzPosts.BuzzPost_Id = BuzzPosts.BuzzPost_Id 
inner join Users on BuzzPosts.Created_By = Users.User_Id
'+@CommentedQuery+' '+@DateFilterQuery+@searchQuery+ ' '+@OrderByQuery+' OFFSET '+cast(@offset as varchar(20))+
' ROWS FETCH NEXT '+cast(@rowCount as varchar(20))+' ROWS ONLY'

IF ( @returnData = 1)
BEGIN
EXEC (@Query);
END

INSERT INTO #tmpUniqueBuzzPostIds
Select DISTINCT buzzPostId from #tmpBuzzPostss

Select
#tmpBuzzPostss.buzzPostId,
buzzPostContent,
buzzPostContextId,
buzzPostShareType,
buzzPostContextType,
buzzPostType,
buzzPostMetaData,
createdOn,
updatedOn,
createdBy,
status,
viewCount,
audioReplyCount,
videoReplyCount,
textReplyCount,
attachmentsJson,
isUnRead,
authorName,
authorProfileImage,
(case when isUnRead = 1
then 
(select top(1)  us.First_Name + ' ' + us.Last_Name as fullName,

			(	
				case when bc.Reply_To_Comment_Id != 0

				then 0 

				else 1 

				end

			) as commentType, --0 For Replied and 1 for Commented

			bc.Commented_On as commentedOn

	from   BuzzPost_Comments as bc

	left join BuzzPost_Views as bv on bv.View_Id = bc.View_Id

	left join users as us on bv.User_Id = us.User_Id 

	where bc.BuzzPost_Id =  #tmpBuzzPostss.buzzPostId

	order by bc.Commented_On desc
	
	FOR JSON PATH )
else null end ) as commentedText,
contextName,
businessRoleName	
from #tmpBuzzPostss
INNER JOIN #tmpUniqueBuzzPostIds on #tmpBuzzPostss.buzzPostId = #tmpUniqueBuzzPostIds.buzzPostId
order by uniqueId


END
GO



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
		WHERE ju.User_Id = @userID AND J.Journey_Type = 2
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



CREATE OR ALTER   PROCEDURE [dbo].[GetDocumentAnalyticsByUser]
  @activityIds NVARCHAR(MAX),
  @adminUserId INT,
  @offset INT = 0,
  @rowCount INT = 0,
 @totalUserCount INT = 0 OUTPUT
AS
BEGIN

DECLARE @UdfColumnName AS NVARCHAR(MAX);
DECLARE @Query AS NVARCHAR(MAX)

CREATE TABLE #tblActivityIds
(
  Activity_ID INT
);

CREATE TABLE #analyticDetails
(
  userId INT,
  userName NVARCHAR(200),
  firstName NVARCHAR(200),
  lastName NVARCHAR(200),
  userStatus INT,
  viewedPageCount INT,
  endDate DATETIME,
  mappingMetaData NVARCHAR(MAX),
  activityId INT
);

INSERT INTO #tblActivityIds
   SELECT VALUE from string_split(@activityIds,',');

CREATE TABLE #tblAllowedUserIds
(
  userId INT
);

INSERT INTO #tblAllowedUserIds
   SELECT User_Id FROM dbo.GetAllowedUserIdsForAdminAccess(@adminUserId)

CREATE TABLE #tblUserIds 
( 
	UserId INT 
);

CREATE TABLE #tblActivityUsers
(
  Activity_ID INT,
  User_Id INT
);


INSERT INTO #tblActivityUsers
Select Distinct #tblActivityIds.Activity_ID,User_ID from Learner_Activity_Analytics 
JOIN #tblActivityIds on Learner_Activity_Analytics.Activity_Id = #tblActivityIds.Activity_ID
JOIN #tblAllowedUserIds on Learner_Activity_Analytics.User_Id = #tblAllowedUserIds.userId

INSERT INTO #tblUserIds
Select Distinct User_ID from #tblActivityUsers

IF NOT EXISTS (SELECT 1 FROM #tblUserIds)  
BEGIN  
	INSERT INTO #tblActivityUsers
	Select Distinct #tblActivityIds.Activity_ID,User_ID from Learner_Activity_Analytics
	JOIN #tblActivityIds on Learner_Activity_Analytics.Activity_Id = #tblActivityIds.Activity_ID

	INSERT INTO #tblUserIds
	Select Distinct User_ID from #tblActivityUsers
END

DECLARE @ColumnName AS NVARCHAR(MAX)
DECLARE @TableColumns AS NVARCHAR(MAX)

SELECT @ColumnName= ISNULL(@ColumnName + ',','') 
		+ QUOTENAME(Field_Name)
FROM (SELECT DISTINCT Field_Name,Field_Id FROM Organisation_Meta_Data_Definitions) AS columnNames;


SELECT @TableColumns= ISNULL(@TableColumns + ',','') 
		+ columnName
FROM (SELECT DISTINCT QUOTENAME(Field_Name) + ' VARCHAR(1000)' as columnName,Field_Id FROM Organisation_Meta_Data_Definitions) AS columnNames

CREATE TABLE #tblUserDetails
(
User_Id INT,
First_Name NVARCHAR(200),
Last_Name NVARCHAR(200),
User_Name NVARCHAR(300),
Email NVARCHAR(300),
User_Status INT
)
SET @Query = 'ALTER TABLE #tblUserDetails ADD ' + @TableColumns
EXEC(@Query)

SET @Query =
N'
insert into #tblUserDetails
select * from
(
select 
Users.User_Id,
First_Name,
Last_Name,
User_Name,
Email,
User_Status,
Organisation_Meta_Data_Definitions.Field_Name as fieldName,
case when lower(Field_Type) = ''string'' then User_Meta_Data.Field_Value else List_Item_Value end as fieldValue
from Users
left join User_Meta_Data on Users.User_Id = User_Meta_Data.User_Id
left join Organisation_Meta_Data_Definitions on User_Meta_Data.Field_Id = Organisation_Meta_Data_Definitions.Field_Id
left join User_Defined_Fields_List_Master on User_Meta_Data.Field_Id = User_Defined_Fields_List_Master.Field_Id and User_Meta_Data.Field_Value = cast(User_Defined_Fields_List_Master.List_Item_Id as nvarchar(300))
INNER JOIN #tblUserIds USER_IDS ON USER_IDS.UserId = Users.User_Id
) as sourcetable
PIVOT 
(
MAX(fieldValue) FOR fieldName in (' + @ColumnName + ')
) as PivotTable
'
EXEC(@Query)

INSERT INTO #analyticDetails
Select u.user_Id as userId,
u.User_Name as userName,
u.First_Name as firstName,
u.Last_Name as lastName,
u.User_Status as userStatus,
(
	select COUNT(distinct [key]) from
	(
		select [key]
		from Learner_Activity_Analytics 
		CROSS APPLY 
		(
			select
			[key]
			from
			OPENJSON(Meta_data)
			where value > 0
		)
		as pageViews
		where Activity_Id = actUsers.Activity_Id and User_Id = u.User_Id and Meta_data is not null and Meta_data <> '' and ISJSON(Meta_data) > 0
	)a
) as viewedPageCount,
(
	select max(End_Time)
	from Learner_Activity_Analytics 
	where Activity_Id = actUsers.Activity_Id and User_Id = u.User_Id 
) as endDate,
mam.Mapping_Meta_Data as mappingMetaData,
actUsers.Activity_Id as activityId
from #tblActivityUsers actUsers
JOIN Module_Activities_Mapping mam on actUsers.Activity_Id = mam.Activity_ID
JOIN #tblUserDetails u on actUsers.User_Id = u.User_Id
JOIN #tblActivityIds on actUsers.Activity_Id = #tblActivityIds.Activity_ID		
group by u.User_Id,u.User_Name,u.First_Name,u.Last_Name,u.User_Status,mam.Mapping_Meta_Data,actUsers.Activity_Id

		
SET @totalUserCount = (Select count(*) from #analyticDetails)

IF(@rowCount > 0)
BEGIN
SET @Query =
N'
Select 
userId,
userName,
firstName,
lastName,
firstName +''''+ lastName as userFullName,
userStatus,
viewedPageCount,
endDate,
mappingMetaData,
activityId,
'+ @ColumnName + '
from #analyticDetails ad
join #tblUserDetails u on ad.userId = u.User_Id
ORDER BY CONCAT(firstName,'' '',lastName)
OFFSET '+ (cast(@offset as varchar(10))) +
' Rows FETCH NEXT '+ (cast(@rowCount as varchar(10))) +' ROWS ONLY'

EXEC(@Query)

END
ELSE
BEGIN
SET @Query =
N'
Select 
userId,
userName,
firstName,
firstName +''''+ lastName as userFullName,
lastName,
userStatus,
viewedPageCount,
endDate,
mappingMetaData,
activityId,
'+ @ColumnName + '
from #analyticDetails ad
join #tblUserDetails u on ad.userId = u.User_Id'

EXEC(@Query)
END
END
GO



/****** Object:  StoredProcedure [dbo].[GetFlashCardAnalyticsByCards]    Script Date: 1/30/2020 2:42:45 PM ******/
DROP PROCEDURE [dbo].[GetFlashCardAnalyticsByCards]
GO
/****** Object:  StoredProcedure [dbo].[GetFlashCardAnalyticsByCards]    Script Date: 1/30/2020 2:42:45 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

--Below procedure is for getting Flashcard analytics by Cards
CREATE     procedure [dbo].[GetFlashCardAnalyticsByCards]
	@activityIds NVARCHAR(MAX),
	@adminUserId int,
	@limit int,
	@offset int,

	@totalCount INT = 0 OUTPUT

AS
BEGIN

DECLARE @Query NVARCHAR(MAX) = '';
DECLARE @userFilterQuery NVARCHAR(MAX) = '';

CREATE TABLE #tmpCardAnalytics (
cardNumber int,
cardType NVARCHAR(200),
viewedByCount int,
avgTimeSpent int,
correctAnsCount int,
activityId int,
attempts int,
language NVARCHAR(20)
)


CREATE TABLE #tblUserIds
	(
		userId INT
	)

	INSERT INTO #tblUserIds
	SELECT DISTINCT(User_Id) FROM Module_Audiences WHERE User_Id in (SELECT User_Id FROM dbo.GetAllowedUserIdsForAdminAccess(@adminUserId))

	CREATE TABLE #tblActivityIds
	(
	  Activity_ID INT
	);

	INSERT INTO #tblActivityIds
   SELECT VALUE from string_split(@activityIds,',');

	IF  EXISTS (SELECT 1 FROM #tblUserIds)
	BEGIN
		SET @userFilterQuery = 'Inner Join #tblUserIds tui on la.user_id = tui.userId'
	END

SET @Query =
N'
Insert into #tmpCardAnalytics
SELECT  fp.Card_Number cardNumber,
		fp.Card_Type cardType,
		SUM(IIF(ISNULL(la.Time_Spent, 0) = 0, 0, 1)) viewedByCount,
		SUM(ISNULL(la.Time_Spent, 0)) / IIF(SUM(IIF(la.Time_Spent = 0, 0, 1)) = 0, 1, SUM(IIF(la.Time_Spent = 0, 0, 1))) avgTimeSpent,
		CASE 
		WHEN fp.Card_Type = ''Question Card'' THEN
			SUM(IIF(JSON_VALUE(qr.User_Response_MetaData, ''$.isCorrect'') = ''true'', 1, 0))
		ELSE 
			null
		END as correctAnsCount,
		fp.FlashCard_Activity_Id activityId,
		fp.attempts,
		JSON_VALUE(mam.Mapping_Meta_Data,''$.contentLanguage'') as language
FROM 
(
	SELECT  (ROW_NUMBER() OVER (PARTITION BY FlashCard_Activity_Id ORDER BY Page_Sequence)) Card_Number,
		FlashCard_Activity_Id,
		CASE
		WHEN ISJSON(Page_MetaData) = 1  AND JSON_VALUE(Page_MetaData, ''$.isQuizTemplate'') = ''true'' THEN
			''Question Card''
		ELSE 
			''Flash Card''
		END as Card_Type,
		CASE
		WHEN ISJSON(Page_MetaData) = 1  AND JSON_VALUE(Page_MetaData, ''$.isQuizTemplate'') = ''true'' THEN
			ISNULL(JSON_VALUE(Page_MetaData, ''$.questionConfig.reattemptCount''), 0) + 1
		ELSE
			null
		END as Attempts,
		Page_MetaData
	FROM FlashCard_Activity_Pages
) fp
LEFT JOIN (
	SELECT	[KEY] + 1 Card_Number, 
			MAX(CAST(ISNULL(Value, 0) AS bigint)) Time_Spent,
			a.Activity_Id,
			la.User_Id
	FROM Learner_Activity_Analytics la
	INNER JOIN Activities a on a.Activity_Id = la.Activity_Id	
	'+@userFilterQuery+'
	CROSS APPLY
	OPENJSON(Meta_Data, ''$'')
	WHERE ISJSON(Meta_Data) = 1
	and a.Activity_Type_Id = 12
	GROUP BY [KEY], a.Activity_Id, la.User_Id
) la on la.Card_Number = fp.Card_Number and la.Activity_ID = fp.FlashCard_Activity_Id 
LEFT JOIN Question_Collection qc 
	on	qc.Question_Context_Id = la.Activity_ID 
	and qc.Question_Context_Type = 3
	and JSON_VALUE(IIF(fp.Page_MetaData <> '''', fp.Page_MetaData, null), ''$.questionId'') = qc.Question_Id
LEFT JOIN Question_User_Responses qr on qc.Question_Id = qr.Question_Id and qr.User_Id = la.User_Id
INNER JOIN Module_Activities_Mapping mam on fp.FlashCard_Activity_Id = mam.Activity_Id
INNER JOIN #tblActivityIds on fp.FlashCard_Activity_Id = #tblActivityIds.Activity_ID
GROUP BY fp.FlashCard_Activity_Id, fp.Card_Number, fp.Card_Type, fp.Attempts,mam.Mapping_Meta_Data'

EXEC (@Query)

SET @totalCount  =  (select count(1) from #tmpCardAnalytics)

if @limit = -1 
BEGIN
Select * from #tmpCardAnalytics
END
ELSE 
BEGIN
Select * from #tmpCardAnalytics
order by  cardNumber
OFFSET @offset ROWS FETCH NEXT @limit  ROWS ONLY
END

END
GO



/****** Object:  StoredProcedure [dbo].[GetFlashCardAnalyticsByUserCard]    Script Date: 1/30/2020 2:42:45 PM ******/
DROP PROCEDURE [dbo].[GetFlashCardAnalyticsByUserCard]
GO
/****** Object:  StoredProcedure [dbo].[GetFlashCardAnalyticsByUserCard]    Script Date: 1/30/2020 2:42:45 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER OFF
GO




--Below Procedure is for get Flahcard analytics for users wrt their cards. Along with their UDF's.
--By Amrit
CREATE   procedure [dbo].[GetFlashCardAnalyticsByUserCard]
	@activityIds NVARCHAR(MAX),
	@adminUserId int,
	@searchString NVARCHAR(MAX) = null,
	@limit int,
	@offset int,

	@totalCount INT = 0 OUTPUT

AS
BEGIN

DECLARE @ColumnName AS NVARCHAR(MAX)
DECLARE @ColumnName2 AS NVARCHAR(MAX)
DECLARE @TableColumns AS NVARCHAR(MAX)
DECLARE @Query AS NVARCHAR(MAX) 
DECLARE @searchQuery  AS NVARCHAR(MAX) 
DECLARE @OffSetQuery  AS NVARCHAR(MAX) 

if @searchString != ''
SET @searchQuery = 'WHERE  ( [User Full Name] like ''%' + @searchString + '%'') '
else 
SET @searchQuery = '';


SET @searchString = RTRIM(LTRIM(ISNULL(@searchString, '')))

SELECT @ColumnName= ISNULL(@ColumnName + ',','') 
       + QUOTENAME(Field_Name)
FROM (SELECT DISTINCT Field_Name,Field_Id FROM Organisation_Meta_Data_Definitions) AS columnNames;


SELECT @ColumnName2= ISNULL(@ColumnName2 + ',','') 
       + columnName
FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' + Field_Name + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames


CREATE TABLE #tblActivityIds
(
	Activity_Id INT
);

INSERT INTO #tblActivityIds
   SELECT Value from string_split(@activityIds,',');


SELECT @TableColumns= ISNULL(@TableColumns + ',','') 
       + columnName
FROM (SELECT DISTINCT QUOTENAME(Field_Name) + ' VARCHAR(1000)' as columnName,Field_Id FROM Organisation_Meta_Data_Definitions) AS columnNames

CREATE TABLE #tblUserIds
	(
		UserId INT
	)

	INSERT INTO #tblUserIds
	SELECT User_Id FROM Module_Audiences WHERE User_Id in (SELECT User_Id FROM dbo.GetAllowedUserIdsForAdminAccess(@adminUserId))

	IF NOT EXISTS (SELECT 1 FROM #tblUserIds)
	BEGIN
		INSERT INTO #tblUserIds
		Select User_Id
		from FlashCard_Analytics_By_User_Card_View 
		JOIN #tblActivityIds on FlashCard_Analytics_By_User_Card_View.Activity_Id = #tblActivityIds.Activity_Id
	END

CREATE TABLE #tblUserDetails
(
[User Full Name] NVARCHAR(200),
[User Name] NVARCHAR(200),
user_Id int,
[User Email] NVARCHAR(1000),
[Mobile Number] NVARCHAR(300),
Status NVARCHAR(200),
[Created On] Datetime
)

SET @Query = 'ALTER TABLE #tblUserDetails ADD ' + @TableColumns

EXEC (@Query)

CREATE TABLE #tmpUserCardAnalytics (
User_Id int,
User_Full_Name NVARCHAR(1000),
analytics NVARCHAR(MAX)
)

Declare @userIds nvarchar(MAX)


insert into #tmpUserCardAnalytics
select distinct 
fabuc.USER_ID,
fabuc.User_Full_Name,
(
	select fabucc.Card_Number as cardNumber,fabucc.Time_Spent as timeSpent,fabucc.Score as score,fabucc.Attempts as attempts,fabucc.Card_Type as cardType,JSON_VALUE(mam.Mapping_Meta_Data,'$.contentLanguage') as language from FlashCard_Analytics_By_User_Card_View as fabucc where fabucc.User_Id = fabuc.USER_ID and fabucc.Activity_Id = fabuc.Activity_Id order by fabucc.Card_Number for json PATH
) as analytics
from
FlashCard_Analytics_By_User_Card_View as fabuc
INNER JOIN Module_Activities_Mapping mam on fabuc.Activity_Id = mam.Activity_ID
INNER JOIN #tblActivityIds ON fabuc.Activity_Id = #tblActivityIds.Activity_Id
where fabuc.User_Id in (select UserId from #tblUserIds)

select @userIds = coalesce(@userIds + ', ', '') + cast(User_Id as nvarchar(10))
from #tmpUserCardAnalytics



SET @Query = N'
INSERT into #tblUserDetails
select 
(ISNULL(First_Name,'''') + '' '' + ISNULL(Last_Name,'''')) as [User Full Name],
Users.User_Name as [User Name],
Users.User_Id as user_Id,
Email as [User Email],
Mobile_Number as [Mobile Number],
case when User_Status = 1 then ''Active'' when User_Status = 2 then ''Inactive'' when User_Status = 3 then ''Locked'' else ''Active'' end as Status,
Created_On as [Created On],
' + @ColumnName2 + '
from Users
left join UDF_Summary on Users.User_Id = UDF_Summary.User_Id
where Users.User_Id in ('+@userIds+')
order by(ISNULL(First_Name,'''') + '' '' + ISNULL(Last_Name,''''))
'
EXEC(@Query)

SET @Query = N'SET @totalCount  = (select  COUNT(DISTINCT tua.User_Id) from  #tmpUserCardAnalytics as tua join #tblUserDetails as tud  on tua.User_Id = tud.User_Id '+ @searchQuery+')'

EXEC sp_executesql @Query,N'@totalCount int out',@totalCount out;

if @limit != -1
SET @OffSetQuery = ' OFFSET '+cast(@offset as varchar(20))+' ROWS FETCH NEXT '+cast(@limit as varchar(20))+' ROWS ONLY'
else 
SET @OffSetQuery = ''

SEt @Query = 
N'
select 
tud.user_Id as userId,
tud.[User Full Name] as userFullName,
tud.[User Name] as userName,
tud.[User Email] as userEmail,
tud.Status as userStatus,
tua.analytics as analytics,
' + @ColumnName + '
from 
#tmpUserCardAnalytics as tua
join #tblUserDetails as tud  on tua.User_Id = tud.User_Id '+@searchQuery
+' order by tud.[User Full Name]' +@OffSetQuery

EXEC (@Query)

END
GO



/****** Object:  StoredProcedure [dbo].[GetFlashCardAnalyticsByUsers]    Script Date: 1/30/2020 2:42:45 PM ******/
DROP PROCEDURE [dbo].[GetFlashCardAnalyticsByUsers]
GO
/****** Object:  StoredProcedure [dbo].[GetFlashCardAnalyticsByUsers]    Script Date: 1/30/2020 2:42:45 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

--DIS-3523 END;



--Below Procedure is for get Flahcard analytics for users,along with their UDF's.
--By Amrit
CREATE     procedure [dbo].[GetFlashCardAnalyticsByUsers]
	@activityIds NVARCHAR(MAX),
	@adminUserId int,
	@searchString NVARCHAR(MAX) = null,
	@limit int,
	@offset int,

	@totalCount INT = 0 OUTPUT

AS
BEGIN

DECLARE @ColumnName AS NVARCHAR(MAX)
DECLARE @ColumnName2 AS NVARCHAR(MAX)
DECLARE @TableColumns AS NVARCHAR(MAX)
DECLARE @Query AS NVARCHAR(MAX) 
DECLARE @searchQuery  AS NVARCHAR(MAX) 
DECLARE @OffSetQuery  AS NVARCHAR(MAX) 

if @searchString != ''
SET @searchQuery = 'WHERE  ( [User Full Name] like ''%' + @searchString + '%'' or [User Name] like ''%' + @searchString + '%'' or [User Email] like ''%' + @searchString + '%'' ) '
else 
SET @searchQuery = '';


CREATE TABLE #tblActivityIds
(
	Activity_Id INT
);

INSERT INTO #tblActivityIds
   SELECT Value from string_split(@activityIds,',');

SET @searchString = RTRIM(LTRIM(ISNULL(@searchString, '')))

SELECT @ColumnName= ISNULL(@ColumnName + ',','') 
       + QUOTENAME(Field_Name)
FROM (SELECT DISTINCT Field_Name,Field_Id FROM Organisation_Meta_Data_Definitions) AS columnNames;


SELECT @ColumnName2= ISNULL(@ColumnName2 + ',','') 
       + columnName
FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' + Field_Name + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames




SELECT @TableColumns= ISNULL(@TableColumns + ',','') 
       + columnName
FROM (SELECT DISTINCT QUOTENAME(Field_Name) + ' VARCHAR(1000)' as columnName,Field_Id FROM Organisation_Meta_Data_Definitions) AS columnNames

CREATE TABLE #tblUserDetails
(
[User Full Name] NVARCHAR(200),
[User Name] NVARCHAR(200),
user_Id int,
[User Email] NVARCHAR(1000),
[Mobile Number] NVARCHAR(300),
Status NVARCHAR(200),
[Created On] Datetime
)

SET @Query = 'ALTER TABLE #tblUserDetails ADD ' + @TableColumns

EXEC (@Query)


CREATE TABLE #tblUserIds
	(
		UserId INT
	)

	INSERT INTO #tblUserIds
	SELECT User_Id FROM Module_Audiences WHERE User_Id in (SELECT User_Id FROM dbo.GetAllowedUserIdsForAdminAccess(@adminUserId))

	IF NOT EXISTS (SELECT 1 FROM #tblUserIds)
	BEGIN
		INSERT INTO #tblUserIds
		Select User_Id
		from FlashCard_Analytics_By_User_View 
		JOIN #tblActivityIds on FlashCard_Analytics_By_User_View.Activity_Id = #tblActivityIds.Activity_Id
	END

CREATE TABLE #tmpUserAnalytics (
User_Full_Name NVARCHAR(MAX),
Started_On Datetime,
Completed_On Datetime,
Total_Time_Spent bigint,
Score bigint,
Activity_Id int,
User_Id int
)

Declare @userIds nvarchar(MAX)

insert into #tmpUserAnalytics
Select User_Full_Name,Started_On,Completed_On,Total_Time_Spent,Score,FlashCard_Analytics_By_User_View.Activity_Id,User_Id
from FlashCard_Analytics_By_User_View 
JOIN #tblActivityIds on FlashCard_Analytics_By_User_View.Activity_Id = #tblActivityIds.Activity_Id
where User_Id in (select UserId from #tblUserIds)

select @userIds = coalesce(@userIds + ', ', '') + cast(User_Id as nvarchar(10))
from #tmpUserAnalytics



SET @Query = N'
INSERT into #tblUserDetails
select 
(ISNULL(First_Name,'''') + '' '' + ISNULL(Last_Name,'''')) as [User Full Name],
Users.User_Name as [User Name],
Users.User_Id as user_Id,
Email as [User Email],
Mobile_Number as [Mobile Number],
case when User_Status = 1 then ''Active'' when User_Status = 2 then ''Inactive'' when User_Status = 3 then ''Locked'' else ''Active'' end as Status,
Created_On as [Created On],
' + @ColumnName2 + '
from Users
left join UDF_Summary on Users.User_Id = UDF_Summary.User_Id
where Users.User_Id in ('+@userIds+')
order by(ISNULL(First_Name,'''') + '' '' + ISNULL(Last_Name,''''))
'
EXEC(@Query)

SET @Query = N'SET @totalCount  = (select  COUNT(DISTINCT tua.User_Id) from  #tmpUserAnalytics as tua join #tblUserDetails as tud  on tua.User_Id = tud.User_Id '+ @searchQuery+')'

EXEC sp_executesql @Query,N'@totalCount int out',@totalCount out;

if @limit != -1
SET @OffSetQuery = ' OFFSET '+cast(@offset as varchar(20))+' ROWS FETCH NEXT '+cast(@limit as varchar(20))+' ROWS ONLY'
else 
SET @OffSetQuery = ''

SEt @Query = 
N'
select 
tud.[User Name] as userName,
tud.[User Full Name] as userFullName,
tud.[User Email] as userEmail,
tud.[Mobile Number],
tua.Started_On as startedOn,
tua.Completed_On as completedOn,
tua.Total_Time_Spent as timeSpent,
tua.Score as score,
tua.Activity_Id,
JSON_VALUE(mam.Mapping_Meta_Data,''$.contentLanguage'') as language,
tud.Status as userStatus,
' + @ColumnName + '
from 
#tmpUserAnalytics as tua
INNER JOIN Module_Activities_Mapping mam on tua.Activity_Id = mam.Activity_Id
join #tblUserDetails as tud  on tua.User_Id = tud.User_Id '+@searchQuery
+' order by tud.[User Full Name]' +@OffSetQuery

EXEC (@Query)

END
GO



CREATE OR ALTER PROCEDURE [dbo].[GetLeaderBoardDetails]
	@filterDataCriteria NVARCHAR(MAX) ,
	@fromYear INT,
	@fromMonth INT,
	@toYear INT,
	@toMonth INT,
	@minYear INT OUTPUT,
	@minMonth INT OUTPUT,
	@skillIds NVARCHAR(MAX)
AS

BEGIN

--DROP TABLE IF EXISTS #tblFilterUserIds
--DROP TABLE IF EXISTS #tblSkillIds
--DROP TABLE IF EXISTS #tblLeaderboardDetails

CREATE TABLE #tblLeaderboardDetails
(
userId INT,
userRank INT,
userScore DECIMAL(18,2)

)

CREATE TABLE #tblFilterUserIds
(
	User_Id INT
)

CREATE TABLE #tblSkillIds
(
	Skill_Id INT
)

IF @skillIds is not null
BEGIN
	insert into #tblSkillIds
	select [value] from OPENJSON(@skillIds)
END

IF @filterDataCriteria is not null
BEGIN
	insert into #tblFilterUserIds
	exec FilterUserIds @filterDataCriteria,null,null,null,null,null,null,null,null,null,null,null,null,null,null
END

IF @fromYear is null and @skillIds is null
BEGIN
	insert into #tblLeaderboardDetails
	select 
	Leaderboard.User_Id as userId,
	DENSE_RANK () OVER (ORDER BY MAX(Score) DESC) AS userRank,
	MAX(Score) as userScore
	from Leaderboard 
	inner join Users on Leaderboard.User_Id = Users.User_Id
	where Is_Opted_Out = 0 and User_Status <> 2 and User_Status <> 4
	and
	(
		@filterDataCriteria is null 
		or
		Leaderboard.User_Id  in
		(
			select User_Id from #tblFilterUserIds
		)
	)
	group by Leaderboard.User_Id
END
ELSE IF @skillIds is null
BEGIN
	insert into #tblLeaderboardDetails
	select 
	Leaderboard_Monthly_Summary.User_Id as userId,
	DENSE_RANK () OVER (ORDER BY SUM(Points_Earned) DESC) AS userRank,
	SUM(Points_Earned) as userScore
	from Leaderboard_Monthly_Summary 
	inner join Leaderboard on Leaderboard_Monthly_Summary.User_Id = Leaderboard.User_Id
	inner join Users on Leaderboard_Monthly_Summary.User_Id = Users.User_Id
	where Is_Opted_Out = 0 and User_Status <> 2 and User_Status <> 4
	and
	(
		@filterDataCriteria is null 
		or
		Leaderboard_Monthly_Summary.User_Id  in
		(
			select User_Id from #tblFilterUserIds
		)
	)
	and
	(
		@fromYear is null
		or
		(
			cast(Leaderboard_Monthly_Summary.Year as VARCHAR(5)) + CASE WHEN LEN(Month) = 1 THEN '0' + cast(Month as varchar(5))  ELSE cast(Month as varchar(5)) END >= cast(@fromYear as VARCHAR(5)) + CASE WHEN LEN(@fromMonth) = 1 THEN '0' + cast(@fromMonth as varchar(5))  ELSE cast(@fromMonth as varchar(5)) END
			and cast(Leaderboard_Monthly_Summary.Year as VARCHAR(5)) + CASE WHEN LEN(Month) = 1 THEN '0' + cast(Month as varchar(5))  ELSE cast(Month as varchar(5)) END <= cast(@toYear as VARCHAR(5)) + CASE WHEN LEN(@toMonth) = 1 THEN '0' + cast(@toMonth as varchar(5))  ELSE cast(@toMonth as varchar(5)) END
		)
	)
	group by Leaderboard_Monthly_Summary.User_Id
END
ELSE
BEGIN
	insert into #tblLeaderboardDetails
	select 
	Leaderboard_Monthly_Summary.User_Id as userId,
	DENSE_RANK () OVER (ORDER BY SUM(pointsEarned) DESC) AS userRank,
	SUM(pointsEarned) as userScore
	from Leaderboard_Monthly_Summary 
	inner join Leaderboard on Leaderboard_Monthly_Summary.User_Id = Leaderboard.User_Id
	inner join Users on Leaderboard_Monthly_Summary.User_Id = Users.User_Id
	CROSS APPLY
	(
		select
		SUM(pointsEarned) as pointsEarned
		from
		OPENJSON(Skill_Aggregates)
		WITH
		(
			skillId INT '$.skillId',
			pointsEarned DECIMAL(18,2) '$.pointsEarned'
		) as skillAggregates
		inner join #tblSkillIds on skillAggregates.skillId = #tblSkillIds.Skill_Id
	) skillPoints
	where Is_Opted_Out = 0 and User_Status <> 2 and User_Status <> 4
	and
	(
		@filterDataCriteria is null 
		or
		Leaderboard_Monthly_Summary.User_Id  in
		(
			select User_Id from #tblFilterUserIds
		)
	)
	and
	(
		@fromYear is null
		or
		(
			cast(Leaderboard_Monthly_Summary.Year as VARCHAR(5)) + CASE WHEN LEN(Month) = 1 THEN '0' + cast(Month as varchar(5))  ELSE cast(Month as varchar(5)) END >= cast(@fromYear as VARCHAR(5)) + CASE WHEN LEN(@fromMonth) = 1 THEN '0' + cast(@fromMonth as varchar(5))  ELSE cast(@fromMonth as varchar(5)) END
			and cast(Leaderboard_Monthly_Summary.Year as VARCHAR(5)) + CASE WHEN LEN(Month) = 1 THEN '0' + cast(Month as varchar(5))  ELSE cast(Month as varchar(5)) END <= cast(@toYear as VARCHAR(5)) + CASE WHEN LEN(@toMonth) = 1 THEN '0' + cast(@toMonth as varchar(5))  ELSE cast(@toMonth as varchar(5)) END
		)
	)
	and
	(
		@skillIds is null
		or
		exists
		(
			select
			skillId
			from
			OPENJSON(Skill_Aggregates)
			WITH
			(
				skillId INT '$.skillId',
				pointsEarned DECIMAL(18,2) '$.pointsEarned'
			) as skillAggregates
			inner join #tblSkillIds on skillAggregates.skillId = #tblSkillIds.Skill_Id
		)
	)
	group by Leaderboard_Monthly_Summary.User_Id
END

SELECT top 1 @minYear=Year,@minMonth=Month  from Leaderboard_Monthly_Summary order by Year,Month asc;

select 
userRank,
userId,
userScore,
First_Name + ' ' + Last_Name as userFullName,
Profile_Pic as userImage
from
#tblLeaderboardDetails
inner join Users on #tblLeaderboardDetails.userId = Users.User_Id
order by userRank

END

GO



CREATE OR ALTER   PROCEDURE [dbo].[GetLearnerModuleAnalytics]
	@udfFilterJson NVARCHAR(MAX),
	@managerId INT,
	@managerTypeId INT,
	@fetchNestedReportees BIT,
	@userId INT,
	@moduleFromDate DATETIME,
	@moduleToDate DATETIME,
	@programId INT,
	@skillId INT,
	@moduleId INT,
	@moduleIds VARCHAR(MAX),
	@offset INT,
	@fetchCount INT,
	@fetchUdfDetails BIT,
	@fetchManagerDetails BIT,
	@fetchAssesmentDetail BIT,
	@fetchActivityAnalytics BIT,
	@fetchModuleSpecificDetails BIT,
	@adminUserId INT,
	@orderBy NVARCHAR(300),
	@orderByType NVARCHAR(300),
	@fetchTotalCount BIT,
	@isReport BIT,
	@moduleType INT,
	@partnerId INT,
	@isComplete INT,
	@inProgress INT,
	@notStarted INT,
	@timezoneOffsetInMins INT,
	@firstName NVARCHAR(100),
	@lastName NVARCHAR(100),
	@userName NVARCHAR(150),
	@email NVARCHAR(150),
	@userContexts NVARCHAR(50),
	@userStatus INT,
	@fetchAssesmentResult BIT,
	@fetchIltDetails BIT,
	@fromTimePeriod DATETIME = null,
	@toTimePeriod DATETIME = null,
	@fetchCompletionDetails BIT = 1,
	@fetchLastAccessedOn BIT = 1,
	@journeyId INT = null,
	@includeInActiveUsers BIT,
	@searchText NVARCHAR(150)
AS

BEGIN

--DROP TABLE IF EXISTS #tblUserManagerDetails
--DROP TABLE IF EXISTS #tblFilteredUserIds
--DROP TABLE IF EXISTS #tblFilteredModuleIds
--DROP TABLE IF EXISTS #tblActivityScoresView
--DROP TABLE IF EXISTS #tblModuleDetails
--DROP TABLE IF EXISTS #tblFilteredModuleAndUserIds
--DROP TABLE IF EXISTS #tblFilteredModuleAndUserIdsWithDuplicates


DECLARE @Query AS NVARCHAR(MAX)
DECLARE @iltDetailsQuery NVARCHAR(MAX) = ''
DECLARE @iltActivityDetailsQuery NVARCHAR(MAX) = ''
DECLARE @batchDetailsQuery NVARCHAR(MAX) = ''
DECLARE @OrderByQuery AS NVARCHAR(MAX) = ''
DECLARE @moduleAudienceFilter NVARCHAR(MAX) = ''
DECLARE @timeZone VARCHAR(50) = (select Setting_Value from Application_Settings where Setting_Id = 13)
DECLARE @fullDayHours DECIMAL = 8;

SET @fullDayHours = (select cast(JSON_Value(Setting_Value,'$.classroomModuleConfig.fullDayHours') as DECIMAL) from Application_Settings where Setting_Id = 44 and Setting_Value is not null and Setting_Value <> '' and ISJSON(Setting_Value) > 0)

DECLARE @UdfSummaryColumnName AS NVARCHAR(MAX)

DECLARE @ManagerColumnName AS NVARCHAR(MAX)
DECLARE @ManagerTableColumns AS NVARCHAR(MAX)
DECLARE @SelectColumns NVARCHAR(MAX) 

DECLARE @enableSessionsForBatches BIT
DECLARE @externalTrainingEnabled BIT

DECLARE @moduleTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_module' and Language = 'en')
DECLARE @skillTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_skill_short' and Language = 'en')
DECLARE @programTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_program' and Language = 'en')

declare @aliasTotalCount varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'TotalCount','[Total Count]') 
declare @aliasUserName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'UserName','[User Id]') 
declare @aliasUserDisplayName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'UserDisplayName','[User Name]') 
declare @aliasUserStatus varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'UserStatus','[User Status]')
declare @aliasModuleName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ModuleName','[' + @moduleTerminology + ' Name]') 
declare @aliasModuleType varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ModuleType','[' + @moduleTerminology + ' Type]') 
declare @aliasEstimatedDuration varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'EstimatedDuration','[Estimated Duration]') 
declare @aliasPrimaryTag varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'PrimaryTag','[Primary Tag]') 
declare @aliasSecondaryTag varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'SecondaryTag','[Secondary Tag]') 
declare @aliasEnrollmentTypeDescription varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'EnrollmentTypeDescription','[Enrollment Type]')
declare @aliasModuleStatus varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ModuleStatus','[' + @moduleTerminology + ' Status]')
declare @aliasCompletionPercentage varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'CompletionPercentage','[Completion Percentage]')
declare @aliasPublishedOn varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'PublishedOn','[Enrolled On]')
declare @aliasStartedOn varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'StartedOn','[Started On]')
declare @aliasTimeSpent varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'TimeSpent','[Time Spent]')
declare @aliasCompletedOn varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'CompletedOn','[Completed On]')
declare @aliasLatestActivityOn varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'LastAccessedOn','[Last Accessed On]')
declare @aliasIsComplete varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'IsComplete','[Is Complete]')
declare @aliasProgramName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ProgramName','[' + @programTerminology + ' Name]')
declare @aliasSkillName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'SkillName','[' + @skillTerminology + ' Name]')
declare @aliasAssesmentCount varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'AssesmentCount','[Assessment Count]')
declare @aliasPassCount varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'PassCount','[Pass Count]')
declare @aliasAverageScore varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'AverageScore','[Average Score]')
declare @aliasAssesmentResult varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'AssesmentResult','[Assesment Result]')
declare @aliasPreRead varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'PreRead','[Pre Read]')
declare @aliasInclassMaterial varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'InclassMaterial','[Inclass Material]')
declare @aliasPostRead varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'PostRead','[Post Read]')
declare @aliasBatchName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'BatchName','[Batch Name]')
declare @aliasBatchStartDate varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'BatchStartDate','[Batch Start Date]')
declare @aliasBatchEndDate varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'BatchEndDate','[Batch End Date]')
declare @aliasILTModuleType varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ILTModuleType','[Training Type]')
declare @aliasTotalSessions varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'TotalSessions','[Total Sessions]')
declare @aliasSessionsAttended varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'SessionsAttended','[Sessions Attended]')
declare @aliasInstructorUserIds varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'InstructorIds','[Instructor User Ids]')

SET @timezoneOffsetInMins = @timezoneOffsetInMins * -1

IF @fetchUdfDetails = 1
BEGIN
	SELECT @UdfSummaryColumnName = ISNULL(@UdfSummaryColumnName + ',','') 
		   + columnName
	FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' +  IIF(ISNULL(@isReport,0) = 0, REPLACE(Field_Name,' ','_'),Field_Name) + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames
END

IF @fetchManagerDetails = 1
BEGIN
	SELECT @ManagerColumnName= ISNULL(@ManagerColumnName + ',','') 
		   + QUOTENAME(Manager_Type_Name)
	FROM (SELECT DISTINCT case when ISNULL(@isReport,0) = 0 then REPLACE(Manager_Type_Name,' ','_') else Manager_Type_Name end as Manager_Type_Name,Manager_Type_Id FROM Manager_Type_Definitions) AS columnNames;


	SELECT @ManagerTableColumns= ISNULL(@ManagerTableColumns + ',','') 
		   + columnName
	FROM (SELECT DISTINCT QUOTENAME(case when ISNULL(@isReport,0) = 0 then REPLACE(Manager_Type_Name,' ','_') else Manager_Type_Name end) + ' VARCHAR(1000)' as columnName,Manager_Type_Id FROM Manager_Type_Definitions) AS columnNames
END

IF @fetchIltDetails = 1
BEGIN
	select 
	@enableSessionsForBatches = JSON_VALUE(Setting_Value,'$.classroomModuleConfig.enableSessionsForBatches'), 
	@externalTrainingEnabled = JSON_VALUE(Setting_Value,'$.classroomModuleConfig.externalTrainingEnabled') 
	from Application_Settings where Setting_Id = 44
END

CREATE TABLE #tblActivityScoresView
(
ActivityId INT,
UserId INT,
UserScorePercentage DECIMAL(5,2),
Result NVARCHAR(10)
)

CREATE CLUSTERED INDEX clIndx_#tblActivityScoresView ON #tblActivityScoresView (ActivityId,UserId);

CREATE TABLE #tblModuleDetails
(
Module_Id INT,
Module_Type NVARCHAR(500),
Module_Type_Id INT,
Partner_Id INT,
Primary_Tag NVARCHAR(1000),
Secondary_Tag NVARCHAR(1000)
)

CREATE TABLE #tblUserManagerDetails
(
User_Id INT
)


CREATE TABLE #tblFilteredUserIds
(
User_Id INT
)
CREATE CLUSTERED INDEX clIndx_tblFilteredUserIds ON #tblFilteredUserIds (User_Id);


CREATE TABLE #tblFilteredModuleIds
(
Module_Id INT
)

CREATE TABLE #tblFilteredModuleAndUserIdsWithDuplicates
(
User_Id INT,
Module_Id INT,
TotalCount INT
)

CREATE TABLE #tblFilteredModuleAndUserIds
(
User_Id INT,
Module_Id INT,
TotalCount INT
)


insert into #tblFilteredUserIds
exec FilterUserIds @udfFilterJson,@managerId,@managerTypeId,@fetchNestedReportees,@userId,@adminUserId,@firstName,@lastName,@userName,@email,@userContexts,@userStatus,@journeyId,@includeInActiveUsers,@searchText

insert into #tblFilteredModuleIds
exec FilterModuleIds @programId,@skillId,@moduleId,@moduleType,@partnerId,@moduleIds,@journeyId





IF @ManagerColumnName IS NOT NULL
BEGIN

	SET @Query = 'ALTER TABLE #tblUserManagerDetails ADD ' + @ManagerTableColumns

	EXEC(@Query)

	SET @Query =
	N'
		insert into #tblUserManagerDetails
		select * from
		(
			select 
			Users.User_Id,
			case when ' + cast(ISNULL(@isReport,0) as varchar(1)) + ' = 0 then REPLACE(Manager_Type_Name,'' '',''_'') else Manager_Type_Name end as Manager_Type_Name,		
			(
				select (First_Name + '' '' + Last_Name) from Users
				where User_Id = User_Managers.Manager_Id
			) as Manager_Name
			from #tblFilteredUserIds
			inner join Users on #tblFilteredUserIds.User_Id = Users.User_Id 
			left join User_Managers on Users.User_Id = User_Managers.User_Id
			left join Manager_Type_Definitions on User_Managers.Manager_Type_Id = Manager_Type_Definitions.Manager_Type_Id
		) as sourcetable
		PIVOT 
		(
			MAX(Manager_Name) FOR Manager_Type_Name in (' + @ManagerColumnName + ')
		) as PivotTable

	'

	EXEC(@Query)
END

IF @fetchAssesmentDetail = 1 and @orderBy in ('AssesmentCount','PassCount','AverageScore','AssesmentResult')
BEGIN
	insert into #tblActivityScoresView
	select 
	ActivityId,
	UserId,
	(
		case when UserScorePercentage < - 100 then -100
		when UserScorePercentage > 100 then 100
		else UserScorePercentage
		end
	) as UserScorePercentage,
	Result 
	from ActivityScores_View
	inner join Module_Activities_Mapping on ActivityScores_View.ActivityId = Module_Activities_Mapping.Activity_Id
	inner join #tblFilteredModuleIds on Module_Activities_Mapping.Module_Id = #tblFilteredModuleIds.Module_Id
	inner join #tblFilteredUserIds on ActivityScores_View.UserId = #tblFilteredUserIds.User_Id
END


IF @fetchModuleSpecificDetails = 1
BEGIN
	insert into #tblModuleDetails
	select 
	Module_Id,
	(
		case when Partner_Name is not null then Partner_Name	 
		when Module_Type != 3 then Type_Name 
		else 
		(
			SELECT  Partner_Name FROM MOOC_PARTNERS WHERE Partner_Id in 
			(
				SELECT Partner_Id from MOOC_Course_Catalog where MOOC_Course_ID = Module_LessonId
			)
		)
		end
	)
	as [Module_Type],
	Module_Type as [Module_Type_Id],
	(
		case when Partner_Id is not null then Partner_Id
		when Module_Type != 3 then null 
		else
		(
			SELECT  Partner_Id FROM MOOC_PARTNERS WHERE Partner_Id in 
			(
				SELECT Partner_Id from MOOC_Course_Catalog where MOOC_Course_ID = Module_LessonId
			)
		)
		end
	)
	as [Partner_Id],
	(
		select TOP 1 Tag_Name from Module_Tag_Mapping
		inner join Module_Tags on 
		Module_Tag_Mapping.Tag_Id = Module_Tags.Tag_Id
		where Module_Id = Modules.Module_ID
		and Is_Primary = 1
	) as [Primary_Tag],
	(
		select TOP 1 Tag_Name from Module_Tag_Mapping
		inner join Module_Tags on 
		Module_Tag_Mapping.Tag_Id = Module_Tags.Tag_Id
		where Module_Id = Modules.Module_ID
		and Is_Primary = 0
	) as [Secondary_Tag]
	from Modules
	inner join Constants_Module_Types on Modules.Module_Type = Constants_Module_Types.Type_Id
	left join MOOC_PARTNERS on Module_Type = 1 and IIF(Module_Metadata = '',0,cast(JSON_VALUE(Module_Metadata,'$.moduleCourseType') as int)) = Partner_Id
	where
	(Module_State in (2,4)  or (Module_Type = 4 and Module_State in (2,3)) or (Module_Type =  2 and Module_State = 1))
END



SET @SelectColumns = N'
' + IIF(@fetchTotalCount = 1 and ISNULL(@isReport,0) = 0, 'TotalCount as ' + @aliasTotalCount + ',','') + '
' + IIF(ISNULL(@isReport,0) = 0,'Users.User_Id as UserId,','') + '
User_Name as ' + @aliasUserName + ',
(First_Name + '' '' + Last_Name) as ' + @aliasUserDisplayName + ',
Email,
'+IIF(@journeyId IS NULL, 'case when User_Status = 1 then ''Active'' when User_Status = 2 then ''Inactive'' when User_Status = 3 then ''Locked'' else ''Active'' end as ' + @aliasUserStatus + ',','')
+IIF(ISNULL(@isReport,0) = 0, 'Modules.Module_Id as ModuleId,','') + '
Module_Name as ' + @aliasModuleName + ',
' + IIF(@fetchModuleSpecificDetails = 1, '#tblModuleDetails.Module_Type as ' + @aliasModuleType + ',' + IIF(ISNULL(@isReport,0) = 0, 'Partner_Id as PartnerId,','')  + IIF(@journeyId IS NULL,'Primary_Tag as ' + @aliasPrimaryTag + ',Secondary_Tag as ' + @aliasSecondaryTag + ',',''),'') + '
' + IIF(@fetchModuleSpecificDetails = 1 AND @journeyId IS NULL, 
'case when Modules.Module_Type = 1 or Modules.Module_Type = 3 then NULLIF(Module_Est_Time,0) 
when Modules.Module_Type = 4 and Audience_Metadata is not null and Audience_Metadata <> '''' and ISJSON(Audience_Metadata) > 0 then NULLIF(dbo.GetEstimatedDurationForClassroom(Modules.Module_Id,cast(ISNULL(JSON_VALUE(Audience_Metadata,''$.batchId''),0) as int),''' + @timeZone + ''',' + cast(@fullDayHours as varchar(10)) + '),0)
when Modules.Module_Type = 2 and Module_Metadata is not null and Module_Metadata <> '''' and ISJSON(Module_Metadata) > 0 then NULLIF(cast(COALESCE(JSON_VALUE(Module_Metadata,''$.actualSessionDuration''),JSON_VALUE(Module_Metadata,''$.sessionDuration'')) as decimal(18,2)),0)
else null end as ' + @aliasEstimatedDuration + ',','') 
 + IIF(@fetchModuleSpecificDetails = 1 AND @journeyId IS NULL, 
 'case 
 when Modules.Module_Type = 1 AND Cumulative_Time_Spent > 0 AND Module_Est_Time > 0 AND Cumulative_Time_Spent > (2 * Module_Est_Time) THEN (2 * Module_Est_Time)    
 when Modules.Module_Type = 1 or Modules.Module_Type = 2 then NULLIF(Cumulative_Time_Spent,0)
 when Modules.Module_Type = 4 and Audience_Metadata is not null and Audience_Metadata <> '''' and ISJSON(Audience_Metadata) > 0 and Is_Complete = 1 then NULLIF(dbo.GetCumulativeTimeSpentForClassroom(Modules.Module_Id,cast(ISNULL(JSON_VALUE(Audience_Metadata,''$.batchId''),0) as int),Users.User_Id,''' + @timeZone + ''',' + cast(@fullDayHours as varchar(10)) + ',null,null),0)
 when Modules.Module_Type = 3 and Cumulative_Time_Spent > 0 then Cumulative_Time_Spent 
 when Modules.Module_Type = 3 and Module_Est_Time > 0 and Completion_Percentage > 0 then cast((Module_Est_Time * Completion_Percentage) / 100 as int)
 else null end as ' + @aliasTimeSpent + ',','') 
 + IIF(ISNULL(@isReport,0) = 0, 'Enrollment_Type as EnrollmentType,','')
+IIF(@journeyId IS NULL,'(
	case
		when Enrollment_Type = 1 then ''Push Enrollment''
		when Enrollment_Type = 2 then ''Self Enrollment''
		when Enrollment_Type = 3 then ''Manager Enrolled''
	end
) as ' + @aliasEnrollmentTypeDescription + ',','')
+IIF(@journeyId IS NULL,'(
	case when (Is_Complete = 1 and Completion_Percentage > 0)
	then ''Completed''
	when (Is_Complete = 0 and Completion_Percentage > 0 and  Completion_Percentage < 100)
	then ''In Progress''
	else
	''Not Started''
	end
) 
as ' + @aliasModuleStatus + ',','')
 + IIF(@fetchCompletionDetails = 1, 'Completion_Percentage as ' + @aliasCompletionPercentage + ',','') + '
' + IIF(ISNULL(@isReport,0) = 0, 'Module_LessonId as ModuleLessonId,','') + '
Published_On as ' + @aliasPublishedOn + ',
' + IIF(@fetchActivityAnalytics = 1, 'case when Modules.Module_Type = 1 and (Is_Complete = 1 or Completion_Percentage > 0) then ISNULL(Started_On,Published_On) when Modules.Module_Type = 1 and Is_Complete = 0 and Completion_Percentage = 0 then null else Started_On end as ' + @aliasStartedOn + ',','') + '
' + IIF(@fetchCompletionDetails = 1, 'Completed_On as ' + @aliasCompletedOn + ',','') + '
' + IIF(@fetchLastAccessedOn = 1 AND @journeyId IS NULL, 'case when Modules.Module_Type = 1 and Is_Complete = 1 then ISNULL(Latest_Activity_On,Completed_On) else Latest_Activity_On end as ' + @aliasLatestActivityOn + ',','') + '
' + IIF(@fetchCompletionDetails = 1 AND @journeyId IS NULL, IIF(ISNULL(@isReport,0) = 0, 'Is_Complete as ' + @aliasIsComplete + ',','case when Is_Complete = 1 then ''Yes'' else ''No'' end as ' + @aliasIsComplete + ','),'') + '
' + IIF(ISNULL(@isReport,0) = 0, 'Programs.Program_Id as ProgramId,','') + '
' + IIF(@journeyId IS NULL,'Program_Name as ' + @aliasProgramName+',','') + '
' + IIF(ISNULL(@isReport,0) = 0, 'Skills.Skill_Id as SkillId,','') + '
Skill_Name as ' + @aliasSkillName + '
' + IIF(@fetchAssesmentDetail = 1, ',AssesmentCount as ' + @aliasAssesmentCount + ',PassCount as ' + @aliasPassCount + ',AverageScore as ' + @aliasAverageScore  + IIF(@fetchAssesmentResult = 1, ',AssesmentResult as ' + @aliasAssesmentResult,''),'') + '
' + IIF(@fetchIltDetails = 1, ',Attendance,Comments,PreRead as ' + @aliasPreRead + ',InclassMaterial as ' + @aliasInclassMaterial + ',PostRead as ' + @aliasPostRead + ',Survey,Batch_Name as ' + @aliasBatchName + ',Batch_Start_Date as ' + @aliasBatchStartDate + ',Batch_End_Date as ' + @aliasBatchEndDate + ',Instructors,InstructorIds as '+@aliasInstructorUserIds,'') + '
' + IIF(@fetchIltDetails = 1 and @externalTrainingEnabled = 1, ',ILTModuleType as ' + @aliasILTModuleType,'') + '
' + IIF(@fetchIltDetails = 1 and @enableSessionsForBatches = 1, ',TotalSessions as ' + @aliasTotalSessions + ',SessionsAttended as ' + @aliasSessionsAttended,'') + '
' + IIF(@fetchUdfDetails = 1, ',' + @UdfSummaryColumnName,'') + '
' + IIF(@ManagerColumnName is not null, ',' + @ManagerColumnName,'') + '
'

SET @moduleAudienceFilter = 
case when @isComplete is not null or @inProgress is not null or @notStarted is not null or @moduleFromDate is not null or @moduleToDate is not null or @fromTimePeriod is not null or @toTimePeriod is not null then
TRIM
('and ' FROM
	' where '
	+ IIF(@isComplete is not null, '(Is_Complete = 1 and Completion_Percentage > 0) and','') 
	+ IIF(@inProgress is not null, '(Is_Complete = 0 and Completion_Percentage > 0 and  Completion_Percentage < 100) and','') 
	+ IIF(@notStarted is not null, '(Is_Complete = 0 and Completion_Percentage = 0) and','')
	+ IIF(@moduleFromDate is not null, 'Published_On >= ''' + cast(@moduleFromDate as varchar(100)) + ''' and ','')
	+ IIF(@moduleToDate is not null, 'Published_On <= ''' + cast(@moduleToDate as varchar(100)) + ''' and ','')
	+ IIF(@fromTimePeriod is not null and @toTimePeriod is not null, '
	(
		(Published_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' and Published_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
		or 
		(Completed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' and Completed_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
		or 
		(Latest_Activity_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' and Latest_Activity_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
	) 
	and ','')
	+ IIF(@fromTimePeriod is not null and @toTimePeriod is null, '
	(
		Published_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
		or 
		Completed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' 
		or 
		Latest_Activity_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
	) 
	and ','')
	+ IIF(@toTimePeriod is not null and @fromTimePeriod is null, '
	(
		Published_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
		or 
		Completed_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
		or 
		Latest_Activity_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
	) and ','')
)
else
''
end

IF @fetchIltDetails = 1 
BEGIN
SET @iltDetailsQuery = N'OUTER APPLY
(
	select
	Batch_Id,
	TotalSessions,
	Attendance_status as attendance,
	comments,
	SessionsAttended,
	case when  isSurveyAvailable = 1
	then
		case when isSurveyAttended = 1 then ''Submitted'' else ''Not Submitted'' end
	else 
		''NA'' 
	end as survey,
	case when Modules.Module_Type = 4
	then
		case when Module_Metadata is not null and Module_Metadata <> ''''
		then 
			case when ISNULL(JSON_VALUE(Module_Metadata,''$.trainingType''),'''') <> '''' 
			then
				case when JSON_VALUE(Module_Metadata,''$.trainingType'') = 1 then ''Internal''
				when JSON_VALUE(Module_Metadata,''$.trainingType'') = 2 then ''External''
				end
			else
				null
			end
		else 
			null
		end 
	end as ILTModuleType
	from
	Classroom_Module_Users where Module_Id = Module_Audiences.Module_Id and User_Id = Module_Audiences.User_Id
) iltDetails '
SET @iltActivityDetailsQuery = 'OUTER APPLY
(
	select
	case 
	when 
	exists
	(
		select 1 from Module_Activities_Mapping
		inner join Learner_Activity_Completion on Module_Activities_Mapping.Activity_Id = Learner_Activity_Completion.Activity_Id
		where Module_Id = Module_Audiences.Module_Id and User_Id = Module_Audiences.User_Id and Mapping_Type = 1
	) then ''Completed''
	when 
	exists
	(
		select 1 from Module_Activities_Mapping
		inner join Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id
		where Module_Id = Module_Audiences.Module_Id and User_Id = Module_Audiences.User_Id and Mapping_Type = 1
	) then ''In Progress''
	when
	exists
	(
		select 1 from Module_Activities_Mapping
		where Module_Id = Module_Audiences.Module_Id and Mapping_Type = 1
	) then ''Not Started''
	else ''NA''
	end as PreRead,
	case 
	when 
	exists
	(
		select 1 from Module_Activities_Mapping
		inner join Learner_Activity_Completion on Module_Activities_Mapping.Activity_Id = Learner_Activity_Completion.Activity_Id
		where Module_Id = Module_Audiences.Module_Id and User_Id = Module_Audiences.User_Id and Mapping_Type = 2
	) then ''Completed''
	when 
	exists
	(
		select 1 from Module_Activities_Mapping
		inner join Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id
		where Module_Id = Module_Audiences.Module_Id and User_Id = Module_Audiences.User_Id and Mapping_Type = 2
	) then ''In Progress''
	when
	exists
	(
		select 1 from Module_Activities_Mapping
		where Module_Id = Module_Audiences.Module_Id and Mapping_Type = 2
	) then ''Not Started''
	else ''NA''
	end as InclassMaterial,
	case 
	when 
	exists
	(
		select 1 from Module_Activities_Mapping
		inner join Learner_Activity_Completion on Module_Activities_Mapping.Activity_Id = Learner_Activity_Completion.Activity_Id
		where Module_Id = Module_Audiences.Module_Id and User_Id = Module_Audiences.User_Id and Mapping_Type = 3
	) then ''Completed''
	when 
	exists
	(
		select 1 from Module_Activities_Mapping
		inner join Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id
		where Module_Id = Module_Audiences.Module_Id and User_Id = Module_Audiences.User_Id and Mapping_Type = 3
	) then ''In Progress''
	when
	exists
	(
		select 1 from Module_Activities_Mapping
		where Module_Id = Module_Audiences.Module_Id and Mapping_Type = 3
	) then ''Not Started''
	else ''NA''
	end as PostRead
	where  Modules.Module_Type = 4

) iltActivityDetails '
SET @batchDetailsQuery = N'OUTER APPLY
(
	select 
	Module_Batches.Batch_Id,
	Batch_Name,
	Batch_Start_Date,
	Batch_End_Date,
	STRING_AGG(First_Name + '' '' + Last_Name,'','') as Instructors,
	STRING_AGG(User_Name,'','') as InstructorIds
	from Module_Batches
	inner join Classroom_Module_Users on Module_Batches.Module_Id = Classroom_Module_Users.Module_Id and Module_Batches.Batch_Id = Classroom_Module_Users.Batch_Id and Classroom_Module_Users.User_Id = Module_Audiences.User_Id
	left join Module_Batch_Instructors on Module_Batches.Batch_Id  = Module_Batch_Instructors.Batch_Id
	left join Users on Module_Batch_Instructors.Instructor_User_Id = Users.User_Id
	where 
	Classroom_Module_Users.Module_Id = Module_Audiences.Module_Id and Classroom_Module_Users.User_Id = Module_Audiences.User_Id and Classroom_Module_Users.Batch_Id = iltDetails.Batch_Id
	group by Module_Batches.Batch_Id,Batch_Name,Batch_Start_Date,Batch_End_Date
) batchDetails '

END


SET @Query = N'
insert into #tblFilteredModuleAndUserIdsWithDuplicates
select User_Id,Module_Id,TotalCount
from
(
	SELECT  
	Users.User_Id,
	Modules.Module_Id,
	' + IIF(@fetchTotalCount = 1 and ISNULL(@isReport,0) = 0, 'COUNT(1) OVER() as TotalCount,','null as TotalCount,') + '
	' + (select TOP 1 Item from UTIL_SplitString(@SelectColumns,',') where Item like '%' + ISNULL(@orderBy,'User_Name') + '%') + '
	FROM #tblFilteredUserIds
	INNER JOIN Users on #tblFilteredUserIds.User_Id = Users.User_Id
	inner join Module_Audiences on Module_Audiences.User_Id = #tblFilteredUserIds.User_Id 
	INNER JOIN #tblFilteredModuleIds on Module_Audiences.Module_ID = #tblFilteredModuleIds.Module_ID 
	INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
	' + IIF(@fetchModuleSpecificDetails = 1, 'INNER JOIN #tblModuleDetails on Modules.Module_ID = #tblModuleDetails.Module_ID','') + '
	INNER JOIN Skills on Modules.Skill_Id = Skills.Skill_Id
	INNER JOIN Programs on Skills.Program_Id = Programs.Program_Id
	INNER JOIN Constants_Module_Types on Modules.Module_Type = Constants_Module_Types.Type_Id
	' + IIF(@fetchUdfDetails = 1, 'LEFT JOIN UDF_Summary on #tblFilteredUserIds.User_Id = UDF_Summary.User_Id','') + '
	' + IIF(@ManagerColumnName is not null, 'LEFT JOIN #tblUserManagerDetails on #tblFilteredUserIds.User_Id = #tblUserManagerDetails.User_Id','') + '
	' + case when @fetchAssesmentDetail = 1 then
	'OUTER APPLY
	(
		select
		COUNT
		(
			DISTINCT
			(
				case when ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%'')) then Module_Activities_Mapping.Activity_Id else null end
			)
		) as AssesmentCount,
		COUNT
		(
			DISTINCT
			(
				case when #tblActivityScoresView.Result = ''Pass'' then Module_Activities_Mapping.Activity_Id else null end
			)
		) as PassCount,
		AVG(UserScorePercentage) as AverageScore
		' 
		+
			case when @fetchAssesmentResult = 1 then
			',case when COUNT(case when ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%'')) then Module_Activities_Mapping.Activity_Id else null end)  < 2 then
				MAX(Result)
			else
				cast(COUNT(case when Result = ''Pass'' then 1 else null end) as varchar(5)) + '' Pass and '' + cast(COUNT(case when Result = ''Fail'' then 1 else null end) as varchar(5)) + '' Fail''
			end'
			else
			',null'
			end
		 + ' as AssesmentResult
		from
		Module_Activities_Mapping 
		INNER JOIN Activities on Module_Activities_Mapping.Activity_Id = Activities.Activity_ID
		LEFT JOIN #tblActivityScoresView  ON Module_Activities_Mapping.Activity_ID = #tblActivityScoresView.activityId AND Module_Audiences.User_ID = #tblActivityScoresView.UserId
		where Module_Id = Modules.Module_Id
		group by Module_Id
	) activityDetail '
	else
	' '
	end
	+ 
	'OUTER APPLY
	(
		select
		MIN(Start_Time) as Started_On,
		MAX(Start_Time) as Latest_Activity_On
		from Module_Activities_Mapping
		INNER JOIN Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id and Module_Audiences.User_Id = Learner_Activity_Analytics.User_ID
		where Module_Id = Modules.Module_Id
	) learnerActivityAnalytics 
	'
	+
	@iltDetailsQuery + @iltActivityDetailsQuery + @batchDetailsQuery
	+
	@moduleAudienceFilter
	+
	' order by [' + ISNULL(@orderBy,'User_Name') + '] '  + ISNULL(@orderByType,'Asc') + IIF(@orderBy <> 'UserDisplayName', ',(First_Name + '' '' + Last_Name) ','') + '
	OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS 
	FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY
)a
'

EXEC(@Query)

insert into #tblFilteredModuleAndUserIds
select distinct * from #tblFilteredModuleAndUserIdsWithDuplicates

IF @fetchAssesmentDetail = 1 and (@orderBy is null or @orderBy not in ('AssesmentCount','PassCount','AverageScore','AssesmentResult'))
BEGIN
	insert into #tblActivityScoresView
	select 
	ActivityId,
	UserId,
	(
		case when UserScorePercentage < - 100 then -100
		when UserScorePercentage > 100 then 100
		else UserScorePercentage
		end
	) as UserScorePercentage,
	Result 
	from ActivityScores_View
	inner join Module_Activities_Mapping on ActivityScores_View.ActivityId = Module_Activities_Mapping.Activity_Id
	inner join #tblFilteredModuleAndUserIds on Module_Activities_Mapping.Module_Id = #tblFilteredModuleAndUserIds.Module_Id and ActivityScores_View.UserId = #tblFilteredModuleAndUserIds.User_Id
END

SET @SelectColumns = REPLACE(@SelectColumns,'Published_On','CAST(SWITCHOFFSET(Published_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME)')
SET @SelectColumns = REPLACE(@SelectColumns,'Started_On','CAST(SWITCHOFFSET(Started_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME)')
SET @SelectColumns = REPLACE(@SelectColumns,'Completed_On','CAST(SWITCHOFFSET(Completed_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME)')
SET @SelectColumns = REPLACE(@SelectColumns,'Batch_Start_Date','CAST(SWITCHOFFSET(Batch_Start_Date,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME)')
SET @SelectColumns = REPLACE(@SelectColumns,'Batch_End_Date','CAST(SWITCHOFFSET(Batch_End_Date,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME)')
SET @SelectColumns = REPLACE(@SelectColumns,'Latest_Activity_On','CAST(SWITCHOFFSET(Latest_Activity_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME)')

SET @Query = N'
SELECT  
' + @SelectColumns + '
FROM #tblFilteredModuleAndUserIds
INNER JOIN Users on #tblFilteredModuleAndUserIds.User_Id = Users.User_Id
inner join Module_Audiences on #tblFilteredModuleAndUserIds.User_Id = Module_Audiences.User_Id  and #tblFilteredModuleAndUserIds.Module_ID = Module_Audiences.Module_Id
INNER JOIN Modules on #tblFilteredModuleAndUserIds.Module_ID = Modules.Module_ID
' + IIF(@fetchModuleSpecificDetails = 1, 'INNER JOIN #tblModuleDetails on #tblFilteredModuleAndUserIds.Module_ID = #tblModuleDetails.Module_ID','') + '
INNER JOIN Skills on Modules.Skill_Id = Skills.Skill_Id
INNER JOIN Programs on Skills.Program_Id = Programs.Program_Id
INNER JOIN Constants_Module_Types on Modules.Module_Type = Constants_Module_Types.Type_Id
' + IIF(@fetchUdfDetails = 1, 'LEFT JOIN UDF_Summary on #tblFilteredModuleAndUserIds.User_Id = UDF_Summary.User_Id','') + '
' + IIF(@ManagerColumnName is not null, 'LEFT JOIN #tblUserManagerDetails on #tblFilteredModuleAndUserIds.User_Id = #tblUserManagerDetails.User_Id','') + '
' + case when @fetchAssesmentDetail = 1 then
'OUTER APPLY
(
	select
	COUNT
	(
		DISTINCT
		(
			case when ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%'')) then Module_Activities_Mapping.Activity_Id else null end
		)
	) as AssesmentCount,
	COUNT
	(
		DISTINCT
		(
			case when #tblActivityScoresView.Result = ''Pass'' then Module_Activities_Mapping.Activity_Id else null end
		)
	) as PassCount,
	AVG(UserScorePercentage) as AverageScore
	' 
	+ 
	case when @fetchAssesmentResult = 1 then
	',case when COUNT(case when ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%'')) then Module_Activities_Mapping.Activity_Id else null end)  < 2 then
		MAX(Result)
	else
		cast(COUNT(case when Result = ''Pass'' then 1 else null end) as varchar(5)) + '' Pass and '' + cast(COUNT(case when Result = ''Fail'' then 1 else null end) as varchar(5)) + '' Fail''
	end'
	else
	',null'
	end
	+
	' as AssesmentResult
	from
	Module_Activities_Mapping 
	INNER JOIN Activities on Module_Activities_Mapping.Activity_Id = Activities.Activity_ID
	LEFT JOIN #tblActivityScoresView  ON Module_Activities_Mapping.Activity_ID = #tblActivityScoresView.activityId AND Module_Audiences.User_ID = #tblActivityScoresView.UserId
	where Module_Id = Modules.Module_Id 
	group by Module_Id
) activityDetail '
else
' '
end
+ 
'OUTER APPLY
(
	select
	MIN(Start_Time) as Started_On,
	MAX(Start_Time) as Latest_Activity_On
	from Module_Activities_Mapping
	INNER JOIN Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id and Module_Audiences.User_Id = Learner_Activity_Analytics.User_ID
	where Module_Id = Modules.Module_Id
) learnerActivityAnalytics 
'





set @OrderByQuery = ' order by [' + ISNULL(@orderBy,'User_Name') + '] ' + ISNULL(@orderByType,'Asc') + IIF(@orderBy <> 'UserDisplayName', ',(First_Name + '' '' + Last_Name) ','') 

EXEC(@Query + @iltDetailsQuery + @iltActivityDetailsQuery + @batchDetailsQuery + @moduleAudienceFilter + @OrderByQuery)


END

GO


CREATE OR ALTER  PROCEDURE GetLoginAnalyticsByUser
@startTime DATETIME,
@endTime DATETIME,
@offset INT,
@fetchCount INT,
@isReport BIT,
@fetchTotalCount BIT,
@orderBy NVARCHAR(300),
@orderByType NVARCHAR(300),
@timezoneOffsetInMins INT,
@adminUserId int,
@managerId int,
@managerTypeId int,
@searchText NVARCHAR(150)
AS

BEGIN

DROP TABLE IF EXISTS #tblUserSessionDetails
DROP TABLE IF EXISTS #tblUserIds
DROP TABLE IF EXISTS #tblFilteredUserIds

DECLARE @UdfSummaryColumnName AS NVARCHAR(MAX)
DECLARE @Query AS NVARCHAR(MAX)
DECLARE @totalCount INT

SET @timezoneOffsetInMins = @timezoneOffsetInMins * -1

SELECT @UdfSummaryColumnName = ISNULL(@UdfSummaryColumnName + ',','')
+ columnName
FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' +  IIF(ISNULL(@isReport,0) = 0, REPLACE(Field_Name,' ','_'),Field_Name) + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames

CREATE TABLE #tblUserSessionDetails
(
	User_Id INT,
	TimeSpent INT,
	Webcount INT,
	Appcount INT,
	LastLoginTime DATETIME
)

CREATE TABLE #tblUserIds
(
	User_Id INT
)
CREATE TABLE #tblFilteredUserIds
(
	User_Id INT
)
insert into #tblFilteredUserIds
exec FilterUserIds null,@managerId,@managerTypeId,null,null,@adminUserId,null,null,null,null,null,null,null,1,@searchText

IF @orderBy is null
	SET @orderBy = 'UserFullName'

IF @orderByType is null
	SET @orderByType = 'asc'

IF @isReport = 1
BEGIN
	SET @fetchCount = null
	SET @orderBy = 'User Name'
	SET @orderByType = 'asc'
	SET @fetchTotalCount = 0
END
IF @fetchTotalCount = 1 and @offset = 0
BEGIN
	SET @totalCount =
	(
		select COUNT(DISTINCT User_Sessions.User_Id) from Users
		inner join User_Sessions on Users.User_Id = User_Sessions.User_Id
		inner join #tblFilteredUserIds on User_Sessions.User_Id = #tblFilteredUserIds.User_Id
		where Login_Time >= @startTime and Logout_Time <= @endTime
	)
END

-- Based on the order by we select the necessary userids and do the whole computation for the selected userIds only. This will avaoid doing all computations for all users.
IF @orderBy not in ('TimeSpent','Webcount','Appcount','LastLoginTime') and  ISNULL(@isReport,0) = 0
BEGIN
	IF @orderBy in ('UserId','UserName','UserFullName','UserStatus')
	BEGIN
		SET @Query = N'
		insert into #tblUserIds
		select userId from
		(
			select
			distinct Users.User_Id as userId,
			User_Name as UserName,
			CONCAT(First_Name,'' '',Last_Name) as UserFullName,
			case when User_Status = 1 then ''Active'' when User_Status = 2 then ''Inactive'' when User_Status = 3 then ''Locked'' else ''Active'' end as UserStatus
			from
			Users
			inner join User_Sessions on Users.User_Id = User_Sessions.User_Id
			inner join #tblFilteredUserIds on User_Sessions.User_Id = #tblFilteredUserIds.User_Id
			where Login_Time >= ''' + cast(@startTime as varchar(100)) + ''' and Logout_Time <= ''' + cast(@endTime as varchar(100)) + '''
			ORDER BY [' + ISNULL(@orderBy,'userFullName') + '] '  + ISNULL(@orderByType,'Asc')  + '
			OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS
			FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY
		)a
		'

		EXEC(@Query)
	END
	ELSE
	BEGIN
		SET @Query = N'
		insert into #tblUserIds
		select User_Id from
		(
			select
			distinct Users.User_Id,
			CONCAT(First_Name,'' '',Last_Name) as UserFullName,
			' + @UdfSummaryColumnName + '
			from
			Users
			inner join User_Sessions on Users.User_Id = User_Sessions.User_Id
			inner join #tblFilteredUserIds on User_Sessions.User_Id = #tblFilteredUserIds.User_Id
			left join UDF_Summary on Users.User_Id = UDF_Summary.User_Id
			where Login_Time >= ''' + cast(@startTime as varchar(100)) + ''' and Logout_Time <= ''' + cast(@endTime as varchar(100)) + '''
			ORDER BY [' + ISNULL(@orderBy,'userFullName') + '] '  + ISNULL(@orderByType,'Asc')  + ',UserFullName
			OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS
			FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY
		)a
		'
		EXEC(@Query)
	END
END
ELSE IF @orderBy in ('TimeSpent','Webcount','Appcount') and  ISNULL(@isReport,0) = 0
BEGIN
	SET @Query = N'
	insert into #tblUserIds
	select User_Id from
	(
		select
		User_Sessions.User_Id,'
		+ IIF(@orderBy = 'TimeSpent','SUM(DATEDIFF(MINUTE,Login_Time,Logout_Time)) as TimeSpent','') +
		+ IIF(@orderBy = 'Webcount','COUNT(case when LOWER(Browser_Details) not like ''%disprzapp%'' then 1 else null end) as Webcount','') +
		+ IIF(@orderBy = 'Appcount','COUNT(case when LOWER(Browser_Details) like ''%disprzapp%'' then 1 else null end) as Appcount','') + '
		from
		User_Sessions
		inner join Users on User_Sessions.User_Id = Users.User_Id
		inner join #tblFilteredUserIds on User_Sessions.User_Id = #tblFilteredUserIds.User_Id
		where Login_Time >= ''' + cast(@startTime as varchar(100)) + ''' and Logout_Time <= ''' + cast(@endTime as varchar(100)) + '''
		group by User_Sessions.User_Id
		ORDER BY [' + ISNULL(@orderBy,'userFullName') + '] '  + ISNULL(@orderByType,'Asc')  + '
		OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS
		FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY
	)a
	'
	EXEC(@Query)
END
ELSE IF @orderBy = 'LastLoginTime'
BEGIN
	SET @Query = N'
	insert into #tblUserIds
	select
	User_Sessions.User_Id
	from
	User_Sessions
	inner join Users on User_Sessions.User_Id = Users.User_Id
	inner join #tblFilteredUserIds on User_Sessions.User_Id = #tblFilteredUserIds.User_Id
	where Login_Time >= ''' + cast(@startTime as varchar(100)) + ''' and Logout_Time <= ''' + cast(@endTime as varchar(100)) + '''
	group by User_Sessions.User_Id
	ORDER BY MAX(Login_Time) '  + ISNULL(@orderByType,'Asc')  + '
	OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS
	FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY
	'
	EXEC(@Query)
END
ELSE
BEGIN
	insert into #tblUserIds
	select Users.User_Id from Users
	inner join #tblFilteredUserIds on Users.User_Id = #tblFilteredUserIds.User_Id
END

insert into #tblUserSessionDetails
select
User_Sessions.User_Id,
SUM(DATEDIFF(MINUTE,Login_Time,Logout_Time)),
COUNT(case when LOWER(Browser_Details) not like '%disprzapp%' then 1 else null end),
COUNT(case when LOWER(Browser_Details) like '%disprzapp%' then 1 else null end),
null
from
User_Sessions
inner join #tblUserIds on User_Sessions.User_Id = #tblUserIds.User_Id
where Login_Time >= @startTime and Logout_Time <= @endTime
group by User_Sessions.User_Id


update #tblUserSessionDetails set LastLoginTime =
(
	select MAX(Login_Time) from User_Sessions where User_Id = #tblUserSessionDetails.User_Id
)


SET @Query = N'
select '
+ IIF(ISNULL(@fetchTotalCount,0) = 1 and @offset = 0, cast(@totalCount as varchar(10)) + ' as TotalCount,','')
+ IIF(ISNULL(@isReport,0) = 0, 'Users.User_Id as userId,','') + '
CONCAT(First_Name,'' '',Last_Name) as ' + IIF(ISNULL(@isReport,0) = 0, 'userFullName','[User Name]') + ',
User_Name as ' + IIF(ISNULL(@isReport,0) = 0, 'userName','[User Id]') + ',
case when User_Status = 1 then ''Active'' when User_Status = 2 then ''Inactive'' when User_Status = 3 then ''Locked'' else ''Active'' end as ' + IIF(ISNULL(@isReport,0) = 0, 'userStatus','[User Status]') + ',
TimeSpent as ' + IIF(ISNULL(@isReport,0) = 0, 'TimeSpent','[Time Spent (in mins)]') + ',
Webcount as ' + IIF(ISNULL(@isReport,0) = 0, 'Webcount','[# Web sign-ins]') + ',
Appcount as ' + IIF(ISNULL(@isReport,0) = 0, 'Appcount','[# App sign-ins]') + ',
CAST(SWITCHOFFSET(LastLoginTime,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME) as ' + IIF(ISNULL(@isReport,0) = 0, 'LastLoginTime','[Recent Login Date]') + ',
' + @UdfSummaryColumnName + '
from
Users
inner join #tblUserSessionDetails on Users.User_Id = #tblUserSessionDetails.User_Id
left join UDF_Summary on Users.User_Id = UDF_Summary.User_Id
ORDER BY [' + ISNULL(@orderBy,'userFullName') + '] '  + ISNULL(@orderByType,'Asc')  + IIF(@orderBy not in ('userFullName','User Name'), ',userFullName ','')  


EXEC(@Query)

END

GO



--Below Procedure is for optimising Quiz analytics by user attributes section
--By Amrit
CREATE OR ALTER       PROCEDURE [dbo].[GetQuizAnalyticsByUser]
	@quizIds NVARCHAR(MAX),
	@isPaginated bit = 0,
	@offSet INT = 0,
	@rowCount INT = 0,
	@fetchParticipantAnswers bit,
	@adminUserId int,
	@isUDFFilterToBeApplied bit = 0,
	@udfFilterJson NVARCHAR(MAX) = null,
	@totalUserCount INT = 0 OUTPUT
AS
BEGIN

--IF OBJECT_ID('tempdb..#tblUserDetails') IS NOT NULL
--    DROP TABLE #tblUserDetails
CREATE TABLE #tblQuizIds
(
	quizId int
);
if (@quizIds IS NOT NULL and LEN(@quizIds) > 0)
BEGIN
	insert into #tblQuizIds
	SELECT value FROM string_split(@quizIds,',');
END

DECLARE @Query AS NVARCHAR(MAX)
DECLARE @FilterQuery AS NVARCHAR(MAX) = ''

DECLARE @ColumnName AS NVARCHAR(MAX)
DECLARE @TableColumns AS NVARCHAR(MAX)


SELECT @ColumnName= ISNULL(@ColumnName + ',','') 
       + QUOTENAME(Field_Name)
FROM (SELECT DISTINCT Field_Name,Field_Id FROM Organisation_Meta_Data_Definitions) AS columnNames;


SELECT @TableColumns= ISNULL(@TableColumns + ',','') 
       + columnName
FROM (SELECT DISTINCT QUOTENAME(Field_Name) + ' VARCHAR(1000)' as columnName,Field_Id FROM Organisation_Meta_Data_Definitions) AS columnNames

CREATE TABLE #tblUserDetails
(
User_Id INT,
First_Name NVARCHAR(200),
Last_Name NVARCHAR(200),
User_Name NVARCHAR(300),
Email NVARCHAR(300),
User_Status INT
)
SET @Query = 'ALTER TABLE #tblUserDetails ADD ' + @TableColumns

EXEC(@Query)


if @isUDFFilterToBeApplied = 1 and @udfFilterJson is not null
BEGIN
CREATE TABLE #tblFilteredUserIds
(
User_Id INT
)
insert into #tblFilteredUserIds
exec FilterUserIds @udfFilterJson,null,null,null,null,@adminUserId,null,null,null,null,null,null,null,null,null
SET @FilterQuery = ' and Users.User_Id in
(
select User_Id from #tblFilteredUserIds
)'
SET @totalUserCount = (select COUNT(DISTINCT Participant_User_Id) from Quiz_Participants
 JOIN #tblQuizIds on Quiz_participants.Quiz_ID = #tblQuizIds.quizId
 JOIN #tblFilteredUserIds on Quiz_Participants.Participant_User_Id = #tblFilteredUserIds.User_Id
where  Participant_Status = 2)
END
ELSE 
BEGIn
SET @totalUserCount = (select COUNT(DISTINCT Participant_User_Id) from Quiz_Participants
JOIN #tblQuizIds on Quiz_participants.Quiz_ID = #tblQuizIds.quizId
where Participant_Status = 2)
END

SET @Query =
N'
insert into #tblUserDetails
select * from
(
select 
Users.User_Id,
First_Name,
Last_Name,
User_Name,
Email,
User_Status,
Organisation_Meta_Data_Definitions.Field_Name as fieldName,
case when lower(Field_Type) = ''string'' then User_Meta_Data.Field_Value else List_Item_Value end as fieldValue
from Users
left join User_Meta_Data on Users.User_Id = User_Meta_Data.User_Id
left join Organisation_Meta_Data_Definitions on User_Meta_Data.Field_Id = Organisation_Meta_Data_Definitions.Field_Id
left join User_Defined_Fields_List_Master on User_Meta_Data.Field_Id = User_Defined_Fields_List_Master.Field_Id and User_Meta_Data.Field_Value = cast(User_Defined_Fields_List_Master.List_Item_Id as nvarchar(300))
where Users.User_Id in
(
select Participant_User_Id from Quiz_Participants
JOIN #tblQuizIds on Quiz_Participants.Quiz_ID = #tblQuizIds.quizId
where Participant_Status = 2
)'+@FilterQuery+'
) as sourcetable
PIVOT 
(
MAX(fieldValue) FOR fieldName in (' + @ColumnName + ')
) as PivotTable
'
+
case when @isPaginated = 1
then
'
order by (ISNULL(First_Name,'''') + '' '' + ISNULL(Last_Name,''''))
OFFSET '+cast(@offSet as varchar(20))+' ROWS 
FETCH NEXT '+cast(@rowCount as varchar(20))+' ROWS ONLY
'
else '' end
+
''

EXEC(@Query)

SET @Query = 
N'
select 
qsv.ActivityId as quizId,
us.user_id as userId,
us.First_Name + us.Last_Name as fullName,
us.First_Name as firstName ,
us.Last_Name as lastName ,
us.user_name as userName,
us.User_Status as userStatus,
us.Email,
qp.Updated_On as completionDate,
qp.Timespent as timeSpent,
qsv.CorrectCount as correctQuestionCount,
qsv.UserScore as score,
qsv.UserScorePercentage as scorePercentage,
qsv.QuestionTotalScore as totalScore,
qsv.Result as status,
qsv.QuestionCount as totalQuestionCount,
JSON_VALUE(mam.Mapping_Meta_Data,''$.contentLanguage'') as contentLanguage,
(
select count(1)+1 from Quiz_Participants_Past_Attempts
JOIN #tblQuizIds on Quiz_Participants_Past_Attempts.Quiz_ID = #tblQuizIds.quizId
where Participant_User_Id = us.user_id
) as attemptCount,'
+
case when @fetchParticipantAnswers = 1
then
'(
select
Question_No as questionNo,
is_Correct as isCorrect, 
JSON_QUERY(Participant_Answer_Data,''$.answers'') as participantAnswerData
from
Quiz_Participant_Answers where Quiz_Id = qsv.ActivityId and Participant_User_Id = qp.Participant_User_Id
FOR JSON PATH
) as quizAnswerDetails,'
else '' end
+
+ @ColumnName + '
from QuizScore_View as qsv
INNER JOIN Module_Activities_Mapping as mam on qsv.ActivityId = mam.Activity_ID
left join Quiz_Participants as qp on qsv.UserId = qp.Participant_User_Id and qsv.ActivityId = qp.Quiz_ID
inner join #tblUserDetails as us on qsv.UserId = us.User_Id
JOIN #tblQuizIds on qsv.ActivityId = #tblQuizIds.quizId
where qp.Participant_Status = 2
'
EXEC(@Query)
END

GO


/****** Object:  StoredProcedure [dbo].[GetScormReportByQuestions]    Script Date: 1/30/2020 2:42:45 PM ******/
DROP PROCEDURE [dbo].[GetScormReportByQuestions]
GO
/****** Object:  StoredProcedure [dbo].[GetScormReportByQuestions]    Script Date: 1/30/2020 2:42:45 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER OFF
GO

CREATE   PROCEDURE [dbo].[GetScormReportByQuestions]
	@activityIds NVARCHAR(MAX)
AS
BEGIN

--IF OBJECT_ID('tempdb..#tblQuestionInteractions') IS NOT NULL
--    DROP TABLE #tblQuestionInteractions

--IF OBJECT_ID('tempdb..#tblQuestionsIds') IS NOT NULL
--    DROP TABLE #tblQuestionsIds

--IF OBJECT_ID('tempdb..#tblCompletedAnalytics') IS NOT NULL
--DROP TABLE #tblCompletedAnalytics


--IF OBJECT_ID('tempdb..#tblNotCompletedAnalytics') IS NOT NULL
--    DROP TABLE #tblNotCompletedAnalytics


CREATE TABLE #tblQuestionInteractions
(
Id INT IDENTITY(1,1),
Analytics_Id INT,
User_Id INT,
Question_Id nvarchar(MAX),
Result nvarchar(50),
Start_Time DATETIME
)

CREATE TABLE #tblActivityIds
(
  Activity_Id INT
);

CREATE TABLE #tblQuestionsIds
(
Question_Id nvarchar(MAX)
)

CREATE TABLE #tblCompletedAnalytics
(
Analytics_Id INT,
User_Id INT,
RowNumber INT
)

CREATE TABLE #tblNotCompletedAnalytics
(
Analytics_Id INT,
RowNumber INT
)

INSERT INTO #tblActivityIds
  SELECT value from string_split(@activityIds,',');

insert into #tblCompletedAnalytics
select 
Analytics_Id,
User_Id,
ROW_NUMBER() OVER (PARTITION BY User_Id ORDER BY Start_Time ASC) AS Row_Number
from Learner_Activity_Analytics 
JOIN #tblActivityIds on Learner_Activity_Analytics.Activity_Id = #tblActivityIds.Activity_Id
where Meta_Data != '' and Meta_Data like '{"cmi%' and ISJSON(Meta_Data) > 0  
and (JSON_VALUE(Meta_Data,'$.cmi.completion_status') in ('completed','passed') or JSON_VALUE(Meta_Data,'$.cmi.success_status') in ('completed','passed'))


insert into #tblNotCompletedAnalytics
select 
Analytics_Id,
ROW_NUMBER() OVER (PARTITION BY User_Id ORDER BY Start_Time DESC) AS Row_Number
from Learner_Activity_Analytics 
JOIN #tblActivityIds on Learner_Activity_Analytics.Activity_Id = #tblActivityIds.Activity_Id
where Meta_Data != '' and Meta_Data like '{"cmi%' and ISJSON(Meta_Data) > 0  
and User_Id not in
(
	select User_Id from #tblCompletedAnalytics
)



insert into #tblQuestionInteractions  

select 
Analytics_Id,
User_Id,
JSON_VALUE(value,'$.id') as id,
JSON_VALUE(value,'$.result') as result,
Start_Time
from Learner_Activity_Analytics 
CROSS APPLY  OPENJSON(Meta_Data,'$.cmi.interactions') 
where Analytics_Id in
(
	select Analytics_Id from #tblCompletedAnalytics where RowNumber = 1
	union 
	select Analytics_Id from #tblNotCompletedAnalytics where RowNumber = 1
) and ISJSON(Meta_Data) > 0   and  ISJSON(value) > 0 and (DB_NAME() ! = 'Skilltron_DelhiveryV2' or JSON_VALUE(value,'$.id') like '%_0_0');

insert into #tblQuestionsIds

select 
distinct Question_Id 
from #tblQuestionInteractions
order by Question_Id


select
'Question ' + cast(ROW_NUMBER() OVER (ORDER BY Question_Id ASC) as varchar(4)) AS Question,
(
	select COUNT(DISTINCT User_Id) from #tblQuestionInteractions where Question_Id = #tblQuestionsIds.Question_Id
) as numberOfUsersAnswered,
(
	select COUNT(DISTINCT User_Id) from
	(
		select 
		User_Id,
		Result,
		ROW_NUMBER() OVER (PARTITION BY Question_Id,Analytics_Id ORDER BY Id ASC) AS Row_Number
		from #tblQuestionInteractions where Question_Id = #tblQuestionsIds.Question_Id
	)a where result = 'correct' and Row_Number = 1
) as numberAnsweredFirst,
(
	select COUNT(DISTINCT User_Id) from
	(
		select 
		User_Id,
		Result,
		ROW_NUMBER() OVER (PARTITION BY Question_Id,Analytics_Id ORDER BY Id ASC) AS Row_Number
		from #tblQuestionInteractions where Question_Id = #tblQuestionsIds.Question_Id
	)a where result = 'correct' and Row_Number > 1 and User_Id in
	(
		select User_Id from
		(
			select 
			User_Id,
			Result,
			ROW_NUMBER() OVER (PARTITION BY Question_Id,Analytics_Id ORDER BY Id ASC) AS Row_Number
			from #tblQuestionInteractions where Question_Id = #tblQuestionsIds.Question_Id
		)a where result <> 'correct' and Row_Number = 1
	)
) as numberAnsweredInSecondOrMore
from
#tblQuestionsIds 
order by Question_Id

END


GO



CREATE OR ALTER     PROCEDURE [dbo].[GetScormReportByUser]
	@activityIds NVARCHAR(MAX),
	@offset INT,
	@fetchCount INT,
	@fieldId INT,
	@fieldValue NVARCHAR(300),
	@userFilter NVARCHAR(300),
	@orderBy NVARCHAR(200),
	@orderByType NVARCHAR(200),
	@isReport BIT,
	@getTotalUserCount BIT,
	@totalUserCount INT OUTPUT
AS
BEGIN

--IF OBJECT_ID('tempdb..#tblUserIds') IS NOT NULL
--    DROP TABLE #tblUserIds

--IF OBJECT_ID('tempdb..#tblFilteredUserIds') IS NOT NULL
--    DROP TABLE #tblFilteredUserIds

--IF OBJECT_ID('tempdb..#tblUserCount') IS NOT NULL
--    DROP TABLE #tblUserCount

--IF OBJECT_ID('tempdb..#tblScormDetails') IS NOT NULL
--    DROP TABLE #tblScormDetails


--IF OBJECT_ID('tempdb..#tblQuestionInteractions') IS NOT NULL
--    DROP TABLE #tblQuestionInteractions

--IF OBJECT_ID('tempdb..#tblCompletedAnalytics') IS NOT NULL
--    DROP TABLE #tblCompletedAnalytics


--IF OBJECT_ID('tempdb..#tblNotCompletedAnalytics') IS NOT NULL
--    DROP TABLE #tblNotCompletedAnalytics

DECLARE @Query AS NVARCHAR(MAX)
DECLARE @TotalCountQuery AS NVARCHAR(MAX)
DECLARE @ColumnName AS NVARCHAR(MAX)

DECLARE @OrderByUsers AS NVARCHAR(MAX)
DECLARE @OrderByResult AS NVARCHAR(MAX)
DECLARE @offsetUsers INT
DECLARE @fetchCountUsers INT


SELECT @ColumnName= ISNULL(@ColumnName + ',','') 
       + QUOTENAME(FieldName)
FROM (SELECT DISTINCT Field_Id as FieldName FROM Organisation_Meta_Data_Definitions) AS columnNames

CREATE TABLE #tblActivityIds
(
  Activity_Id INT
);

CREATE TABLE #tblUserIds
(
	User_Id INT
)

CREATE TABLE #tblUserCount
(
	UserCount INT
)

CREATE TABLE #tblActivityUserIds
(
	User_Id INT,
	Activity_Id INT
)


CREATE TABLE #tblCompletedAnalytics
(
Analytics_Id INT,
User_Id INT,
activityId INT,
RowNumber INT
)

CREATE TABLE #tblNotCompletedAnalytics
(
Analytics_Id INT,
activityId INT,
RowNumber INT
)

CREATE TABLE #tblScormDetails
(
User_Id INT,
activityId INT,
CompletionStatus nvarchar(50),
SuccessStatus nvarchar(50),
RawScore DECIMAL(5,2),
--MinScore DECIMAL(5,2),
MaxScore DECIMAL(5,2),
StartTime DATETIME,
EndTime DATETIME,
contentLanguage nvarchar(50)
)

CREATE TABLE #tblQuestionInteractions
(
User_Id INT,
Activity_Id INT,
Question_Id nvarchar(MAX),
Result nvarchar(50)
)

INSERT INTO #tblActivityIds
  SELECT value from string_split(@activityIds,',');

IF  @isReport = 1 
BEGIN
	SET @offset = null
	SET @fetchCount = null
END



IF @orderBy is not null and @orderBy in ('[quizResult]','[score]')
BEGIN
	SET @OrderByResult = 'cast(left(' + @orderBy + ',charindex(''/'', ' + @orderBy + ')-1 ) as decimal)'
END
ELSE
BEGIN
	SET @OrderByResult = @orderBy
END



IF @fieldId is not null or @orderBy not in ('[userName]','[userDisplayName]','[userStatus]','[startDate]','[endDate]','[quizResult]','[isCompleted]','[score]')
BEGIN
	SET @OrderByUsers = @orderBy
	SET @offsetUsers = @offset
	SET @fetchCountUsers = @fetchCount
	
	CREATE TABLE #tblFilteredUserIds
	(
		User_Id INT
	)

	
	insert into #tblActivityUserIds 

	select 
	distinct Learner_Activity_Analytics.User_Id,
	Learner_Activity_Analytics.ACtivity_Id
	from Learner_Activity_Analytics
	inner join User_Meta_Data on Learner_Activity_Analytics.User_Id = User_Meta_Data.User_Id
	inner join Organisation_Meta_Data_Definitions on User_Meta_Data.Field_Id = Organisation_Meta_Data_Definitions.Field_Id
	inner join #tblActivityIds on Learner_Activity_Analytics.Activity_Id = #tblActivityIds.Activity_Id
	where Meta_Data != '' and Meta_Data like '{"cmi%' and ISJSON(Meta_Data) > 0
	and  (@fieldId  is null or (User_Meta_Data.Field_Id = ISNULL(@fieldId,User_Meta_Data.Field_Id) and 
	(
		@fieldValue is null 
		or 
		Field_Value like case when Field_Type = 'String' then '%' + @fieldValue + '%' else @fieldValue end
	)
	))


	insert into #tblFilteredUserIds
	select User_Id from #tblActivityUserIds





	SET @Query = 
	N'
	select UserId from
	(
		select 
		Users.User_Id as UserId,
		User_Name as userName,
		User_Status as userStatus,
		(ISNULL(First_Name,'') + ISNULL(Last_Name,'')) as userDisplayName,
		Organisation_Meta_Data_Definitions.Field_Id as fieldName,
		case when lower(Field_Type) = ''string'' then User_Meta_Data.Field_Value else List_Item_Value end as fieldValue
		from Users 
		inner join #tblFilteredUserIds on #tblFilteredUserIds.user_Id = Users.User_Id 
		left join User_Meta_Data on Users.User_Id = User_Meta_Data.User_Id
		left join Organisation_Meta_Data_Definitions on User_Meta_Data.Field_Id = Organisation_Meta_Data_Definitions.Field_Id
		left join User_Defined_Fields_List_Master on User_Meta_Data.Field_Id = User_Defined_Fields_List_Master.Field_Id and User_Meta_Data.Field_Value = cast(User_Defined_Fields_List_Master.List_Item_Id as nvarchar(300))
		where 
		(
			' + ISNULL('''' + @userFilter + '''','''null''') + ' = ''null''
			or
			First_Name like ''%' + ISNULL(@userFilter,'') + '%''
			or
			Last_Name like ''%' + ISNULL(@userFilter,'') + '%''
		)
	) as SourceTable
	PIVOT 
	(
		MAX(fieldValue) FOR fieldName in (' + @ColumnName + ')
	) as PivotTable

	order by ' + ISNULL(@OrderByUsers,'userDisplayName') + ' ' + ISNULL(@orderByType,'ASC') + '
	OFFSET ' + ISNULL(cast(@offsetUsers as varchar(20)),'0') + ' ROWS 
	FETCH NEXT ' + ISNULL(cast(@fetchCountUsers as varchar(20)),'2000000000') + ' ROWS ONLY'

	SET @TotalCountQuery = 
	N'
		select 
		COUNT(User_Id)
		from Users 
		inner join #tblFilteredUserIds on #tblFilteredUserIds.user_Id = Users.User_Id 
		where 
		(
			' + ISNULL('''' + @userFilter + '''','''null''') + ' = ''null''
			or
			First_Name like ''%' + ISNULL(@userFilter,'') + '%''
			or
			Last_Name like ''%' + ISNULL(@userFilter,'') + '%''
		)
	'
END
ELSE
BEGIN
	IF @orderBy in ('[userStatus]','[startDate]','[endDate]','[quizResult]','[isCompleted]','[score]')
	BEGIN
		SET @OrderByUsers = '(ISNULL(First_Name,'''') + ISNULL(Last_Name,''''))'
	END
	ELSE
	BEGIN
		IF @orderBy = '[userDisplayName]'
		BEGIN
			SET @OrderByUsers = '(ISNULL(First_Name,'''') + ISNULL(Last_Name,''''))'
		END
		ELSE IF @orderBy = '[userName]'
		BEGIN
			SET @OrderByUsers = '[User_Name]'
		END
		SET @offsetUsers = @offset
		SET @fetchCountUsers = @fetchCount
	END
	
	CREATE TABLE #tblFilteredUserId
	(
		User_Id INT
	)


	insert into #tblActivityUserIds 
	select 
		distinct Learner_Activity_Analytics.User_Id,
		Learner_Activity_Analytics.Activity_Id
		from Learner_Activity_Analytics
		JOIN #tblActivityIds on Learner_Activity_Analytics.Activity_Id = #tblActivityIds.Activity_Id
		where Meta_Data != '' and Meta_Data like '{"cmi%' and ISJSON(Meta_Data) > 0


	insert into #tblFilteredUserId
	select User_Id from #tblActivityUserIds

	SET @Query = 
	N'
	select 
	Users.User_Id as UserId
	from Users 
	inner join #tblFilteredUserId on #tblFilteredUserId.user_Id = Users.User_Id 
	where  
	(
		' + ISNULL('''' + @userFilter + '''','''null''') + ' = ''null''
		or
		First_Name like ''%' + ISNULL(@userFilter,'') + '%''
		or
		Last_Name like ''%' + ISNULL(@userFilter,'') + '%''
	)
	order by ' + ISNULL(@OrderByUsers,'(ISNULL(First_Name,'''') + ISNULL(Last_Name,''''))') + ' ' + ISNULL(@orderByType,'ASC') + '
	OFFSET ' + ISNULL(cast(@offsetUsers as varchar(20)),'0') + ' ROWS 
	FETCH NEXT ' + ISNULL(cast(@fetchCountUsers as varchar(20)),'2000000000') + ' ROWS ONLY'

	SET @TotalCountQuery = 
	N'
	select 
	COUNT(Users.User_Id)
	from Users 
	inner join #tblFilteredUserId on #tblFilteredUserId.user_Id = Users.User_Id 
	where  	 
	(
		' + ISNULL('''' + @userFilter + '''','''null''') + ' = ''null''
		or
		First_Name like ''%' + ISNULL(@userFilter,'') + '%''
		or
		Last_Name like ''%' + ISNULL(@userFilter,'') + '%''
	)
	'

END

insert into #tblUserIds
EXEC(@Query)


IF @getTotalUserCount = 1 
BEGIN

	insert into #tblUserCount
	EXEC(@TotalCountQuery)

	SET @totalUserCount = (select UserCount from #tblUserCount)
END




insert into #tblCompletedAnalytics
select 
Analytics_Id,
User_Id,
Learner_Activity_Analytics.activity_Id,
ROW_NUMBER() OVER (PARTITION BY User_Id,Learner_Activity_Analytics.activity_Id ORDER BY Start_Time ASC) AS Row_Number
from Learner_Activity_Analytics 
JOIN #tblActivityIds on Learner_Activity_Analytics.Activity_Id = #tblActivityIds.Activity_Id
where Meta_Data != '' and Meta_Data like '{"cmi%' and ISJSON(Meta_Data) > 0  
and (JSON_VALUE(Meta_Data,'$.cmi.completion_status') in ('completed','passed') or JSON_VALUE(Meta_Data,'$.cmi.success_status') in ('completed','passed'))
and User_Id in
(
	select User_Id from #tblUserIds
)


insert into #tblNotCompletedAnalytics
select 
Analytics_Id,
Learner_Activity_Analytics.activity_Id,
ROW_NUMBER() OVER (PARTITION BY User_Id,Learner_Activity_Analytics.activity_Id ORDER BY Start_Time DESC) AS Row_Number
from Learner_Activity_Analytics 
JOIN #tblActivityIds on Learner_Activity_Analytics.Activity_Id = #tblActivityIds.Activity_Id
where Meta_Data != '' and Meta_Data like '{"cmi%' and ISJSON(Meta_Data) > 0  
and (JSON_VALUE(Meta_Data,'$.cmi.completion_status') not in ('completed','passed') or JSON_VALUE(Meta_Data,'$.cmi.success_status') not in ('completed','passed'))
and User_Id in
(
	select User_Id from #tblUserIds
)

insert into #tblScormDetails 
select 
Learner_Activity_Analytics.User_Id,
Learner_Activity_Analytics.Activity_Id,
JSON_VALUE(Learner_Activity_Analytics.Meta_Data,'$.cmi.completion_status') as completionstatus,
JSON_VALUE(Learner_Activity_Analytics.Meta_Data,'$.cmi.success_status') as successStatus,
JSON_VALUE(Learner_Activity_Analytics.Meta_Data,'$.cmi.score.raw') as rawScore,
--JSON_VALUE(Meta_Data,'$.cmi.score.min') as minScore,
JSON_VALUE(Learner_Activity_Analytics.Meta_Data,'$.cmi.score.max') as maxScore,
Learner_Activity_Analytics.Start_Time,
Learner_Activity_Analytics.End_Time,
JSON_VALUE(mam.Mapping_Meta_Data,'$.contentLanguage') as contentLanguage
from Learner_Activity_Analytics 
INNER JOIN Module_Activities_Mapping as mam on Learner_Activity_Analytics.Activity_Id = mam.Activity_ID
where Analytics_Id in
(
	select Analytics_Id from #tblCompletedAnalytics where RowNumber = 1
	union 
	select Analytics_Id from #tblNotCompletedAnalytics where RowNumber = 1
) and ISJSON(Learner_Activity_Analytics.Meta_Data) > 0  



insert into #tblQuestionInteractions  

select 
User_Id,
ActivitY_ID,
JSON_VALUE(value,'$.id') as id,
JSON_VALUE(value,'$.result') as result
from Learner_Activity_Analytics 
CROSS APPLY  OPENJSON(Meta_Data,'$.cmi.interactions') 
where Analytics_Id in
(
	select Analytics_Id from #tblCompletedAnalytics where RowNumber = 1
	union 
	select Analytics_Id from #tblNotCompletedAnalytics where RowNumber = 1
) and ISJSON(Meta_Data) > 0   and  ISJSON(value) > 0 and (DB_NAME() ! = 'Skilltron_DelhiveryV2' or JSON_VALUE(value,'$.id') like '%_0_0');


SET @ColumnName = null
SELECT @ColumnName= ISNULL(@ColumnName + ',','') 
       + QUOTENAME(FieldName)
FROM (SELECT DISTINCT case when @isReport = 1 then Field_Name else cast(Field_Id as varchar(10)) end as FieldName FROM Organisation_Meta_Data_Definitions) AS columnNames


SET @Query = 
N'
select * from
(
		select 
		'
		+ case when @isReport = 0
		then
		'Users.User_Id as userId,'
		else
		''
		end
		+
		'User_Name as ' + case when @isReport = 0 then 'userName,' else '[User Id],' end +
		case when @isReport = 0
		then
		'Users.User_Status as userStatus'
		else
		'case when Users.User_Status = 1 then ''Active'' when Users.User_Status = 2 then ''Inactive'' when Users.User_Status = 3 then ''Locked'' else ''Active'' end as [User Status]'
		end
		+ ',
		(ISNULL(First_Name,'''') + '' '' + ISNULL(Last_Name,'''')) as ' + case when @isReport = 0 then 'userDisplayName' else '[User Name]' end + ',
		(
			select MIN(StartTime) from #tblScormDetails 
			where User_Id = Users.User_Id and activityId = #tblActivityUserIds.activity_id
		) as ' + case when @isReport = 0 then 'startDate' else '[Start Date]' end + ',
		(
			select top(1) contentLanguage from #tblScormDetails 
			where User_Id = Users.User_Id  and activityId = #tblActivityUserIds.activity_id
		) as [Language],
		(
			case when exists
			(
				select Completed_On from Learner_Activity_Completion 
				JOIN #tblActivityIds on Learner_Activity_Completion.Activity_Id = #tblActivityIds.Activity_Id
				where User_Id = Users.User_Id and Learner_Activity_Completion.Activity_Id = #tblActivityUserIds.activity_id
			)
			then
			(
				select MAX(Completed_On) from Learner_Activity_Completion 
				JOIN #tblActivityIds on Learner_Activity_Completion.Activity_Id = #tblActivityIds.Activity_Id
				where User_Id = Users.User_Id and Learner_Activity_Completion.Activity_Id = #tblActivityUserIds.activity_id
			)
			else
			(
				select MAX(EndTime) from #tblScormDetails 
				where User_Id = Users.User_Id  and activityId = #tblActivityUserIds.activity_id
			)
			end
		) as ' + case when @isReport = 0 then 'endDate' else '[End Date]' end + ',
		(

			(
				select
				cast(COUNT(distinct Question_Id) as varchar(10))
				from #tblQuestionInteractions where User_Id = Users.User_Id and result = ''correct''  and Activity_Id = #tblActivityUserIds.activity_id
			)
			+ ''/''
			+ 
			(
				select
				cast(COUNT(distinct Question_Id) as varchar(10))
				from #tblQuestionInteractions where User_Id = Users.User_Id  and Activity_Id = #tblActivityUserIds.activity_id
			)
	
		) as ' + case when @isReport = 0 then 'quizResult' else '[Quiz Result]' end + ',
		(
			case when exists
			(
				select User_Id from #tblScormDetails where User_Id = Users.User_Id and 
				(CompletionStatus in(''completed'',''passed'') or SuccessStatus in(''completed'',''passed'')) and activityId = #tblActivityUserIds.activity_id
			)
			then
			cast(1 as bit)
			else
			cast(0 as bit)
			end
		) as ' + case when @isReport = 0 then 'isCompleted' else '[Is Completed]' end + ',
		(
			case when ISNULL
			(
				(
					select top 1 RTRIM(REPLACE(maxScore, ''.00'','' '')) from #tblScormDetails 
					where User_Id = Users.User_Id and activityId = #tblActivityUserIds.activity_id
					order by StartTime desc
				)
			,''0'') > 0 then
				(
					ISNULL
					(
						(
							select top 1 RTRIM(REPLACE(rawScore, ''.00'','' '')) from #tblScormDetails 
							where User_Id = Users.User_Id and activityId = #tblActivityUserIds.activity_id
							order by StartTime desc
						)
					,''0'')
					+ ''/''
					+
					ISNULL
					(
						(
							select top 1 RTRIM(REPLACE(maxScore, ''.00'','' '')) from #tblScormDetails 
							where User_Id = Users.User_Id and activityId = #tblActivityUserIds.activity_id
							order by StartTime desc
						)
					,''0'')
				)
			else
				(
					ISNULL
					(
						(
							select top 1 RTRIM(REPLACE(rawScore, ''.00'','' '')) from #tblScormDetails 
							where User_Id = Users.User_Id and activityId = #tblActivityUserIds.activity_id
							order by StartTime desc
						)
					,''0'')
				)
			end
		) as ' + case when @isReport = 0 then 'score' else '[Score]' end + ',
		' + case when @isReport = 1 then
		'Organisation_Meta_Data_Definitions.Field_Name as fieldName,'
		else
		'Organisation_Meta_Data_Definitions.Field_Id as fieldName,'
		end
		+ 
		'
		case when lower(Field_Type) = ''string'' then User_Meta_Data.Field_Value else List_Item_Value end as fieldValue
		from 
		Users 
		inner join #tblActivityUserIds on #tblActivityUserIds.User_Id =  Users.User_Id
		left join User_Meta_Data on Users.User_Id = User_Meta_Data.User_Id
		left join Organisation_Meta_Data_Definitions on User_Meta_Data.Field_Id = Organisation_Meta_Data_Definitions.Field_Id
		left join User_Defined_Fields_List_Master on User_Meta_Data.Field_Id = User_Defined_Fields_List_Master.Field_Id and User_Meta_Data.Field_Value = cast(User_Defined_Fields_List_Master.List_Item_Id as nvarchar(300))
		
) as SourceTable'

DECLARE @secondaryQuery NVARCHAR(MAX);
SET @secondaryQuery = N' PIVOT 
(
	MAX(fieldValue) FOR fieldName in (' + @ColumnName + ')
) as PivotTable
order by ' + case when @isReport = 0 then 
ISNULL(@OrderByResult,'[userDisplayName]') 
else '[User Name]' end  + ' '  + 
case when @isReport = 0 then ISNULL(@orderByType,'ASC') else 'ASC' end +
+ case when @isReport = 0 and @orderBy in ('[startDate]','[endDate]','[quizResult]','[isCompleted]','[score]')
then
'
OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS 
FETCH NEXT ' + ISNULL(cast(@fetchCount as varchar(20)),'2000000000') + ' ROWS ONLY'
else
''
end

EXEC (@query + @secondaryQuery)



END

GO



/****** Object:  StoredProcedure [dbo].[GetUserDetailsForImport]    Script Date: 12/14/2020 11:50:20 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE OR ALTER PROCEDURE [dbo].[GetUserDetailsForImport]
(
	@userDetailsJson NVARCHAR(MAX),
	@adminUserId INT,
	@moduleId INT,
	@filterModuleUsers BIT
)
AS
BEGIN

CREATE TABLE #tblUserDetails 
(
  userName varchar(max),
  userEmail varchar(max)
);


INSERT INTO #tblUserDetails (userName,userEmail)
 SELECT userName,userEmail from OPENJSON(@userDetailsJson) WITH (
   userName varchar(Max),
   userEmail varchar(max)
 )

 DECLARE @allowedUserIdsForAdminAccessCount INT 

SET @allowedUserIdsForAdminAccessCount = (SELECT COUNT(User_Id) from GetAllowedUserIdsForAdminAccess(@adminUserId));


IF(@filterModuleUsers = 1)
BEGIN
Select distinct u.user_Id,User_Name,First_Name,Last_Name,Email,Profile_Pic,User_Profile_Links
from users u
JOIN #tblUserDetails on user_name = #tblUserDetails.userName 
LEFT JOIN Module_Audiences ma on u.User_Id = ma.User_Id AND @moduleId = ma.Module_ID
where User_Status != 2 AND CHARINDEX('2',User_Contexts) > 0
AND (@allowedUserIdsForAdminAccessCount = 0 OR u.User_Id IN (SELECT User_Id FROM dbo.GetAllowedUserIdsForAdminAccess(@adminUserId))) AND ma.User_Id IS NULL

UNION ALL

Select distinct u.user_Id,User_Name,First_Name,Last_Name,Email,Profile_Pic,User_Profile_Links
from users u
JOIN #tblUserDetails on (#tblUserDetails.userEmail IS NOT NULL AND #tblUserDetails.userEmail != '') AND Email = #tblUserDetails.userEmail
LEFT JOIN Module_Audiences ma on  ma.User_Id = u.User_Id AND @moduleId = ma.Module_ID
where User_Status != 2 AND CHARINDEX('2',User_Contexts) > 0 AND (@allowedUserIdsForAdminAccessCount = 0 OR u.User_Id IN (SELECT User_Id FROM dbo.GetAllowedUserIdsForAdminAccess(@adminUserId))) AND ma.User_Id IS NULL

END


-- Do not join Module audiences if we don't need to filter users
ELSE
BEGIN
Select distinct u.user_Id,User_Name,First_Name,Last_Name,Email,Profile_Pic,User_Profile_Links
from users u
JOIN #tblUserDetails on user_name = #tblUserDetails.userName 
where User_Status != 2 AND CHARINDEX('2',User_Contexts) > 0
AND (@allowedUserIdsForAdminAccessCount = 0 OR u.User_Id IN (SELECT User_Id FROM dbo.GetAllowedUserIdsForAdminAccess(@adminUserId)))

UNION ALL

Select distinct u.user_Id,User_Name,First_Name,Last_Name,Email,Profile_Pic,User_Profile_Links
from users u
JOIN #tblUserDetails on (#tblUserDetails.userEmail IS NOT NULL AND #tblUserDetails.userEmail != '') AND Email = #tblUserDetails.userEmail
where User_Status != 2 AND CHARINDEX('2',User_Contexts) > 0 AND (@allowedUserIdsForAdminAccessCount = 0 OR u.User_Id IN (SELECT User_Id FROM dbo.GetAllowedUserIdsForAdminAccess(@adminUserId)))
END
END
GO


CREATE OR ALTER PROCEDURE [dbo].[MapSkillToUsers]  
 @userIds NVARCHAR(max),  
 @skillId NVARCHAR(max),  
 @userContext INT,  
 @userRoleName nvarchar(200),  
 @isSelfEnrolled BIT,  
 @competencyLevel INT 
AS  
BEGIN   
  
  CREATE TABLE #tblUserIds
  (
	User_Id INT
  );
  
  INSERT INTO #tblUserIds 
	SELECT CAST(value AS INT) FROM string_split(@userIds,',')
  
  CREATE TABLE #tblUserIdsToInsert
  (
	User_Id INT
  );

  INSERT INTO #tblUserIdsToInsert
	SELECT #tblUserIds.User_Id from #tblUserIds
	LEFT JOIN Skill_Users_Mapping on #tblUserIds.User_Id = Skill_Users_Mapping.User_Id AND Skill_Users_Mapping.Skill_ID = @skillId AND Skill_Users_Mapping.User_Context_Id = @userContext
	WHERE Skill_Users_Mapping.User_Id IS NULL


  INSERT INTO Skill_Users_Mapping (Skill_ID,User_Id,User_Context_Id,Is_User_Self_Enrolled,Updated_On,Skill_User_Role_Name,Current_Competency_Level)
    Select @skillId,User_Id,@userContext,@isSelfEnrolled,GETUTCDATE(),@userRoleName,@competencyLevel from #tblUserIdsToInsert
  IF(@userContext = 2) -- 2 - Learner
  BEGIN
	UPDATE Skills set Skill_Learners_Count = (Skill_Learners_Count + (Select count(*) from #tblUserIds)),Updated_On = GETUTCDATE() WHERE Skill_ID = @skillId
  END

  Select * from #tblUserIdsToInsert
END  

GO



/****** Object:  View [dbo].[Modules_View]    Script Date: 1/30/2020 2:44:02 PM ******/
DROP VIEW [dbo].[Modules_View]
GO
/****** Object:  View [dbo].[Modules_View]    Script Date: 1/30/2020 2:44:02 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


CREATE VIEW [dbo].[Modules_View] AS      

SELECT 
  P.Program_Id,    
  P.Program_name,    
  M.Skill_Id,    
  S.Skill_Name,    
  M.Module_Id,    
  M.Module_Name,    
  Module_Description,    
  MT.Type_Name Module_Type,  
  M.Search_Keywords,
  M.Search_Priority,
  CASE
  when M.Module_Type=3  THEN     
	   (SELECT  Partner_Name FROM MOOC_PARTNERS     
	   WHERE Partner_Id in (SELECT Partner_Id from MOOC_Course_Catalog    
	   where MOOC_Course_ID = M.Module_LessonId))      
  WHEN M.Module_Type=1 and ltrim(rtrim(isnull(M.Module_Metadata, ''))) != '' THEN     
   isnull((Select Partner_Name from MOOC_Partners where Partner_Id = JSON_VALUE(M.Module_Metadata,'$.moduleCourseType')), isnull(MT.pluralForm, MT.type_name))
  ELSE isnull(MT.pluralForm, MT.type_name)
  END AS Partner_Name,
  CASE
  WHEN  ISJSON(Module_Metadata) = 1 THEN
	CASE 
	WHEN JSON_VALUE(Module_Metadata, '$.targetAudienceFor') = 2 THEN
		null
	ELSE
		U.UDF_Associations
	END
  ELSE
	U.UDF_Associations
  END AS UDF_Associations,
  CASE
  WHEN  ISJSON(Module_Metadata) = 1 THEN
	CASE 
	WHEN JSON_VALUE(Module_Metadata, '$.targetAudienceFor') = 2 THEN
		null
	ELSE
		MF.UDF_Fields_With_Restriction
	END
  ELSE MF.UDF_Fields_With_Restriction
  END AS UDF_Fields_With_Restriction,
  MTAG.Module_Tags,
  MTAG.Primary_Module_Tags,
  MTAG.Secondary_Module_Tags,
  CASE
  --A Module is searchable provided
  --1. It is a published classroom module and Allow_Self_Enrollment is True and the classroom is self enrollable
  --	For a classroom to be self enrollable there should be a batch record in Module_Batches which
  --	should either be a nomination batch with future registrationClosingDate and having infinite waitlist or waitlistCapacity > current waitlistedUsersCount
  --	or for normal batch both batchEndDate and registrationClosingDate should be future date
  --	and either enrollment type is "always waitlist" having infinite waitlist or waitlistCapacity > current waitlistedUsersCount
  --	or if enrollment type is "enroll if capacity available" having infinite capacity or capacity > confirmed participant count
  --2. It is either a Live Module or published non-classroom Module having Allow_Self_Enrollment set to true
  WHEN M.Module_Type = 4 and M.Module_State in (2,4) and M.Allow_Self_Enrollment = 1 and 
	EXISTS (
		Select distinct moduleId from (
			Select Module_Id as moduleId,
			Batch_Id as batchId,
			Batch_MetaData as batchMeta,
			CASE
			WHEN JSON_VALUE(Batch_MetaData,'$.registrationClosingDate') IS NOT NULL AND JSON_VALUE(Batch_MetaData,'$.registrationClosingDate') != ''
			THEN
			JSON_VALUE(Batch_MetaData,'$.registrationClosingDate')
			ELSE NULL END as registrationClosingDate,
			JSON_VALUE(Batch_MetaData,'$.allowedEnrollmentType') as allowedEnrollmentType,
			CAST(JSON_VALUE(Batch_MetaData,'$.allowWaitList') AS BIT) as allowWaitList,
			JSON_VALUE(Batch_MetaData,'$.capacity') AS capacity,
			JSON_VALUE(Batch_MetaData,'$.waitlistCapacity') AS waitlistCapacity,
			CAST(JSON_VALUE(Batch_MetaData,'$.isNominationBatch') AS BIT) AS isNominationBatch,
			Batch_End_Date as batchEndDate,
			ISNULL(waitlistedUsersCount, 0) waitlistedUsersCount,
			ISNULL(confirmedUsersCount, 0) confirmedUsersCount
			from Module_Batches 
			left join (
				Select Batch_Id as Classroom_Batch_Id, 
					SUM(
						CASE 
						WHEN Batch_user_status = 2 THEN 1
						ELSE 0
						END
					) as waitlistedUsersCount,
					SUM(
						CASE 
						WHEN Batch_user_status = 1 THEN 1
						ELSE 0
						END 
					) as confirmedUsersCount
				From Classroom_Module_Users
				Where Batch_user_status in (1, 2)
				Group By Batch_Id
			) as b on b.Classroom_Batch_Id = Batch_Id
			where Module_Id = M.Module_ID
			AND Batch_Status != 3
			AND Batch_MetaData IS NOT NULL 
			AND LEN(Batch_MetaData) > 0 
			AND ISJSON(Batch_MetaData) > 0
		  ) as module_batches
		  where 
		  (
				-- Nomination Batches--
			  (
				 isNominationBatch = 1
				 AND
				 ISNULL(registrationClosingDate, cast(0 as datetime)) > GETUTCDATE()
				 AND
				 (ISNULL(waitlistCapacity, 0) = 0 OR waitlistCapacity > waitlistedUsersCount)
			  )
			  OR
			  -- Normal Batches --
			  (
				  ISNULL(registrationClosingDate, cast(0 as datetime)) > GETUTCDATE()
				  AND 
				  ISNULL(batchEndDate, cast(0 as datetime)) > GETUTCDATE()
				  AND 
				  (
					 (
						  allowedEnrollmentType = 0
						  AND
						  (
							allowWaitList = 1
							AND 
							(
								(ISNULL(capacity, 0) = 0 OR capacity > confirmedUsersCount)
								OR
								(ISNULL(waitlistCapacity, 0) = 0 OR waitlistCapacity > waitlistedUsersCount)
							)
						  )	
						  OR
						  (
							allowWaitList = 0
							AND 
							(ISNULL(capacity, 0) = 0 OR capacity > confirmedUsersCount)
						  )
					)
					OR
					(
							allowedEnrollmentType = 1
							AND
							(ISNULL(waitlistCapacity, 0) = 0 OR waitlistCapacity > waitlistedUsersCount)
					)
				)
			)
		)
	) THEN
	1
  WHEN ( M.Module_Type = 2 or (M.Module_State in (2,4) AND M.Module_Type != 4)) and M.Allow_Self_Enrollment = 1 THEN
	1
  ELSE 0
  END AS Is_Learner_Searchable,
  CASE 
  WHEN M.Module_Type = 2 AND 
	   (M.Module_Metadata IS NOT NULL AND LEN(M.Module_Metadata) > 0) AND ISJSON(M.Module_Metadata) > 0  AND ISNULL(JSON_VALUE(M.Module_Metadata,'$.scheduledDate'), '') != ''
  THEN 1
  ELSE 
	CASE 
	WHEN M.Module_State in (2,4) THEN 
	1
	ELSE 0
	END
  END 	AS Is_Trainer_Searchable,		
  (
	select concat('[', string_agg(module_dates, ','), ']') from (
		select distinct  
			CASE
			WHEN Batch_Start_date is null and Batch_End_Date is not null THEN
				concat('"',FORMAT(Batch_End_date, 'yyyyMM'),'"')
			WHEN Batch_Start_date is not null and Batch_End_Date is null THEN
				concat('"',FORMAT(Batch_Start_date, 'yyyyMM'),'"')
			WHEN Batch_Start_date is null and Batch_End_Date is null THEN
				null
			WHEN FORMAT(Batch_Start_date, 'yyyyMM') = FORMAT(Batch_End_date, 'yyyyMM') THEN
				concat('"',FORMAT(Batch_Start_date, 'yyyyMM'),'"')
			ELSE
				concat('"',FORMAT(Batch_Start_date, 'yyyyMM') ,'"')
			END as Module_Dates,
			Module_Id
		from module_batches
		where module_id = M.module_id
	) MD group by module_id
  ) Module_Dates,
  M.Updated_On,
  CASE
  WHEN B.Batch_Count is null AND M.Module_Type = 4 THEN
	datefromparts(1970, 1, 1)
  WHEN B.Batch_End_Date_Count != B.Batch_Count AND M.Module_Type = 4 THEN
	null
  ELSE
	B.Batch_End_Date
  END AS Batch_End_Date,
  M.Module_Author,
  isnull(ma.Self_Enrollment_Count, 0) Self_Enrollment_Count,
  ma.Enrolled_User_Ids,
  CASE
  -- other than MOOC courses all will have multi lingual activities
  WHEN M.Module_Type != 3 THEN
	(
		select concat('[', ISNULL(string_agg(concat('"',ISNULL(ActivityLanguages.language_code, 'en'),'"'), ','), '"en"'), ']') from
		(
			select distinct JSON_VALUE(mapping_meta_data, '$.contentLanguage') language_code from Module_Activities_Mapping 
			where module_id = M.Module_ID
		) as ActivityLanguages
	)
  WHEN ltrim(rtrim(isnull(M.Module_Metadata, ''))) != '' AND ISJSON(ltrim(rtrim(isnull(M.Module_Metadata, '')))) = 1 THEN
	concat('["', isnull(JSON_VALUE(M.Module_Metadata, '$.language'), 'en'), '"]')
  ELSE
	'["en"]'
  END AS Languages,

  CASE 
  WHEN m.Module_Type = 1 or m.Module_Type = 3 THEN 
	cast(NULLIF(Module_Est_Time,0) as float)
  WHEN m.Module_Type = 4 THEN 
	cast(B.Estimated_Duration as float)
  WHEN m.Module_Type = 2 and Module_Metadata is not null and Module_Metadata <> '''' and ISJSON(Module_Metadata) > 0 THEN 
	cast(NULLIF(cast(COALESCE(JSON_VALUE(Module_Metadata,'$.actualSessionDuration'), JSON_VALUE(Module_Metadata,'$.sessionDuration')) as decimal(18,2)),0) as float)
  ELSE 
	null 
  END as Estimated_Duration


FROM Modules M
inner join Skills S on S.Skill_ID = m.Skill_Id
inner join Programs p on S.Program_Id = P.Program_Id
left join (
	select module_id,
	concat('[', string_agg(CONCAT('"',field_id,':', list_item_id,'"'), ','), ']') UDF_Associations
	from Module_User_Defined_Field_Associations
	group by module_id
) U on M.Module_ID = U.Module_Id 
LEFT JOIN (
	select module_id, concat('[', string_agg(concat('"',field_id,'"'), ','), ']') UDF_Fields_With_Restriction from 
	(
		select distinct field_id, module_id from Module_User_Defined_Field_Associations
	) Module_Field_With_Restriction
	group by module_id
) MF on M.Module_Id = MF.Module_id
LEFT JOIN (
	select	module_id, 
			concat('[', string_agg(CONCAT('"', MT.Tag_Id,'"'), ','), ']') Module_Tags,
			concat('[', string_agg(IIF(MT.Is_Primary = 1, CONCAT('"', MT.Tag_Name,'"'), null), ','), ']') Primary_Module_Tags,
			concat('[', string_agg(IIF(MT.Is_Primary = 1, null, CONCAT('"', MT.Tag_Name,'"')), ','), ']') Secondary_Module_Tags
	from Module_Tag_Mapping MTM
	join Module_Tags MT on MT.Tag_Id = MTM.Tag_id
	group by module_id
) MTAG on M.Module_Id = MTAG.Module_Id
LEFT JOIN (
	select modules.Module_Id, 
		max(batch_end_date) Batch_End_Date, 
		count(*) batch_count,
		count(batch_end_date) batch_end_date_count,
		(sum(NULLIF(dbo.GetEstimatedDurationForClassroom(modules.Module_Id, batch_id, tzone.[value],cast(fdhrs.[value] as varchar(10))),0)) / count(1)) Estimated_Duration
	from module_batches, modules 
	left join (
		select setting_value [value] from Application_Settings where Setting_Id = 13
	) tzone on 1 = 1
	left join (
		select cast(JSON_Value(Setting_Value,'$.classroomModuleConfig.fullDayHours') as DECIMAL) [value] from Application_Settings where Setting_Id = 44 and Setting_Value is not null and Setting_Value <> '' and ISJSON(Setting_Value) > 0
	) as fdhrs on 1 = 1
	where module_batches.module_id = modules.module_id
	and module_type = 4
	group by modules.Module_Id
) B on M.Module_Id = B.Module_Id
inner join (
	select en_terminology.*, MT.* from (
		select Type_Id, Type_Name,
		CASE
			WHEN TYPE_ID = 1 THEN
				'term_selfpaced_module'
			WHEN TYPE_ID = 2 THEN
				'term_live_module'
			WHEN TYPE_ID = 3 THEN
				'term_mooc_module'
			WHEN TYPE_ID = 4 THEN
				'term_classroom_module'
			END as item_identifier
		from constants_module_types ) MT
	left join (
		select en_terminology.* from Organization_Information O
		cross apply
		openjson(O.terminology_information) as terminologies
		cross apply 
		openjson(terminologies.[value]) 
		with (
			itemIdentifier nvarchar(200),
			itemName nvarchar(200),
			pluralForm nvarchar(200)
		) as en_terminology
		where [key] = 'en'
	) as en_terminology on MT.item_identifier = en_terminology.itemIdentifier
) MT on M.Module_Type = Mt.Type_Id
left join (
	select sum(
			 case 
			 when Enrollment_Type = 2 then
				1
			 else 0 end
			) Self_Enrollment_Count, 
		   Module_Id,
		   -- casting has to be done if not then 
		   -- EntityFramework takes the maximum length of column values
		   -- instead of taking varchar(MAX)
		   concat('[', string_agg(concat('"', cast(User_Id as nvarchar(max)), '"'), ','), ']') Enrolled_User_Ids,
		   max(Audience_Metadata) Audience_Metadata
	from Module_Audiences
	group by Module_ID
) ma on m.Module_ID = ma.Module_ID
GO



CREATE OR ALTER   PROCEDURE [dbo].[RecomputeSelfPacedModuleProgressWithCompletion]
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

  DECLARE @TotalActivitiesCount INT = 0;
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
		Completed_Mandatory_Activities_Count INT
	)
	INSERT INTO @UserActivitiesCompletionMetrics
	SELECT DISTINCT MA.User_ID,
		   ISNULL(ACT_ACCESS_DATA.Accessed_Activities_Count, 0),
		   ISNULL(ACT_ACCESS_DATA.Activities_Total_Time_Spent_Mins, 0),
		   ACT_COMP_DATA.Recent_Activity_Completed_On,
		   ISNULL(ACT_COMP_DATA.Completed_Activities_Count, 0),
		   ISNULL(ACT_COMP_DATA.Completed_Mandatory_Activities_Count, 0)
	FROM   Module_Audiences MA
	LEFT OUTER JOIN (
	  	  SELECT      COMP.User_Id, 
	              	  MAX(COMP.Completed_On) AS Recent_Activity_Completed_On,
				  	  COUNT(COMP.Activity_Id) AS Completed_Activities_Count,
				  	  SUM (CASE WHEN IDS.Is_Mandatory = 1 THEN 1 ELSE 0 END) AS Completed_Mandatory_Activities_Count
	  	  FROM        Learner_Activity_Completion COMP
	  	  INNER JOIN  @tblModuleActivityIds IDS ON IDS.Activity_Id = COMP.Activity_Id
	  	  WHERE       COMP.Is_Complete = 1
		  AND         (@UserId IS NULL OR COMP.User_Id = @UserId)
	  	  GROUP BY    COMP.User_Id
	) ACT_COMP_DATA ON MA.User_Id = ACT_COMP_DATA.User_id
	LEFT OUTER JOIN (
	  	  SELECT      ANALS.User_Id, 
				  	  COUNT (DISTINCT ANALS.Activity_Id) AS Accessed_Activities_Count,
					  CASE WHEN (SUM(DATEDIFF(MINUTE, Start_Time, End_Time)) = 0)
					  THEN 1 ELSE SUM(DATEDIFF(MINUTE, Start_Time, End_Time)) END AS Activities_Total_Time_Spent_Mins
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
					WHEN ACT.Completed_Activities_Count > 0 THEN 
						CASE WHEN @MandatoryActivitiesCount <= ACT.Completed_Mandatory_Activities_Count
					THEN
					100
					ELSE
						100 * (CAST (ACT.Completed_Activities_Count AS decimal(18,2)) / @TotalActivitiesCount)
					END
					WHEN ACT.Accessed_Activities_Count > 0 THEN -- Each accessed activity gets 50% completion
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
	  	   Updated_On = GETUTCDATE()
	FROM   Module_Audiences
	INNER JOIN @UserActivitiesCompletionMetrics ACT ON ACT.User_ID = Module_Audiences.User_Id
	WHERE  Module_Audiences.Module_Id = @ModuleId
	AND    (@UserId IS NULL OR Module_Audiences.User_Id = @UserId);

	-- Update Completed_On based on Is_Complete, in Module_Audiences
	UPDATE Module_Audiences
	SET    Module_Audiences.Completed_On = (
				CASE 
					WHEN Is_Complete = 1 THEN ACT.Recent_Activity_Completed_On
					ELSE NULL
				END
	  	   )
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




CREATE OR ALTER PROCEDURE UpdateSameGroupActivitySettings
	@groupId VARCHAR(100),
	@isMandatory BIT,
	@estimatedDuration INT,
	@activityType INT,
	@isDownloadable BIT = 0,
	@activityMeta VARCHAR(MAX) = '',
	@isRevealed BIT = 0
AS
BEGIN

   -- Assignment Activity settings not included here, since the language option is not done yet --

   UPDATE Activities SET Is_Mandatory = @isMandatory, Estimated_Duration = @estimatedDuration,
   Updated_On = GETUTCDATE() WHERE Activity_ID IN 
   (SELECT Activity_ID from Module_Activities_Mapping where JSON_VALUE(Mapping_Meta_data,'$.groupId') = @groupId)

   IF(@activityType = 1 OR @activityType = 8 OR @activityType = 9)
   BEGIN 
     UPDATE Document_Activity_Details SET Is_Downloadable = @isDownloadable,Updated_On = GETUTCDATE()
	 WHERE Activity_ID IN (SELECT Activity_ID from Module_Activities_Mapping where JSON_VALUE(Mapping_Meta_data,'$.groupId') = @groupId)
   END
   IF(@activityType = 3)
   BEGIN
   UPDATE Activities SET Activity_Meta_Information = @activityMeta, Updated_On = GETUTCDATE() WHERE Activity_ID IN 
   (SELECT Activity_ID from Module_Activities_Mapping where JSON_VALUE(Mapping_Meta_data,'$.groupId') = @groupId)

   UPDATE Quizzes SET Is_Revealed = @isRevealed, Updated_On = GETUTCDATE()
	 WHERE Quiz_ID IN (SELECT Activity_ID from Module_Activities_Mapping where JSON_VALUE(Mapping_Meta_data,'$.groupId') = @groupId)
   END
END
GO



SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER VIEW [dbo].[QuizScore_Attempts_View] AS      
-- This view is simlar to QuizScore_View, also including scores of past attempts.
WITH ctePassCriteriaForActivity AS
(
	SELECT Activity_Id,
	passCriteria
	FROM Activities
	CROSS APPLY OPENJSON(Activity_Meta_Information, '$' ) 
	WITH (passCriteria int '$.passCriteria')
	WHERE Activity_Type_Id = 3 and Activity_Meta_Information != ''
),
cteQuizPointsForDifficultyLevel AS
(
	SELECT Activity_Id,
	difficultyLevelId,
	positivePoints,
	negativePoints
	FROM Activities
	CROSS APPLY OPENJSON(Activity_Meta_Information, '$.markingScheme' )
	WITH (difficultyLevelId int '$.difficultyLevelId',positivePoints decimal '$.positivePoints',negativePoints decimal '$.negativePoints')
	WHERE Activity_Type_Id = 3 and Activity_Meta_Information != ''
),
cteQuestionScore AS
(
	SELECT Activity_Id,
	(select positivePoints from cteQuizPointsForDifficultyLevel where cteQuizPointsForDifficultyLevel.Activity_Id = Activities.Activity_Id
	and difficultyLevelId = Quiz_Question_Objects.Difficulty_Level) as Score
	FROM Activities
	INNER JOIN Quiz_Question_Objects on Activities.Activity_Id = Quiz_Question_Objects.Quiz_Id
	WHERE Activity_Type_Id = 3 and Activity_Meta_Information != ''
),
cteAggregateScore AS
(
	select Activity_Id,SUM(score) as score from cteQuestionScore group by Activity_Id
),
cteQuizDetails AS 
(
	SELECT 
	Activities.Activity_Id,
	Participant_User_Id as User_Id,
	x.Question_No,
	positivePoints as QuestionScore,
	CASE WHEN Is_Correct = 1
	THEN 
	positivePoints
	ELSE
	negativePoints
	END as score,
	Is_Correct,
	Attempt_Number as Attempt_Number

	FROM Activities  
	INNER JOIN Quiz_Question_Objects ON Activities.Activity_ID = Quiz_Question_Objects.Quiz_Id
	INNER JOIN (
		SELECT Quiz_Id,Question_No,Participant_User_Id,Is_Correct,0 as Attempt_Number from Quiz_Participant_Answers
		UNION
		SELECT Quiz_Id,Question_No,Participant_User_Id,Is_Correct,Attempt_Number from Quiz_Participant_Answers_Past_Attempts
	)as x ON Activities.Activity_ID = x.Quiz_Id and Quiz_Question_Objects.Question_No = x.Question_No 
	INNER JOIN cteQuizPointsForDifficultyLevel ON cteQuizPointsForDifficultyLevel.Activity_Id = Activities.Activity_Id and difficultyLevelId = Quiz_Question_Objects.Difficulty_Level
	WHERE Activities.Activity_Type_ID = 3
)
SELECT Activity_Id  as ActivityId,
User_Id as UserId,
SUM(Score) as UserScore,
SUM(QuestionScore) as QuestionTotalScore,
CASE WHEN SUM(QuestionScore) > 0
THEN
	SUM(Score)/SUM(QuestionScore)*100 
ELSE
	SUM(Score)
END AS UserScorePercentage,
CASE WHEN SUM(QuestionScore) > 0
THEN
(
	CASE WHEN (SUM(Score)/SUM(QuestionScore)*100) >=
	(
		select passCriteria from ctePassCriteriaForActivity where Activity_Id = cteQuizDetails.Activity_Id
	)
	THEN 'Pass' ELSE 'Fail' END 
)
ELSE
	'Pass'
END
as Result,
SUM(cast(Is_Correct as int)) as CorrectCount,
(
	select Count(Question_No) from Quiz_Question_Objects where Quiz_Id = cteQuizDetails.Activity_Id
) as QuestionCount,
Attempt_Number as AttemptNumber
FROM
cteQuizDetails 
group by Activity_Id,User_Id,Attempt_Number




GO



CREATE OR ALTER  VIEW [dbo].[Numbers_View]
AS
with CTE as  
(  
 select 1 Number  
 union all  
 select Number +1 from CTE where Number<100  
)  
  
select *from CTE
GO


CREATE OR ALTER         PROCEDURE [dbo].[GetDetailedQuizAnalyticsByUser]
	@quizIds NVARCHAR(MAX),
	@isPaginated bit = 0,
	@offSet INT = 0,
	@rowCount INT = 0,
	@fetchParticipantAnswers bit,
	@adminUserId int,
	@isUDFFilterToBeApplied bit = 0,
	@udfFilterJson NVARCHAR(MAX) = null,
	@totalUserCount INT = 0 OUTPUT
AS
BEGIN

--IF OBJECT_ID('tempdb..#tblUserDetails') IS NOT NULL
--    DROP TABLE #tblUserDetails

CREATE TABLE #tblQuizIds
(
	quizId int
);
if (@quizIds IS NOT NULL and LEN(@quizIds) > 0)
BEGIN
	insert into #tblQuizIds
	SELECT value FROM string_split(@quizIds,',');
END

DECLARE @Query AS NVARCHAR(MAX)
DECLARE @FilterQuery AS NVARCHAR(MAX) = ''

DECLARE @ColumnName AS NVARCHAR(MAX)
DECLARE @TableColumns AS NVARCHAR(MAX)


SELECT @ColumnName= ISNULL(@ColumnName + ',','') 
       + QUOTENAME(Field_Name)
FROM (SELECT DISTINCT Field_Name,Field_Id FROM Organisation_Meta_Data_Definitions) AS columnNames;


SELECT @TableColumns= ISNULL(@TableColumns + ',','') 
       + columnName
FROM (SELECT DISTINCT QUOTENAME(Field_Name) + ' VARCHAR(1000)' as columnName,Field_Id FROM Organisation_Meta_Data_Definitions) AS columnNames

CREATE TABLE #tblUserDetails
(
User_Id INT,
First_Name NVARCHAR(200),
Last_Name NVARCHAR(200),
User_Name NVARCHAR(300),
Email NVARCHAR(300),
User_Status INT
)
SET @Query = 'ALTER TABLE #tblUserDetails ADD ' + @TableColumns

EXEC(@Query)


if @isUDFFilterToBeApplied = 1 and @udfFilterJson is not null
BEGIN
CREATE TABLE #tblFilteredUserIds
(
User_Id INT
)
insert into #tblFilteredUserIds
exec FilterUserIds @udfFilterJson,null,null,null,null,@adminUserId,null,null,null,null,null,null,null,null
SET @FilterQuery = ' and Users.User_Id in
(
select User_Id from #tblFilteredUserIds
)'
SET @totalUserCount = (select COUNT(Participant_User_Id) from Quiz_Participants 
JOIN #tblQuizIds on Quiz_participants.Quiz_ID = #tblQuizIds.quizId
JOIN #tblFilteredUserIds on Quiz_Participants.Participant_User_Id = #tblFilteredUserIds.User_Id
where Participant_Status = 2)
END
ELSE 
BEGIn
SET @totalUserCount = (select COUNT(DISTINCT Participant_User_Id) from Quiz_Participants
JOIN #tblQuizIds on Quiz_participants.Quiz_ID = #tblQuizIds.quizId
where Participant_Status = 2)
END

SET @Query =
N'
insert into #tblUserDetails
select * from
(
select 
Users.User_Id,
First_Name,
Last_Name,
User_Name,
Email,
User_Status,
Organisation_Meta_Data_Definitions.Field_Name as fieldName,
case when lower(Field_Type) = ''string'' then User_Meta_Data.Field_Value else List_Item_Value end as fieldValue
from Users
left join User_Meta_Data on Users.User_Id = User_Meta_Data.User_Id
left join Organisation_Meta_Data_Definitions on User_Meta_Data.Field_Id = Organisation_Meta_Data_Definitions.Field_Id
left join User_Defined_Fields_List_Master on User_Meta_Data.Field_Id = User_Defined_Fields_List_Master.Field_Id and User_Meta_Data.Field_Value = cast(User_Defined_Fields_List_Master.List_Item_Id as nvarchar(300))
where Users.User_Id in
(
select Participant_User_Id from Quiz_Participants 
JOIN #tblQuizIds on Quiz_Participants.Quiz_ID = #tblQuizIds.quizId
)'+@FilterQuery+'
) as sourcetable
PIVOT 
(
MAX(fieldValue) FOR fieldName in (' + @ColumnName + ')
) as PivotTable
'
+
case when @isPaginated = 1
then
'
order by (ISNULL(First_Name,'''') + '' '' + ISNULL(Last_Name,''''))
OFFSET '+cast(@offSet as varchar(20))+' ROWS 
FETCH NEXT '+cast(@rowCount as varchar(20))+' ROWS ONLY
'
else '' end
+
''
EXEC(@Query)

SET @Query = 
N'
select 
us.user_id as userId,
us.First_Name + us.Last_Name as fullName,
us.First_Name as firstName ,
us.Last_Name as lastName ,
us.user_name as userName,
us.User_Status as userStatus,
us.Email,
qp.Updated_On as completionDate,
qp.Timespent as timeSpent,
qsv.CorrectCount as correctQuestionCount,
qsv.UserScore as score,
qsv.UserScorePercentage as scorePercentage,
qsv.QuestionTotalScore as totalScore,
qsv.Result as status,
qsv.QuestionCount as totalQuestionCount,
JSON_VALUE(mam.Mapping_Meta_Data,''$.contentLanguage'') as contentLanguage,
CASE WHEN qsv.AttemptNumber = 0
THEN
(
select top 1 Number from 
Numbers_View
left join Quiz_Participants_Past_Attempts on Number = Quiz_Participants_Past_Attempts.Attempt_Number and quiz_id = #tblQuizIds.quizId  and Participant_User_Id = us.user_id 
where Attempt_Number is null 
) ELSE
qsv.AttemptNumber
END as attemptCount,'
+
case when @fetchParticipantAnswers = 1
then
'(
select
Question_No as questionNo,
is_Correct as isCorrect, 
JSON_QUERY(Participant_Answer_Data,''$.answers'') as participantAnswerData
from
Quiz_Participant_Answers where Quiz_Id = qsv.ActivityId and Participant_User_Id = qp.Participant_User_Id
FOR JSON PATH
) as quizAnswerDetails,'
else '' end
+
+ @ColumnName + '
from QuizScore_Attempts_View as qsv
INNER JOIN Module_Activities_Mapping as mam on qsv.ActivityId = mam.Activity_ID
left join 
(
	select Participant_User_Id,Quiz_ID,Updated_On,Timespent,Participant_Status,0 as Attempt_Number from Quiz_Participants
	UNION
	select Participant_User_Id,Quiz_ID,Updated_On,Timespent,Participant_Status,Attempt_Number from Quiz_Participants_Past_Attempts
) as qp on qsv.UserId = qp.Participant_User_Id and qsv.ActivityId = qp.Quiz_ID and qsv.AttemptNumber = qp.Attempt_Number
inner join #tblUserDetails as us on qsv.UserId = us.User_Id
JOIN #tblQuizIds on qsv.ActivityId = #tblQuizIds.quizId
where qp.Participant_Status = 2 order by us.user_name,attemptCount
'
EXEC(@Query)
END

GO