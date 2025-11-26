

UPDATE Application_Settings
SET Setting_Value = JSON_MODIFY(Setting_Value,'$.clientDefaults.isAdditionalEvaluatorsAllowedOnAssignment', CAST(0 AS BIT)) 
WHERE Setting_Id = 42
GO
---- End of Script 1


/****** Object:  Table [dbo].[Assignment_Participants_Past_Attempts_DELETED]    Script Date: 08-08-2022 17:00:03 ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO
IF OBJECT_ID ('Assignment_Participants_Past_Attempts_DELETED', 'U') IS NULL
BEGIN
	CREATE TABLE [dbo].[Assignment_Participants_Past_Attempts_DELETED](
		[Global_Row_Id] [timestamp] NOT NULL,
		[Assignment_Id] [int] NOT NULL,
		[Participant_User_Id] [int] NOT NULL,
		[Participant_Status] [int] NOT NULL,
		[Submitted_On] [datetime] NOT NULL,
		[Timespent] [int] NULL,
		[Attempt_Number] [int] NOT NULL,
		[Updated_On] [datetime] NOT NULL,
	 CONSTRAINT [PK_Assignment_Participants_Past_Attempts_DELETED] PRIMARY KEY CLUSTERED 
	(
		[Global_Row_Id] ASC
	)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
	) ON [PRIMARY]

	ALTER TABLE [dbo].[Assignment_Participants_Past_Attempts_DELETED] ADD  CONSTRAINT [DF_Assignment_Participants_Past_Attempts_DELETED_Participant_Status]  DEFAULT ((1)) FOR [Participant_Status]

	ALTER TABLE [dbo].[Assignment_Participants_Past_Attempts_DELETED] ADD  CONSTRAINT [DF_Assignment_Participants_Past_Attempts_DELETED_Updated_On]  DEFAULT (getutcdate()) FOR [Updated_On]

	ALTER TABLE [dbo].[Assignment_Participants_Past_Attempts_DELETED] ADD  CONSTRAINT [DF_Assignment_Participants_Past_Attempts_DELETED_Attempt_Number]  DEFAULT ((1)) FOR [Attempt_Number]
	
END
GO


---- End of Script 2


/****** Object:  Table [dbo].[Assignment_Participants_Past_Attempts]    Script Date: 08-08-2022 17:00:03 ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO
IF OBJECT_ID ('Assignment_Participants_Past_Attempts', 'U') IS NULL
BEGIN
	CREATE TABLE [dbo].[Assignment_Participants_Past_Attempts](
		[Global_Row_Id] [timestamp] NOT NULL,
		[Assignment_Id] [int] NOT NULL,
		[Participant_User_Id] [int] NOT NULL,
		[Participant_Status] [int] NOT NULL,
		[Submitted_On] [datetime] NOT NULL,
		[Timespent] [int] NULL,
		[Attempt_Number] [int] NOT NULL,
		[Updated_On] [datetime] NOT NULL,
	 CONSTRAINT [PK_Assignment_Participants_Past_Attempts] PRIMARY KEY CLUSTERED 
	(
		[Global_Row_Id] ASC
	)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
	) ON [PRIMARY]
	

	ALTER TABLE [dbo].[Assignment_Participants_Past_Attempts] ADD  CONSTRAINT [DF_Assignment_Participants_Past_Attempts_Participant_Status]  DEFAULT ((1)) FOR [Participant_Status]
	

	ALTER TABLE [dbo].[Assignment_Participants_Past_Attempts] ADD  CONSTRAINT [DF_Assignment_Participants_Past_Attempts_Updated_On]  DEFAULT (getutcdate()) FOR [Updated_On]
	

	ALTER TABLE [dbo].[Assignment_Participants_Past_Attempts] ADD  CONSTRAINT [DF_Assignment_Participants_Past_Attempts_Attempt_Number]  DEFAULT ((1)) FOR [Attempt_Number]
END	
GO


---- End of Script 3


/****** Object:  Table [dbo].[Question_User_Responses_Past_Attempts_DELETED]    Script Date: 08-08-2022 17:11:49 ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO
IF OBJECT_ID ('Question_User_Responses_Past_Attempts_DELETED', 'U') IS NULL
BEGIN
	CREATE TABLE [dbo].[Question_User_Responses_Past_Attempts_DELETED](
		[Global_Row_Id] [timestamp] NOT NULL,
		[Question_Id] [int] NOT NULL,
		[User_Id] [int] NOT NULL,
		[User_Response] [nvarchar](max) NOT NULL,
		[User_Response_MetaData] [nvarchar](max) NOT NULL,
		[Attempt_Number] [int] NOT NULL,
		[Updated_On] [datetime] NOT NULL,
	 CONSTRAINT [PK_Question_User_Responses_Past_Attempts_DELETED] PRIMARY KEY CLUSTERED 
	(
		[Global_Row_Id] ASC
	)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
	) ON [PRIMARY] TEXTIMAGE_ON [PRIMARY]
	

	ALTER TABLE [dbo].[Question_User_Responses_Past_Attempts_DELETED] ADD  CONSTRAINT [DF_Question_User_Responses_Past_Attempts_DELETED_User_Response_MetaData]  DEFAULT (N'') FOR [User_Response_MetaData]
	

	ALTER TABLE [dbo].[Question_User_Responses_Past_Attempts_DELETED] ADD  CONSTRAINT [DF_Question_User_Responses_Past_Attempts_DELETED_Updated_On]  DEFAULT (getutcdate()) FOR [Updated_On]
	

	ALTER TABLE [dbo].[Question_User_Responses_Past_Attempts_DELETED] ADD  CONSTRAINT [DF_Question_User_Responses_Past_Attempts_DELETED_Attempt_Number]  DEFAULT ((1)) FOR [Attempt_Number]
END
GO
---- End of Script 4


/****** Object:  Table [dbo].[Question_User_Responses_Past_Attempts]    Script Date: 08-08-2022 17:11:49 ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO
IF OBJECT_ID ('Question_User_Responses_Past_Attempts', 'U') IS NULL
BEGIN
	CREATE TABLE [dbo].[Question_User_Responses_Past_Attempts](
		[Global_Row_Id] [timestamp] NOT NULL,
		[Question_Id] [int] NOT NULL,
		[User_Id] [int] NOT NULL,
		[User_Response] [nvarchar](max) NOT NULL,
		[User_Response_MetaData] [nvarchar](max) NOT NULL,
		[Attempt_Number] [int] NOT NULL,
		[Updated_On] [datetime] NOT NULL,
	 CONSTRAINT [PK_Question_User_Responses_Past_Attempts] PRIMARY KEY CLUSTERED 
	(
		[Global_Row_Id] ASC
	)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
	) ON [PRIMARY] TEXTIMAGE_ON [PRIMARY]
	

	ALTER TABLE [dbo].[Question_User_Responses_Past_Attempts] ADD  CONSTRAINT [DF_Question_User_Responses_Past_Attempts_User_Response_MetaData]  DEFAULT (N'') FOR [User_Response_MetaData]
	

	ALTER TABLE [dbo].[Question_User_Responses_Past_Attempts] ADD  CONSTRAINT [DF_Question_User_Responses_Past_Attempts_Updated_On]  DEFAULT (getutcdate()) FOR [Updated_On]
	

	ALTER TABLE [dbo].[Question_User_Responses_Past_Attempts] ADD  CONSTRAINT [DF_Question_User_Responses_Past_Attempts_Attempt_Number]  DEFAULT ((1)) FOR [Attempt_Number]
	
END
GO
---- End of Script 5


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
	@searchText NVARCHAR(150) = null,
	@searchStringForEncryption NVARCHAR (150)=null,
	@userNameForEncryption NVARCHAR (150)=null,
	@emailForEncryption NVARCHAR (150)=null
AS
BEGIN

DECLARE @ColumnEncrytpionEnabled BIT
SET @ColumnEncrytpionEnabled = (SELECT JSON_VALUE(Setting_Value,'$.piiDataEncyrpted') From Application_Settings Where Setting_Id = 41)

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

	DECLARE @moduleId INT 
	SET @moduleId = (SELECT TOP 1 Module_Id FROM Module_Activities_Mapping
							WHERE Activity_ID = (Select top 1 Activity_ID from #tblActivityIds));

	CREATE TABLE #tblFilteredUserIds
	(
	User_Id INT
	)
	IF (ISNULL(@columnEncrytpionEnabled, 0) = 1)
	BEGIN
		INSERT INTO #tblFilteredUserIds
		EXEC FilterUserIdsForEncryptedDB @udfFilterJson,null,null,null,null,@adminUserId,@firstName,@lastName,@userNameForEncryption,@emailForEncryption,null,null,null,null,@searchStringForEncryption,null,null,null
	END
	ELSE
	BEGIN		
		insert into #tblFilteredUserIds
		EXEC FilterUserIds @udfFilterJson,null,null,null,null,@adminUserId,@firstName,@lastName,@userName,@email,null,null,null,null,@searchText,null,null,null
	END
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

	DECLARE @filterQuery NVARCHAR(MAX) 
	SET @filterQuery = '';
	IF @viewType = 10
	Begin
		SET @totalUserCount =  (SELECT COUNT(User_Id) FROM #tblAssignmentUserScores)
	End
	ELSE 
	Begin
		SET @totalUserCount =  (SELECT COUNT(User_Id) FROM #tblAssignmentUserScores where Participant_Status =  @viewType)
		SET @filterQuery = ' where Participant_Status = '+cast(@viewType as varchar(10))+' '
	END

	DECLARE @aliasForUserFullName NVARCHAR(100) 
	SET @aliasForUserFullName = case when @isReport = 1 then '[User Name]' else '[User Full Name]' end
	DECLARE @aliasForUserName NVARCHAR(100) 
	SET @aliasForUserName = case when @isReport = 1 then '[User Id]' else '[User Name]' end

	--Mark Score as NULL if not completed--
	DECLARE @activityId int = (select top 1 Activity_ID from #tblActivityIds)
	DECLARE @json NvarChar(MAX) = (select Activity_Meta_Information from Activities where Activity_ID=@activityId)
	Declare @minEvaluators int = (select minEvaluatorCount
	from openjson(@json)
	with (minEvaluatorCount int))
	print (@minEvaluators)
	DECLARE @passPercentage int = (select passPercentage
	from openjson(@json)
	with (passPercentage int)) 
	Declare @isPassNeeded bit = (select isPassNeeded
	from openjson(@json)
	with (isPassNeeded bit))
	print (@isPassNeeded)
	if (@isPassNeeded=1)
	begin
		--drop table #gradedByEvaluators
		create table #gradedByEvaluators (User_Id int, Graded_By_Evaluators_Count int)
		--drop table #evaluatorMapping
		create table #evaluatorMapping (User_Id int, jsonValue nvarchar(max))
		insert into #evaluatorMapping select u.UserId, User_Response_MetaData from Question_User_Responses q
		join #tblUserIds u on q.User_Id=u.UserId
		where Question_Id = (select top 1 Question_Id from Question_Collection where Question_Context_Id=@ActivityId)
	
		insert into #gradedByEvaluators 
		select user_id, 0 from #evaluatorMapping where jsonValue=''

		delete from #evaluatorMapping
		where jsonValue=''

		insert into #gradedByEvaluators
		SELECT e.User_Id, 
		count(additionalEvaluations.gradedByUserId)
		FROM #tblUserIds u
		join #evaluatorMapping e on u.UserId=e.User_Id
		OUTER APPLY OPENJSON (jsonValue, N'$.additionalEvaluations')
		  WITH (
			gradedByUserId int)
			  AS additionalEvaluations		
		group by e.User_Id
		
		update #gradedByEvaluators
		set Graded_By_Evaluators_Count = Graded_By_Evaluators_Count+(select count(gradedByUserId) from openjson(jsonValue)
		with (gradedByUserId varchar(20) '$.gradedByUserId')) from #evaluatorMapping e join #tblUserIds u on e.User_Id=u.UserId
		where #gradedByEvaluators.User_id=e.User_Id

		update #tblAssignmentUserScores
		set User_Score = null where User_Id in 
		(Select User_Id from #gradedByEvaluators where Graded_By_Evaluators_Count < @minEvaluators)
	end

	SET @Query = 
	N'	
	select 
	participantUserDetails.Display_Name as '+@aliasForUserFullName+',
	participantUserDetails.User_Name as '+@aliasForUserName+',
	'+case when @isReport = 0
	then
	'participantUser.User_Id,'
	else  '' end +'
	participantUserDetails.Email as [User Email],
	Total_Score as [Total Score],
	case when Participant_Status = 3 then null else User_Score end as [User Score],
	case when User_Score is not null then cast((User_Score/Total_Score*100) as decimal(18,2)) else null end as [Score Percentage],
	'+case when @passPercentage > 0
	then+
		'case when User_Score is not null then 
		case when cast((User_Score/Total_Score*100) as int)>='+CAST(@passPercentage AS varchar)+' then ''PASS''
		else ''FAIL'' end
		else null end'
	else  +
		' case when User_Score is not null then
		''PASS''
		else null end' end +' as [Result],'+
	' case when User_Score is not null then (select count(Attempt_Number)+1 from Assignment_Participants_Past_Attempts 
	where Assignment_Id = Learner_Activity_Completion.Activity_Id and Participant_User_Id = participantUser.User_Id)
	else null end
	as [AttemptCount],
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
	(select count(Attempt_Number) from Assignment_Participants_Past_Attempts 
	where Assignment_Id = Learner_Activity_Completion.Activity_Id and Participant_User_Id = participantUser.User_Id) as [ReattemptCount],
	Learner_Activity_Completion.Completed_On as [Completed On],
	'+ @ColumnName + '
	from #tblAssignmentUserScores 
	LEFT JOIN Module_Audiences on #tblAssignmentUserScores.User_Id = Module_Audiences.User_Id and Module_Audiences.Module_ID = '+ (cast( @moduleId as varchar(10))) +'
	LEFT JOIN Learner_Activity_Completion on #tblAssignmentUserScores.User_Id = Learner_Activity_Completion.User_Id and Learner_Activity_Completion.Activity_Id IN ('+ @assignmentIds +')
	INNER JOIN #tblUserDetails as participantUser ON participantUser.User_Id = #tblAssignmentUserScores.User_Id
	INNER JOIN Users as participantUserDetails on participantUserDetails.User_Id = participantUser.User_Id 
	'+@filterQuery + case when @isPaginated = 1
	then
	+' ORDER BY '+IIF('true' = @ColumnEncrytpionEnabled,' participantUserDetails.UPDATED_ON',' participantUserDetails.Display_Name') 
	+' OFFSET '+cast(@offSet as varchar(20))+' ROWS 
	FETCH NEXT '+cast(@rowCount as varchar(20))+' ROWS ONLY
	'
	else ' ORDER BY '+IIF('true' = @ColumnEncrytpionEnabled,' participantUserDetails.UPDATED_ON',' participantUserDetails.Display_Name')   end
	+
	''

	EXEC(@Query)

END


GO
---- End of Script 6



IF NOT EXISTS(SELECT * FROM sys.objects WHERE [Type] = 'U' AND [Name] = 'Content_Provider_Permissions')
BEGIN
	CREATE TABLE Content_Provider_Permissions (
		Id UNIQUEIDENTIFIER NOT NULL,
		Rule_Id INT IDENTITY(1,1) NOT NULL,
		[Name] VARCHAR(255) NOT NULL,
		Mooc_Access NVARCHAR(MAX),
		Artifact_Access NVARCHAR(MAX),
		[Version] INT NOT NULL DEFAULT 1
	);

	ALTER TABLE Content_Provider_Permissions
	ADD CONSTRAINT PK_Content_Provider_Permissions_Id PRIMARY KEY (Id),
		CONSTRAINT UK_Content_Provider_Permissions_Rule_Id UNIQUE (Rule_Id),
		CONSTRAINT UK_Content_Provider_Permissions_Name UNIQUE ([Name]);
	
	DECLARE @columnId INT = (SELECT column_id FROM sys.all_columns WHERE object_id = OBJECT_ID('Entity_User_Defined_Field_Associations') AND Name = 'Context_Type')	
	IF EXISTS (SELECT 1 FROM SYS.EXTENDED_PROPERTIES WHERE [major_id] = OBJECT_ID('Entity_User_Defined_Field_Associations') AND [name] = N'MS_Description' AND minor_id = @columnId)
	BEGIN
		EXEC sys.sp_updateextendedproperty
		@name=N'MS_Description', 
		@value=N'1- Banner; 2 - Journey; 3 - Team; 4 - Content Provider' , 
		@level0type=N'SCHEMA',
		@level0name=N'dbo', 
		@level1type=N'TABLE',
		@level1name=N'Entity_User_Defined_Field_Associations',
		@level2type=N'COLUMN',
		@level2name=N'Context_Type'
	END
	ELSE
	BEGIN
		EXEC sys.sp_addextendedproperty
		@name=N'MS_Description', 
		@value=N'1- Banner; 2 - Journey; 3 - Team; 4 - Content Provider' , 
		@level0type=N'SCHEMA',
		@level0name=N'dbo', 
		@level1type=N'TABLE',
		@level1name=N'Entity_User_Defined_Field_Associations',
		@level2type=N'COLUMN',
		@level2name=N'Context_Type'
	END
END
---- End of Script 7


SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER OFF
GO




CREATE OR ALTER       PROCEDURE [dbo].[GetAssignmentAnalyticsByUser]
	@assignmentId INT,
	@adminUserId INT,
	@isUserSpecificDetails BIT = 0,
	@learnerUserId INT = 0,
	@isQuestionView BIT = 0
AS
BEGIN


	DECLARE @moduleId INT 
	SET @moduleId = (SELECT TOP 1 Module_Id FROM Module_Activities_Mapping
							WHERE Activity_ID = @assignmentId);
	DECLARE @moduleAuthor INT 
	SET @moduleAuthor = (SELECT TOP 1 Module_Author FROM Modules
								WHERE Module_ID = @moduleId);
	DECLARE @allowGrading BIT 
	SET @allowGrading = (SELECT CAST(JSON_VALUE(Grading_Settings,'$.allowGrading') as BIT) 
								FROM Assignments WHERE Assignment_Id  = @assignmentId 
								AND Grading_Settings IS NOT NULL AND LEN(Grading_Settings) > 0);
	DECLARE @totalGrading  decimal(18,2);
	DECLARE @totalActivityUserScore decimal(18,2);
	DECLARE @UdfColumnName AS NVARCHAR(MAX);
	DECLARE @Query AS NVARCHAR(MAX)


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
  
    DECLARE @EvaluatorId INT 
	SET @EvaluatorId = @moduleAuthor;
	DECLARE @EvaluatorsJson NVARCHAR(MAX) 
	SET @EvaluatorsJson = (
		SELECT JSON_QUERY(Activity_Meta_Information, '$.evaluators') FROM Activities
		WHERE Activity_Meta_Information IS NOT NULL AND LEN(Activity_Meta_Information) > 1 
		AND Activity_ID = @assignmentId
	);
	IF (@EvaluatorsJson IS NOT NULL AND
		EXISTS (SELECT value from OPENJSON(@EvaluatorsJson) WHERE value = @adminUserId))
	BEGIN
		SET @EvaluatorId = @adminUserId;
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


	SET @totalGrading = 
	(
		select SUM(cast(ROUND(maxPoint,2) as decimal(18,2))) from Assignments 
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
		ISNULL(maxPoint,'') <> '' and Assignment_Id = @assignmentId
	)

	CREATE TABLE #tblActivityUserScore
	(
		user_id int,
		user_Score decimal(18,2)
	)

	INSERT INTO #tblActivityUserScore
	select Question_User_Responses.User_Id,SUM(cast(ROUND(averageGrade,2) as decimal(18,2)))
	from Question_User_Responses
		CROSS APPLY
		OPENJSON(User_Response_Metadata,'$')
		WITH
		(
			averageGrade VARCHAR(10) '$.averageGrade'
		)
		where 
		User_Response_Metadata is not null and
		User_Response_Metadata <> '' and
		ISJSON(User_Response_Metadata) > 0 and
		ISNULL(averageGrade,'') <> '' and Question_Id in (select Question_Id from Question_Collection where Question_Context_Id = @assignmentId)
		Group by Question_User_Responses.User_Id


	CREATE  TABLE #tblQuestionIds
	(
		ID INT IDENTITY(1, 1) primary key ,
		Question_Id int,
		Question_Definition NVARCHAR(MAX),
		Attachment_Count int
	)
	INSERT INTO #tblQuestionIds
	select Question_Id,
	(	select 
			cast(STRING_AGG(cast(ISNULL(REPLACE(JSON_VALUE(value,'$.text'),']',']]'),'') as NVARCHAR(MAX)), ' ') as nvarchar(MAX))
			from OPENJSON(Question_Definition, '$.blocks') as Questions
	) as Question_Definition,
	(select count(1) from File_Attachments where Attachment_Context_Id = Question_Id and Attachment_Context_Type = 3) as Attachment_Count
	from Question_Collection where Question_Context_Id = @assignmentId
	CREATE  TABLE #tblQuestionMaxScores
	(
		ID INT IDENTITY(1, 1) primary key ,
		score decimal(18,2)
	)
	INSERT INTO #tblQuestionMaxScores
	select maxPoint from Assignments 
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
		ISNULL(maxPoint,'') <> '' and Assignment_Id = @assignmentId


		CREATE TABLE #tblQuestionDetails
		(
			Question_Id int,
			Question_Definition NVARCHAR(MAX),
			score decimal(18,2),
			Attachment_Count int
		)
		INSERT INTO #tblQuestionDetails
		SELECT a.Question_Id,a.Question_Definition,b.score,a.Attachment_Count
		from #tblQuestionIds  a
		INNER JOIN #tblQuestionMaxScores b ON a.ID = b.ID


	CREATE TABLE #tblAssignmentGradingStatus  
	(  
		Assignment_Id INT,  
		Participant_User_Id INT,
		Participant_Status INT,
		GradedByUserId INT,
		User_Score decimal(18,2) NULL,
		Comment NVARCHAR(MAX),
		Question_Id INT,
		User_Response NVARCHAR(MAX)
	)

	INSERT INTO #tblAssignmentGradingStatus
	SELECT 
		asp.Assignment_Id,
		asp.Participant_User_Id,
		asp.Participant_Status,
		GradedByUserId as Evaluator_Id,
		SUM(UserScore) as User_Score,
		Comment as Comment,
		qsr.Question_Id as Question_Id,
		(
			select 
			cast(STRING_AGG(cast(ISNULL(REPLACE(JSON_VALUE(value,'$.text'),']',']]'),'') as NVARCHAR(MAX)), ' ') as nvarchar(MAX))
			from OPENJSON(ISNULL(NULLIF(qsr.User_Response,''),'{"blocks":null}'), '$.blocks') as userResponse
		) AS User_Response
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
	group by asp.Assignment_Id, asp.Participant_User_Id, asp.Participant_Status, GradedByUserId,Comment,qsr.Question_Id,qc.Question_Definition,qsr.User_Response
	-- Inserting all graded info for additional evaluators
	INSERT INTO #tblAssignmentGradingStatus
	SELECT 
		asp.Assignment_Id,
		asp.Participant_User_Id,
		asp.Participant_Status,
		GradedByUserId as Evaluator_Id,
		SUM(UserScore) as User_Score,
		Comment as Comment,
		qsr.Question_Id as Question_Id,
		(
			select 
			cast(STRING_AGG(cast(ISNULL(REPLACE(JSON_VALUE(value,'$.text'),']',']]'),'') as NVARCHAR(MAX)), ' ') as nvarchar(MAX))
			from OPENJSON(ISNULL(NULLIF(qsr.User_Response,''),'{"blocks":null}'), '$.blocks') as userResponse
		) AS User_Response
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
	group by asp.Assignment_Id, asp.Participant_User_Id, asp.Participant_Status, GradedByUserId,Comment,qsr.Question_Id,qc.Question_Definition,qsr.User_Response



	CREATE TABLE #tblAssignmentRubricGrades  
	(  
		Participant_User_Id INT,
		Question_Id INT,
		Rubric_Id INT,
		Rubric_Definition nvarchar(max),
		Rubric_User_Score decimal(18,2) NULL,
		Graded_By_Id INT,
		Rubric_Target_Score decimal(18,2),
		Rubric_Weightage int 

	)

	INSERT INTO #tblAssignmentRubricGrades	
	select 
	x.User_Id,
	Assignment_Rubrics.Question_Id,
	Assignment_Rubrics.Rubric_Id,
	Assignment_Rubrics.Rubric_Definition,
	x.Score,
	x.GradedByUserId,
	Assignment_Rubrics.Target_Score,
	Assignment_Rubrics.Weightage
	 from 
	(
	select User_Id,Question_Id,RubricId,Score,JSON_VALUE(qsr.User_Response_MetaData, '$.gradedByUserId') AS GradedByUserId from Question_User_Responses qsr
		CROSS APPLY OPENJSON(ISNULL(NULLIF(qsr.User_Response_MetaData,''),'[{"rubricId":0,"score":0,"gradedByUserId":0}]'), '$."usersRubricGrades"') 
		WITH (
			RubricId int '$.rubricId',
			Score decimal(18,2) '$.score',
			Weightage int '$.weightage'
		) 
		where Question_Id in (select Question_Id from Question_Collection where Question_Context_Id = @assignmentId)
		UNION
		select User_Id,Question_Id,RubricId,Score,GradedByUserId from Question_User_Responses qsr
		CROSS APPLY OPENJSON(ISNULL(NULLIF(qsr.User_Response_MetaData,''),'[{"gradedByUserId":0,"usersRubricGrades":[]}]'), '$.additionalEvaluations') 
		WITH (
			GradedByUserId int '$.gradedByUserId',
			usersRubricGrades nvarchar(max) '$.usersRubricGrades' as json
		) 
		CROSS APPLY OPENJSON(ISNULL(NULLIF(usersRubricGrades,''),'[{"rubricId":0,"score":0,"gradedByUserId":0}]'), '$') 
		WITH (
			RubricId int '$.rubricId',
			Score decimal(18,2) '$.score',
			Weightage int '$.weightage'
		) 
		where Question_Id in (select Question_Id from Question_Collection where Question_Context_Id = @assignmentId) ) as x
		INNER JOIN Assignment_Rubrics on x.RubricId = Assignment_Rubrics.Rubric_Id	

	IF @isUserSpecificDetails = 1
	BEGIN
	
	CREATE TABLE #tblLearnerAttachmentCount
	  (
		Question_Id INT,
		Attachment_Count INT
	  )
	  INSERT INTO #tblLearnerAttachmentCount
		SELECT 
		Question_Id as  Question_Id,
		(select count(1) from File_Attachments where Attachment_Context_Id = Question_Id and Attachment_Context_Type = 4 and Uploaded_By = @learnerUserId) as Attachment_Count
		FROM #tblQuestionDetails


SET @Query = 
N'	
	Select 
	participantUserDetails.Display_Name as [user_fullName],
	participantUserDetails.User_Name as [user_name],
	participantUserDetails.User_Id as user_id,
	participantUserDetails.Email,
	gradeUser.Display_Name as graded_by,
	gradeUser.User_Id as graded_by_id,
	tgs.Comment,
	'+ (cast(@totalGrading as varchar(10))) +' as [activity_total_score],
	cast(taus.user_Score as varchar(10)) as [activity_user_score],
	tqd.question_id,
	tqd.Question_Definition as Question,
	tqd.Attachment_Count as attachment_count,
	tgs.User_Response as Answer,
	tac.Attachment_Count as learner_response_attachment,
	cast(tqd.score as varchar(10)) as [question_total_score],
	cast(tgs.User_Score as varchar(10)) as [question_user_score],
	targ.rubric_id,
	targ.Rubric_Definition as [rubric_element],
	cast(targ.Rubric_Target_Score as varchar(10)) as [rubric_target_score],
	cast(targ.Rubric_Weightage as varchar(10)) as [rubric_weightage],
	cast(targ.Rubric_User_Score as varchar(10)) as [rubric_user_score],
	'+ @ColumnName + '
	from #tblAssignmentGradingStatus as tgs
	LEFT JOIN #tblAssignmentRubricGrades as targ on tgs.Participant_User_Id = targ.Participant_User_Id and tgs.Question_Id = targ.Question_Id and tgs.GradedByUserId = targ.Graded_By_Id
	INNER JOIN Users as gradeUser on gradeUser.User_Id = tgs.GradedByUserId
	INNER JOIN #tblQuestionDetails as tqd on tqd.Question_Id = tgs.Question_Id
	INNER JOIN #tblUserDetails as participantUser ON participantUser.User_Id = tgs.Participant_User_Id
	INNER JOIN Users as participantUserDetails on participantUserDetails.User_Id = participantUser.User_Id
	INNER JOIN #tblActivityUserScore as taus on taus.user_id = tgs.Participant_User_Id
	LEFT  JOIN #tblLearnerAttachmentCount as tac on tac.Question_Id = tqd.Question_Id	
	WHERE tgs.Participant_User_Id = '+(cast(@learnerUserId as varchar(10)))
	
	EXEC(@Query)
	
	END

	ELSE IF @isQuestionView = 1
	BEGIN
	Select 
	participantUser.User_Id as user_id,
	gradeUser.User_Id as graded_by_id,
	@totalGrading as [activity_total_score],
	taus.user_Score as [activity_user_score],
	tqd.question_id,
	tqd.Question_Definition as Question,
	tgs.User_Response as Answer,
	tqd.score as [question_total_score],
	tgs.User_Score  as [question_user_score],
	targ.rubric_id,
	targ.Rubric_Definition as [rubric_element],
	targ.Rubric_Target_Score as [rubric_target_score],
	targ.Rubric_Weightage as [rubric_weightage],
	targ.Rubric_User_Score  as [rubric_user_score]
	from #tblAssignmentGradingStatus as tgs
	LEFT JOIN #tblAssignmentRubricGrades as targ on tgs.Participant_User_Id = targ.Participant_User_Id and tgs.Question_Id = targ.Question_Id and tgs.GradedByUserId = targ.Graded_By_Id
	INNER JOIN Users as gradeUser on gradeUser.User_Id = tgs.GradedByUserId
	INNER JOIN #tblQuestionDetails as tqd on tqd.Question_Id = tgs.Question_Id
	INNER JOIN #tblUserDetails as participantUser ON participantUser.User_Id = tgs.Participant_User_Id
	INNER JOIN #tblActivityUserScore as taus on taus.user_id = tgs.Participant_User_Id
	END
	ELSE 
	BEGIN

		CREATE TABLE #tblAssignmentParticipantSNotStarted
		(
			User_Id int
		)
		INSERT INTO #tblAssignmentParticipantSNotStarted(User_Id)
		EXEC GetAssignmentParticipantIdsForStatus @assignmentId,@adminUserId,0,0,100000

		CREATE TABLE #tblAssignmentParticipantSInProgress
		(
			User_Id int
		)
		INSERT INTO #tblAssignmentParticipantSInProgress(User_Id)
		EXEC GetAssignmentParticipantIdsForStatus @assignmentId,@adminUserId,1,0,100000

		CREATE TABLE #tblAssignmentParticipantsSubmittedNotGraded
		(
			User_Id int
		)
		INSERT INTO #tblAssignmentParticipantsSubmittedNotGraded(User_Id)
		EXEC GetAssignmentParticipantIdsForStatus @assignmentId,@adminUserId,3,0,100000



SET @Query = 
N'	
	Select 
	participantUserDetails.Display_Name as [User Name],
	participantUserDetails.User_Name as [User Id],
	participantUserDetails.Email as [User Email],
	''Submitted and Graded'' as [Status],
	gradeUser.Display_Name as [Graded By],
	'+ (cast(@totalGrading as varchar(10))) +' as [Activity Total Score],
	cast(taus.user_Score as varchar(10)) as [Activity User Score],
	case when taus.user_Score is not null then 		cast(cast((taus.user_Score/'+ (cast(@totalGrading as varchar(10))) +'*100) as decimal(18,2))as nvarchar(10))
	else null end as [Activity Percentage],
	tqd.Question_Definition as Question,
	tgs.User_Response as Answer,
	cast(tqd.score as varchar(10)) as [Question Total Score],
	cast(tgs.User_Score as varchar(10)) as [Question User Score],
	(select count(Attempt_Number) from Assignment_Participants_Past_Attempts 
	where Assignment_Participants_Past_Attempts.Assignment_Id = '+convert(nvarchar,@assignmentId)+' and Assignment_Participants_Past_Attempts.Participant_User_Id = tgs.Participant_User_Id) as [ReattemptCount],
	targ.Rubric_Definition as [Rubric element],
	cast(targ.Rubric_Target_Score as varchar(10)) as [Rubric Target Score],
	cast(targ.Rubric_Weightage as varchar(10)) as [Rubric Weightage],
	cast(targ.Rubric_User_Score as varchar(10)) as [Rubric User Score],
	'+ @ColumnName + '
	from #tblAssignmentGradingStatus as tgs
	LEFT JOIN #tblAssignmentRubricGrades as targ on tgs.Participant_User_Id = targ.Participant_User_Id and tgs.Question_Id = targ.Question_Id and tgs.GradedByUserId = targ.Graded_By_Id
	INNER JOIN Users as gradeUser on gradeUser.User_Id = tgs.GradedByUserId
	INNER JOIN #tblQuestionDetails as tqd on tqd.Question_Id = tgs.Question_Id
	INNER JOIN #tblUserDetails as participantUser ON participantUser.User_Id = tgs.Participant_User_Id
	INNER JOIN Users as participantUserDetails on participantUserDetails.User_Id = participantUser.User_Id 
	INNER JOIN #tblActivityUserScore as taus on taus.user_id = tgs.Participant_User_Id
	UNION
	Select 
	participantUserDetails.Display_Name as [User Name],
	participantUserDetails.User_Name as [User Id],
	participantUserDetails.Email as [User Email],
	''Not Started'' as [Status],
	NULL as [Graded By],
	'+ (cast(@totalGrading as varchar(10))) +' as [Activity Total Score],
	''NA'' as [Activity User Score],
	''NA'' as [Activity Percentage],
	''NA'' as Question,
	''NA'' as Answer,
	''NA'' as [Question Total Score],
	''NA'' as [Question User Score],
	(select count(Attempt_Number) from Assignment_Participants_Past_Attempts 
	where Assignment_Participants_Past_Attempts.Assignment_Id = '+convert(nvarchar,@assignmentId)+' and Assignment_Participants_Past_Attempts.Participant_User_Id = tapns.User_Id) as [ReattemptCount],
	''NA'' as [Rubric element],
	''NA'' as [Rubric Target Score],
	''NA'' as [Rubric Weightage],
	''NA'' as [Rubric User Score],
	'+ @ColumnName + '
	from #tblAssignmentParticipantSNotStarted as tapns
	INNER JOIN #tblUserDetails as participantUser ON participantUser.User_Id = tapns.User_Id
	INNER JOIN Users as participantUserDetails on participantUserDetails.User_Id = participantUser.User_Id 
	UNION
	Select 
	participantUserDetails.Display_Name as [User Name],
	participantUserDetails.User_Name as [User Id],
	participantUserDetails.Email as [User Email],
	''In Progress'' as [Status],
	NULL as [Graded By],
	'+ (cast(@totalGrading as varchar(10))) +' as [Activity Total Score],
	''NA'' as [Activity User Score],
	''NA'' as [Activity Percentage],
	''NA'' as Question,
	''NA'' as Answer,
	''NA'' as [Question Total Score],
	''NA'' as [Question User Score],
	(select count(Attempt_Number) from Assignment_Participants_Past_Attempts 
	where Assignment_Participants_Past_Attempts.Assignment_Id = '+convert(nvarchar,@assignmentId)+' and Assignment_Participants_Past_Attempts.Participant_User_Id = tapip.User_Id) as [ReattemptCount],
	''NA'' as [Rubric element],
	''NA'' as [Rubric Target Score],
	''NA'' as [Rubric Weightage],
	''NA'' as [Rubric User Score],
	'+ @ColumnName + '
	from #tblAssignmentParticipantSInProgress as tapip
	INNER JOIN #tblUserDetails as participantUser ON participantUser.User_Id = tapip.User_Id
	INNER JOIN Users as participantUserDetails on participantUserDetails.User_Id = participantUser.User_Id 
	UNION
	Select 
	participantUserDetails.Display_Name as [User Name],
	participantUserDetails.User_Name as [User Id],
	participantUserDetails.Email as [User Email],
	''Submitted and Not Graded'' as [Status],
	NULL as [Graded By],
	'+ (cast(@totalGrading as varchar(10))) +' as [Activity Total Score],
	''NA'' as [Activity User Score],
	''NA'' as [Activity Percentage],
	tqd.Question_Definition as Question,
	tgs.User_Response as Answer,
	''NA'' as [Question Total Score],
	''NA'' as [Question User Score],
	(select count(Attempt_Number) from Assignment_Participants_Past_Attempts 
	where Assignment_Participants_Past_Attempts.Assignment_Id = '+convert(nvarchar,@assignmentId)+' and Assignment_Participants_Past_Attempts.Participant_User_Id = tapsng.User_Id) as [ReattemptCount],
	''NA'' as [Rubric element],
	''NA'' as [Rubric Target Score],
	''NA'' as [Rubric Weightage],
	''NA'' as [Rubric User Score],
	'+ @ColumnName + '
	from #tblAssignmentParticipantsSubmittedNotGraded as tapsng
	INNER JOIN #tblUserDetails as participantUser ON participantUser.User_Id = tapsng.User_Id
	INNER JOIN Users as participantUserDetails on participantUserDetails.User_Id = participantUser.User_Id 
	INNER JOIN #tblAssignmentGradingStatus as tgs ON tapsng.User_Id = tgs.Participant_User_Id
	INNER JOIN #tblQuestionDetails as tqd on tqd.Question_Id = tgs.Question_Id
	'
	EXEC(@Query)

	END

END


GO


---- End of Script 8


SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE OR ALTER PROCEDURE [dbo].[DeleteAssignmentActivities]    
 @activityIds NVARCHAR(MAX)
AS  
BEGIN      
	BEGIN TRY      
		BEGIN TRANSACTION
			IF(@activityIds IS NOT NULL AND @activityIds <> '')
			BEGIN
			
				--DROP TABLE IF EXISTS #tempActivities					
				CREATE TABLE #tempActivities
				(
					Activity_ID INT
				)

				--DROP TABLE IF EXISTS #tempQuestions				
				CREATE TABLE #tempQuestions
				(
					Question_Id INT
				)

				INSERT INTO #tempActivities
					SELECT Value from STRING_SPLIT(@activityIds,',')

				DECLARE @QuestionIds NVARCHAR(MAX) = ''
				DECLARE @ASSIGNMENT_CONTEXT_TYPE INT = 2

				-- Related QuestionId for the Activities
				SET @QuestionIds =
				(
					SELECT DISTINCT STRING_AGG(Question_Id,',') FROM Question_Collection INNER JOIN #tempActivities
					ON #tempActivities.Activity_ID = Question_Context_Id AND Question_Context_Type = @ASSIGNMENT_CONTEXT_TYPE
				)		

				INSERT INTO #tempQuestions
					SELECT Value from STRING_SPLIT(@QuestionIds,',')

				DECLARE @whereConditionForActivity_Id NVARCHAR(MAX)      
				SET @whereConditionForActivity_Id = 'WHERE Activity_Id IN (' + @activityIds +')'

				DECLARE @whereConditionForAssignmentActivity_Id NVARCHAR(MAX)      
				SET @whereConditionForAssignmentActivity_Id = 'WHERE Assignment_Id IN (' + @activityIds +')'

				DECLARE @whereConditionForQuestionId NVARCHAR(MAX)      
				SET @whereConditionForQuestionId = 'WHERE Question_Id IN (' + @QuestionIds +')'

				DECLARE @whereConditionForGradeBook_Components NVARCHAR(MAX)      
				SET @whereConditionForGradeBook_Components = 'WHERE Component_Id IN (' + @activityIds +') AND Component_Type = 1'

				EXEC DeleteLearnerActivityAnalytics @activityIds

				EXEC InsertToDeletedTable 'GradeBook_Components',@whereConditionForGradeBook_Components;
				DELETE GradeBook_Components FROM GradeBook_Components INNER JOIN #tempActivities
					ON #tempActivities.Activity_ID = Component_Id AND Component_Type = 1

				EXEC InsertToDeletedTable 'Question_User_Responses',@whereConditionForQuestionId;
				DELETE Question_User_Responses FROM Question_User_Responses INNER JOIN #tempQuestions
					ON #tempQuestions.Question_Id = Question_User_Responses.Question_Id
				
				EXEC InsertToDeletedTable 'Question_Collection',@whereConditionForQuestionId;
				DELETE Question_Collection FROM Question_Collection INNER JOIN #tempQuestions
					ON #tempQuestions.Question_Id = Question_Collection.Question_Id

				EXEC InsertToDeletedTable 'Assignment_Rubrics',@whereConditionForQuestionId;
				DELETE Assignment_Rubrics FROM Assignment_Rubrics INNER JOIN #tempQuestions
					ON #tempQuestions.Question_Id = Assignment_Rubrics.Question_Id
				
				EXEC InsertToDeletedTable 'Assignment_Participants',@whereConditionForAssignmentActivity_Id;
				DELETE Assignment_Participants FROM Assignment_Participants INNER JOIN #tempActivities 
					ON #tempActivities.Activity_ID = Assignment_Participants.Assignment_Id

				EXEC InsertToDeletedTable 'Assignments',@whereConditionForAssignmentActivity_Id;
				DELETE Assignments FROM Assignments INNER JOIN #tempActivities 
					ON #tempActivities.Activity_ID = Assignment_Id
				
				EXEC InsertToDeletedTable 'Module_Activities_Mapping',@whereConditionForActivity_Id;      
				DELETE Module_Activities_Mapping FROM Module_Activities_Mapping INNER JOIN #tempActivities 
					ON #tempActivities.Activity_ID = Module_Activities_Mapping.Activity_ID

				EXEC InsertToDeletedTable 'Activities',@whereConditionForActivity_Id;  
				DELETE Activities FROM Activities INNER JOIN #tempActivities 
					ON #tempActivities.Activity_ID = Activities.Activity_ID
			END
		COMMIT TRANSACTION      
	END TRY      
	BEGIN CATCH      
	 IF(@@TRANCOUNT > 0)      
	  ROLLBACK TRANSACTION;      
	 THROW      
	END CATCH    
END

GO
---- End of Script 9


SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE OR ALTER PROCEDURE [dbo].[DeleteDocumentActivities]    
 @activityIds NVARCHAR(MAX)
AS  
BEGIN      
	BEGIN TRY      
		BEGIN TRANSACTION
			IF(@activityIds IS NOT NULL AND @activityIds <> '')
			BEGIN		
				--DROP TABLE IF EXISTS #tempActivities					
				CREATE TABLE #tempActivities
				(
					Activity_ID INT
				)
				INSERT INTO #tempActivities
					SELECT Value from STRING_SPLIT(@activityIds,',')

				DECLARE @whereConditionForActivity_Id NVARCHAR(MAX)      
				SET @whereConditionForActivity_Id = 'WHERE Activity_Id IN (' + @activityIds +')'

				EXEC DeleteLearnerActivityAnalytics @activityIds

				EXEC InsertToDeletedTable 'Document_Activity_Details',@whereConditionForActivity_Id;    
				DELETE Document_Activity_Details FROM Document_Activity_Details INNER JOIN #tempActivities
					ON #tempActivities.Activity_ID = Document_Activity_Details.Activity_Id

				EXEC InsertToDeletedTable 'Document_Activity_Pages',@whereConditionForActivity_Id;    
				DELETE Document_Activity_Pages FROM Document_Activity_Pages INNER JOIN #tempActivities
					ON #tempActivities.Activity_ID = Document_Activity_Pages.Activity_Id	
				
				EXEC InsertToDeletedTable 'Module_Activities_Mapping',@whereConditionForActivity_Id;      
				DELETE Module_Activities_Mapping FROM Module_Activities_Mapping INNER JOIN #tempActivities
					ON #tempActivities.Activity_ID = Module_Activities_Mapping.Activity_ID

				EXEC InsertToDeletedTable 'Activities',@whereConditionForActivity_Id;  
				DELETE Activities FROM Activities INNER JOIN #tempActivities
					ON #tempActivities.Activity_ID = Activities.Activity_ID
			END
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


SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE OR ALTER PROCEDURE [dbo].[DeleteFlashCardActivities]    
 @activityIds NVARCHAR(MAX)
AS  
BEGIN            
	BEGIN TRY      
		BEGIN TRANSACTION	
			IF(@activityIds IS NOT NULL AND @activityIds <> '')
			BEGIN	
				--DROP TABLE IF EXISTS #tempActivities					
				CREATE TABLE #tempActivities
				(
					Activity_ID INT
				)

				--DROP TABLE IF EXISTS #tempQuestions				
				CREATE TABLE #tempQuestions
				(
					Question_Id INT
				)

				INSERT INTO #tempActivities
					SELECT Value from STRING_SPLIT(@activityIds,',')

				DECLARE @QuestionIds NVARCHAR(MAX) = ''
				DECLARE @FLASHCARD_CONTEXT_TYPE INT = 3

				-- Related QuestionId for the Activities
				SET @QuestionIds =
				(
					SELECT DISTINCT STRING_AGG(Question_Id,',') FROM Question_Collection INNER JOIN #tempActivities
					ON #tempActivities.Activity_ID = Question_Context_Id AND Question_Context_Type = @FLASHCARD_CONTEXT_TYPE
				)		

				INSERT INTO #tempQuestions
					SELECT Value from STRING_SPLIT(@QuestionIds,',')

				DECLARE @whereConditionForActivity_Id NVARCHAR(MAX)      
				SET @whereConditionForActivity_Id = 'WHERE Activity_Id IN (' + @activityIds +')'

				DECLARE @whereConditionForFlashActivity_Id NVARCHAR(MAX)      
				SET @whereConditionForFlashActivity_Id = 'WHERE FlashCard_Activity_Id IN (' + @activityIds +')'

				DECLARE @whereConditionForQuestionId NVARCHAR(MAX)      
				SET @whereConditionForQuestionId = 'WHERE Question_Id IN (' + @QuestionIds +')'
		
				EXEC DeleteLearnerActivityAnalytics @activityIds

				EXEC InsertToDeletedTable 'Question_User_Responses',@whereConditionForQuestionId;
				DELETE Question_User_Responses FROM Question_User_Responses INNER JOIN #tempQuestions
					ON #tempQuestions.Question_Id = Question_User_Responses.Question_Id
	
				EXEC InsertToDeletedTable 'Question_Collection',@whereConditionForQuestionId;
				DELETE Question_Collection FROM Question_Collection INNER JOIN #tempQuestions
					ON #tempQuestions.Question_Id = Question_Collection.Question_Id

	   			EXEC InsertToDeletedTable 'FlashCard_Page_Items',@whereConditionForFlashActivity_Id;
				DELETE FlashCard_Page_Items FROM FlashCard_Page_Items INNER JOIN #tempActivities
					ON #tempActivities.Activity_ID = FlashCard_Page_Items.FlashCard_Activity_Id

	   			EXEC InsertToDeletedTable 'FlashCard_Activity_Pages',@whereConditionForFlashActivity_Id;
				DELETE FlashCard_Activity_Pages FROM FlashCard_Activity_Pages INNER JOIN #tempActivities
					ON #tempActivities.Activity_ID = FlashCard_Activity_Pages.FlashCard_Activity_Id

				EXEC InsertToDeletedTable 'Module_Activities_Mapping',@whereConditionForActivity_Id;      
				DELETE Module_Activities_Mapping FROM Module_Activities_Mapping INNER JOIN #tempActivities
					ON #tempActivities.Activity_ID = Module_Activities_Mapping.Activity_ID

				EXEC InsertToDeletedTable 'Activities',@whereConditionForActivity_Id;  
				DELETE Activities FROM Activities INNER JOIN #tempActivities
					ON #tempActivities.Activity_ID = Activities.Activity_ID
			END
		COMMIT TRANSACTION      
	END TRY      
	BEGIN CATCH      
	 IF(@@TRANCOUNT > 0)      
	  ROLLBACK TRANSACTION;      
	 THROW      
	END CATCH      
      
END

GO
---- End of Script 11


SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE OR ALTER PROCEDURE [dbo].[DeleteInteractiveActivities]    
 @activityIds NVARCHAR(MAX)
AS  
BEGIN      
	BEGIN TRY      
		BEGIN TRANSACTION
			IF(@activityIds IS NOT NULL AND @activityIds <> '')
			BEGIN	
				--DROP TABLE IF EXISTS #tempActivities					
				CREATE TABLE #tempActivities
				(
					Activity_ID INT
				)
				INSERT INTO #tempActivities
					SELECT Value from STRING_SPLIT(@activityIds,',')

				DECLARE @whereConditionForActivity_Id NVARCHAR(MAX)      
				SET @whereConditionForActivity_Id = 'WHERE Activity_Id IN (' + @activityIds +')'

				EXEC DeleteLearnerActivityAnalytics @activityIds

				EXEC InsertToDeletedTable 'Document_Activity_Details',@whereConditionForActivity_Id;    
				DELETE Document_Activity_Details FROM Document_Activity_Details INNER JOIN #tempActivities
					ON #tempActivities.Activity_ID = Document_Activity_Details.Activity_Id

				EXEC InsertToDeletedTable 'Document_Activity_Pages',@whereConditionForActivity_Id;    
				DELETE Document_Activity_Pages FROM Document_Activity_Pages INNER JOIN #tempActivities
					ON #tempActivities.Activity_ID = Document_Activity_Pages.Activity_Id		
				
				EXEC InsertToDeletedTable 'Module_Activities_Mapping',@whereConditionForActivity_Id;      
				DELETE Module_Activities_Mapping FROM Module_Activities_Mapping INNER JOIN #tempActivities
					ON #tempActivities.Activity_ID = Module_Activities_Mapping.Activity_ID

				EXEC InsertToDeletedTable 'Activities',@whereConditionForActivity_Id;  
				DELETE Activities FROM Activities INNER JOIN #tempActivities
					ON #tempActivities.Activity_ID = Activities.Activity_ID
			END
		COMMIT TRANSACTION      
	END TRY      
	BEGIN CATCH      
	 IF(@@TRANCOUNT > 0)      
	  ROLLBACK TRANSACTION;      
	 THROW      
	END CATCH    
END

GO
---- End of Script 12


SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE OR ALTER PROCEDURE [dbo].[DeleteModule]
 @moduleId INT
AS  
BEGIN 
	BEGIN TRY      
	 BEGIN TRANSACTION      
	 	--ModuleState
		DECLARE @moduleState_DRAFT INT = 1

		--ModuleType
		DECLARE @moduleType_LIVE INT = 2
		DECLARE @moduleType_CLASSROOM INT = 4

		--UserCertificateTypes
		DECLARE @UserCertificateTypes_INTERNAL_MODULE INT = 1

		DECLARE @moduleActivityIds NVARCHAR(MAX) = ''
		DECLARE @canDeleteLearnerAnalytics BIT = 0
		DECLARE @moduleReopened BIT
		DECLARE @moduleType INT
		DECLARE @moduleState INT

		SELECT @moduleType = Module_Type,
			   @moduleState = Module_State, 
			   @moduleReopened = CASE WHEN Module_Metadata IS NOT NULL AND ISJSON(Module_Metadata) > 0 THEN CAST(ISNULL(JSON_VALUE(Module_Metadata,'$.isReopened'),0) AS BIT) 
									  ELSE 0  END 
		FROM Modules WHERE Module_ID  = @moduleId

		DECLARE @str_moduleId NVARCHAR(20) 
		SET @str_moduleId = CAST(@moduleId AS NVARCHAR(20))

		DECLARE @whereConditionForModule_Id NVARCHAR(MAX)      
		SET @whereConditionForModule_Id = 'WHERE Module_Id = ' + @str_moduleId
				
		DECLARE @whereConditionForCertificate_Id NVARCHAR(MAX)      
		SET @whereConditionForCertificate_Id ='WHERE Certificate_Type = '+ CAST(@UserCertificateTypes_INTERNAL_MODULE AS NVARCHAR(20)) +' AND Certificate_Entity_Id = ' + @str_moduleId

		EXEC InsertToDeletedTable 'Module_Tag_Mapping',@whereConditionForModule_Id;      
		DELETE FROM Module_Tag_Mapping WHERE Module_Id = @moduleId

		EXEC InsertToDeletedTable 'Module_User_Defined_Field_Associations',@whereConditionForModule_Id;      
		DELETE FROM Module_User_Defined_Field_Associations WHERE Module_Id = @moduleId	

		IF(@moduleState <> @moduleState_DRAFT OR @moduleReopened = 1 OR @moduleType IN (@moduleType_LIVE, @moduleType_CLASSROOM))
		BEGIN 
			EXEC [DeleteModuleDependencies] @moduleId

			EXEC InsertToDeletedTable 'Module_Audiences',@whereConditionForModule_Id;      
			DELETE FROM Module_Audiences WHERE Module_Id = @moduleId
		END

		-- Related Activities for the Module
		SET @moduleActivityIds =
				(
					SELECT DISTINCT STRING_AGG( Activities.Activity_ID,',') FROM Activities INNER JOIN Module_Activities_Mapping 
					ON Activities.Activity_ID = Module_Activities_Mapping.Activity_ID AND Module_Activities_Mapping.Module_ID = @moduleId
				)	 
	
		IF(@moduleActivityIds IS NOT NULL AND @moduleActivityIds <> '')
		BEGIN
			EXEC [DeleteModuleActivities] @moduleActivityIds
		END

		EXEC [DeleteModuleBuzzPosts] @moduleId

		EXEC [DeleteModuleJourneys] @moduleId

		EXEC [DeleteModuleEvaluations] @moduleId

		EXEC InsertToDeletedTable 'User_Certificates',@whereConditionForCertificate_Id;
		DELETE from User_Certificates WHERE Certificate_Type = @UserCertificateTypes_INTERNAL_MODULE AND Certificate_Entity_Id = @moduleId

		EXEC [UpdateCoachingProgress] null,@moduleId, null, 1/*For deleteModule - only ModuleId is required*/

		--Reduce the module count in skills table
		UPDATE SKILLS SET Skill_Modules_Count = Skill_Modules_Count - 1 FROM SKILLS INNER JOIN Modules 
		ON SKILLS.Skill_ID = Modules.Skill_ID WHERE Modules.Module_ID = @moduleId

		EXEC InsertToDeletedTable 'Modules',@whereConditionForModule_Id;
		DELETE from Modules Where Module_Id= @moduleId

	 COMMIT TRANSACTION      
	END TRY      
	BEGIN CATCH      
	 IF(@@TRANCOUNT > 0)      
	  ROLLBACK TRANSACTION;      
	 THROW      
	END CATCH
END

GO
---- End of Script 13


SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE OR ALTER PROCEDURE [dbo].[DeleteModuleActivities]    
 @moduleActivityIds NVARCHAR(MAX)
AS  
BEGIN      
	BEGIN TRY      
	 BEGIN TRANSACTION      
		
		--ActivityType
		DECLARE @ActivityType_DIGITALWHITEBOARD INT = 1
		DECLARE @ActivityType_ASSIGNMENT INT = 2
		DECLARE @ActivityType_QUIZ INT = 3 
		DECLARE @ActivityType_VIDEO INT = 8
		DECLARE @ActivityType_INTERACTIVE INT = 9
		DECLARE @ActivityType_FLASHCARD INT = 12
	
		--DROP TABLE IF EXISTS #tempActivityDetails	

		CREATE TABLE #tempActivityDetails
		(
			Activity_ID INT,
			Activity_Type INT
		)

		IF(@moduleActivityIds IS NOT NULL AND @moduleActivityIds <> '')
		BEGIN
			DECLARE @QuizActivityIds NVARCHAR(MAX) = ''
			DECLARE @AssignmentActivityIds NVARCHAR(MAX) = ''
			DECLARE @FlashCardActivityIds NVARCHAR(MAX) = ''
			DECLARE @VideoActivityIds NVARCHAR(MAX) = ''
			DECLARE @DocumentActivityIds NVARCHAR(MAX) = ''
			DECLARE @InteractiveActivityIds NVARCHAR(MAX) = ''
			DECLARE @whereConditionForActivity_Id NVARCHAR(MAX)      
		
			INSERT INTO #tempActivityDetails
			SELECT Activities.Activity_ID, Activities.Activity_Type_ID 
				FROM Activities WHERE Activities.Activity_ID IN (SELECT Value from STRING_SPLIT(@moduleActivityIds,','))

			SET @QuizActivityIds = (SELECT DISTINCT STRING_AGG(Activity_ID,',') FROM #tempActivityDetails WHERE Activity_Type = @ActivityType_QUIZ)
			SET @AssignmentActivityIds = (SELECT DISTINCT STRING_AGG(Activity_ID,',')  FROM #tempActivityDetails WHERE Activity_Type = @ActivityType_ASSIGNMENT)
			SET @FlashCardActivityIds = (SELECT DISTINCT STRING_AGG(Activity_ID,',')  FROM #tempActivityDetails WHERE Activity_Type = @ActivityType_FLASHCARD)
			SET @VideoActivityIds = (SELECT DISTINCT STRING_AGG(Activity_ID,',')  FROM #tempActivityDetails WHERE Activity_Type = @ActivityType_VIDEO)
			SET @DocumentActivityIds = (SELECT DISTINCT STRING_AGG(Activity_ID,',')  FROM #tempActivityDetails WHERE Activity_Type = @ActivityType_DIGITALWHITEBOARD)
			SET @InteractiveActivityIds = (SELECT DISTINCT STRING_AGG(Activity_ID,',')  FROM #tempActivityDetails WHERE Activity_Type = @ActivityType_INTERACTIVE)
			
			IF(@QuizActivityIds IS NOT NULL AND @QuizActivityIds <> '') 
				EXEC DeleteQuizActivities @QuizActivityIds
			IF(@AssignmentActivityIds IS NOT NULL AND @AssignmentActivityIds <> '') 
				EXEC DeleteAssignmentActivities @AssignmentActivityIds
			IF(@FlashCardActivityIds IS NOT NULL AND @FlashCardActivityIds <> '') 
				EXEC DeleteFlashCardActivities @FlashCardActivityIds
			IF(@VideoActivityIds IS NOT NULL AND @VideoActivityIds <> '') 
				EXEC DeleteVideoActivities @VideoActivityIds
			IF(@DocumentActivityIds IS NOT NULL AND @DocumentActivityIds <> '') 
				EXEC DeleteDocumentActivities @DocumentActivityIds
			IF(@InteractiveActivityIds IS NOT NULL AND @InteractiveActivityIds <> '') 
				EXEC DeleteInteractiveActivities @InteractiveActivityIds

			--For All ActivityIds		
			SET @whereConditionForActivity_Id = 'WHERE Activity_Id IN (' + @moduleActivityIds +')'
			EXEC DeleteLearnerActivityAnalytics @moduleActivityIds
			
			EXEC InsertToDeletedTable 'Module_Activities_Mapping',@whereConditionForActivity_Id;      
			DELETE Module_Activities_Mapping FROM Module_Activities_Mapping INNER JOIN #tempActivityDetails
					ON #tempActivityDetails.Activity_ID = Module_Activities_Mapping.Activity_ID

			EXEC InsertToDeletedTable 'Activities',@whereConditionForActivity_Id;  
			DELETE Activities FROM Activities INNER JOIN #tempActivityDetails
					ON #tempActivityDetails.Activity_ID = Activities.Activity_ID
		END
	 COMMIT TRANSACTION      
	END TRY      
	BEGIN CATCH      
	 IF(@@TRANCOUNT > 0)      
	  ROLLBACK TRANSACTION;      
	 THROW      
	END CATCH    
END

GO
  
---- End of Script 14


SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE OR ALTER PROCEDURE [dbo].[DeleteModuleBatches]    
 @moduleBatchIds NVARCHAR(MAX)
AS  
BEGIN            
	BEGIN TRY      
	 BEGIN TRANSACTION      
		IF(@moduleBatchIds IS NOT NULL AND @moduleBatchIds <> '')
		BEGIN
			DECLARE @whereConditionForBatch_Id NVARCHAR(MAX)      
			SET @whereConditionForBatch_Id = 'WHERE Batch_Id IN (' + @moduleBatchIds +')'
			
			--DROP TABLE IF EXISTS #tempBatches	

			CREATE TABLE #tempBatches
			(
				Batch_ID INT
			)
		
			INSERT INTO #tempBatches
				SELECT Value FROM STRING_SPLIT(@moduleBatchIds, ',')

			--DROP TABLE IF EXISTS #tempFileAttachments	

			CREATE TABLE #tempFileAttachments
			(
				Attachment_Id INT
			)
		
			INSERT INTO #tempFileAttachments
				SELECT DISTINCT fileAttachments.Attachment_Id FROM File_Attachments fileAttachments INNER JOIN #tempBatches ON
			fileAttachments.Attachment_Context_Id = #tempBatches.Batch_Id AND fileAttachments.Attachment_Context_Type = 7--BATCH_ATTACHMENT
			
			DECLARE @fileAttachmentIds NVARCHAR(MAX)	
			SET @fileAttachmentIds =
			(
				SELECT DISTINCT STRING_AGG(Attachment_Id,',') FROM #tempFileAttachments 
			)		

			DECLARE @whereConditionForFileAttachments_Id NVARCHAR(MAX)      
			SET @whereConditionForFileAttachments_Id = 'WHERE Attachment_Id IN (' + @fileAttachmentIds +')'
		
			EXEC InsertToDeletedTable 'Module_Batch_Instructors',@whereConditionForBatch_Id;      
			DELETE Module_Batch_Instructors FROM Module_Batch_Instructors INNER JOIN #tempBatches ON #tempBatches.Batch_ID = Module_Batch_Instructors.Batch_ID
			
			EXEC InsertToDeletedTable 'Batch_Sessions',@whereConditionForBatch_Id;      
			DELETE batchSessions FROM Batch_Sessions batchSessions INNER JOIN #tempBatches ON #tempBatches.Batch_ID = batchSessions.Batch_ID

			EXEC InsertToDeletedTable 'File_Attachment_Pages',@whereConditionForFileAttachments_Id;      
			DELETE fileAttachmentPages FROM File_Attachment_Pages fileAttachmentPages INNER JOIN #tempFileAttachments ON
			fileAttachmentPages.Attachment_Id = #tempFileAttachments.Attachment_Id

			EXEC InsertToDeletedTable 'File_Attachments',@whereConditionForFileAttachments_Id;      
			DELETE fileAttachments FROM File_Attachments fileAttachments INNER JOIN #tempFileAttachments ON
			fileAttachments.Attachment_Id = #tempFileAttachments.Attachment_Id

			EXEC InsertToDeletedTable 'Module_Nomination_Invitees',@whereConditionForBatch_Id;      
			DELETE Module_Nomination_Invitees FROM Module_Nomination_Invitees INNER JOIN #tempBatches ON Module_Nomination_Invitees.Batch_ID = #tempBatches.Batch_ID	

			EXEC InsertToDeletedTable 'Module_Batches',@whereConditionForBatch_Id;      
			DELETE Module_Batches FROM Module_Batches INNER JOIN #tempBatches ON Module_Batches.Batch_ID = #tempBatches.Batch_ID		
		END	
	 COMMIT TRANSACTION      
	END TRY      
	BEGIN CATCH      
	 IF(@@TRANCOUNT > 0)      
	  ROLLBACK TRANSACTION;      
	 THROW      
	END CATCH
END

GO
---- End of Script 15


SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE OR ALTER PROCEDURE [dbo].[DeleteModuleBuzzPosts]    
 @moduleId NVARCHAR(MAX)
AS  
BEGIN   
	BEGIN TRY      
		BEGIN TRANSACTION		
				DECLARE @moduleBuzzPostIds NVARCHAR(MAX) = ''

				--Buzz
				DECLARE @BuzzContextType_BUZZ INT = 2
				DECLARE @BuzzContextType_BUZZ_COMMENT_ATTACHMENT INT = 5

				-- Related BuzzPost for the Module
				SET @moduleBuzzPostIds =
				(
					SELECT STRING_AGG(BuzzPost_Id,',') FROM BuzzPosts WHERE Buzz_Context_Id = @moduleId AND BuzzPost_Share_Type = 7
				)

				IF(@moduleBuzzPostIds IS NOT NULL AND @moduleBuzzPostIds <> '')
				BEGIN	
					--DROP TABLE IF EXISTS ##tempBuzzPostIds	

					CREATE TABLE #tempBuzzPostIds
					(
						BuzzPost_Id INT
					)
		
					INSERT INTO #tempBuzzPostIds
						SELECT Value FROM STRING_SPLIT(@moduleBuzzPostIds, ',')

					CREATE TABLE #tempFileAttachmentIds
					(
						Attachment_Id INT
					)
		
					INSERT INTO #tempFileAttachmentIds
						SELECT Attachment_Id FROM File_Attachments FileAttachments INNER JOIN #tempBuzzPostIds 
					 ON #tempBuzzPostIds.BuzzPost_Id = FileAttachments.Attachment_Context_Id WHERE 
					FileAttachments.Attachment_Context_Type IN (@BuzzContextType_BUZZ, @BuzzContextType_BUZZ_COMMENT_ATTACHMENT)

					DECLARE @File_Attachment_Ids NVARCHAR(MAX) = ''
					SET @File_Attachment_Ids =
					(
						SELECT DISTINCT STRING_AGG(Attachment_Id ,',') FROM #tempFileAttachmentIds
					)	
					DECLARE @whereConditionForFileAttachments NVARCHAR(MAX)      
					SET @whereConditionForFileAttachments = 'WHERE Attachment_Id = ' + @File_Attachment_Ids
					IF(@moduleBuzzPostIds IS NOT NULL AND @moduleBuzzPostIds <> '')
					BEGIN	
						EXEC InsertToDeletedTable 'File_Attachment_Pages',@whereConditionForFileAttachments;      
						DELETE fileAttachmentPages FROM File_Attachment_Pages fileAttachmentPages INNER JOIN #tempFileAttachmentIds
						ON #tempFileAttachmentIds.Attachment_Id = fileAttachmentPages.Attachment_Id
			
						EXEC InsertToDeletedTable 'File_Attachments',@whereConditionForFileAttachments;      
						DELETE fileAttachments FROM File_Attachments fileAttachments INNER JOIN #tempFileAttachmentIds
						ON #tempFileAttachmentIds.Attachment_Id = fileAttachments.Attachment_Id
			
					END
					
					DECLARE @whereConditionForBuzzPost_Id NVARCHAR(MAX)   					
					SET @whereConditionForBuzzPost_Id = 'WHERE BuzzPost_Id IN (' + @moduleBuzzPostIds +')'

					EXEC InsertToDeletedTable 'BuzzPost_Audience',@whereConditionForBuzzPost_Id;
					DELETE BuzzPost_Audience FROM  BuzzPost_Audience INNER JOIN #tempBuzzPostIds 
						ON #tempBuzzPostIds.BuzzPost_Id = BuzzPost_Audience.BuzzPost_Id
					
					--Commenting this as it is related to K12
					--EXEC InsertToDeletedTable 'BuzzPost_Batches',@whereConditionForBuzzPost_Id;
					--DELETE BuzzPost_Batches FROM  BuzzPost_Batches INNER JOIN #tempBuzzPostIds 
					--	ON #tempBuzzPostIds.BuzzPost_Id = BuzzPost_Batches.BuzzPost_Id

					EXEC InsertToDeletedTable 'BuzzPost_Comments',@whereConditionForBuzzPost_Id;
					DELETE BuzzPost_Comments FROM  BuzzPost_Comments INNER JOIN #tempBuzzPostIds 
						ON #tempBuzzPostIds.BuzzPost_Id = BuzzPost_Comments.BuzzPost_Id

					EXEC InsertToDeletedTable 'BuzzPost_Views',@whereConditionForBuzzPost_Id;
					DELETE BuzzPost_Views FROM  BuzzPost_Views INNER JOIN #tempBuzzPostIds 
						ON #tempBuzzPostIds.BuzzPost_Id = BuzzPost_Views.BuzzPost_Id

					EXEC InsertToDeletedTable 'BuzzPost_Attachment_Pages',@whereConditionForBuzzPost_Id;
					DELETE BuzzPost_Attachment_Pages FROM  BuzzPost_Attachment_Pages INNER JOIN #tempBuzzPostIds 
						ON #tempBuzzPostIds.BuzzPost_Id = BuzzPost_Attachment_Pages.BuzzPost_Id

					EXEC InsertToDeletedTable 'BuzzPost_Attachments',@whereConditionForBuzzPost_Id;
					DELETE BuzzPost_Attachments FROM  BuzzPost_Attachments INNER JOIN #tempBuzzPostIds 
						ON #tempBuzzPostIds.BuzzPost_Id = BuzzPost_Attachments.BuzzPost_Id					

					EXEC InsertToDeletedTable 'BuzzPosts',@whereConditionForBuzzPost_Id;
					DELETE BuzzPosts FROM  BuzzPosts INNER JOIN #tempBuzzPostIds 
						ON #tempBuzzPostIds.BuzzPost_Id = BuzzPosts.BuzzPost_Id
				END
		COMMIT TRANSACTION      
	END TRY      
	BEGIN CATCH      
	 IF(@@TRANCOUNT > 0)      
	  ROLLBACK TRANSACTION;      
	 THROW      
	END CATCH      
      
END

GO
---- End of Script 16


SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE OR ALTER PROCEDURE [dbo].[DeleteModuleDependencies]    
 @moduleId INT
AS  
	BEGIN      
      
	BEGIN TRY      
	 BEGIN TRANSACTION      

		DECLARE @moduleType INT

		--ModuleType
		DECLARE @moduleType_LIVE INT = 2
		DECLARE @moduleType_CLASSROOM INT = 4
	
		DECLARE @moduleBatchIds NVARCHAR(MAX) = ''

		DECLARE @str_moduleId NVARCHAR(20) 
		SET @str_moduleId = CAST(@moduleId AS NVARCHAR(20))

		DECLARE @whereConditionForModule_Id NVARCHAR(MAX)      
		SET @whereConditionForModule_Id = 'WHERE Module_Id = ' + @str_moduleId

		DECLARE @whereConditionForPrerequisitesModule_Id NVARCHAR(MAX)      
		SET @whereConditionForPrerequisitesModule_Id = 'WHERE Module_Id = ' + @str_moduleId  + ' OR Module_Prerequisites.Prerequesite_Module_Id = '+ @str_moduleId

		DECLARE @whereConditionForRemedialCoursesModule_Id NVARCHAR(MAX)      
		SET @whereConditionForRemedialCoursesModule_Id = 'WHERE Module_Id = ' + @str_moduleId  + ' OR Module_Remedial_Courses.Remedial_Module_Id = '+ @str_moduleId  

		DECLARE @whereConditionForLiveModule_Id NVARCHAR(MAX)      
		SET @whereConditionForLiveModule_Id = 'WHERE Live_Module_Id = ' + @str_moduleId  
				
		-- Remove module associations
		EXEC InsertToDeletedTable 'Module_Prerequisites',@whereConditionForPrerequisitesModule_Id;      
		DELETE FROM Module_Prerequisites WHERE Module_Id = @moduleId OR Module_Prerequisites.Prerequesite_Module_Id = @moduleId
	
		EXEC InsertToDeletedTable 'Module_Remedial_Courses',@whereConditionForRemedialCoursesModule_Id;      
		DELETE FROM Module_Remedial_Courses WHERE Module_Id = @moduleId OR Module_Remedial_Courses.Remedial_Module_Id = @moduleId
	
		EXEC InsertToDeletedTable 'Module_Attribute_Values',@whereConditionForModule_Id;      
		DELETE FROM Module_Attribute_Values WHERE Module_Id = @moduleId

		SELECT @moduleType = ISNULL(Module_Type, 0) FROM Modules WHERE Module_ID  = @moduleId

		IF(@moduleType_CLASSROOM = @moduleType)
		BEGIN
				DECLARE @File_Attachment_Ids NVARCHAR(MAX) = ''
				SET @File_Attachment_Ids =
				(
					SELECT DISTINCT STRING_AGG(fileAttachments.Attachment_Id ,',') FROM File_Attachments fileAttachments
					WHERE fileAttachments.Attachment_Context_Id =  @moduleId AND fileAttachments.Attachment_Context_Type = 8 
				)		

				DECLARE @whereConditionForFileAttachments NVARCHAR(MAX)      
				SET @whereConditionForFileAttachments = 'WHERE Attachment_Id = ' + @File_Attachment_Ids

				EXEC InsertToDeletedTable 'File_Attachment_Pages',@whereConditionForFileAttachments;      
				DELETE fileAttachmentPages FROM File_Attachment_Pages fileAttachmentPages WHERE fileAttachmentPages.Attachment_Id	IN (Select Value from STRING_SPLIT(@File_Attachment_Ids,','))
			
				EXEC InsertToDeletedTable 'File_Attachments',@whereConditionForFileAttachments;      
				DELETE fileAttachments FROM File_Attachments fileAttachments WHERE fileAttachments.Attachment_Id IN (Select Value from STRING_SPLIT(@File_Attachment_Ids,','))
			
				SET @moduleBatchIds =
					(
						SELECT DISTINCT STRING_AGG(Batch_ID,',') FROM Module_Batches WHERE Module_Id = @moduleId
					)
				
				IF(@moduleBatchIds IS NOT NULL AND @moduleBatchIds <> '')
					EXEC DeleteModuleBatches @moduleBatchIds
		END

		IF(@moduleType_LIVE = @moduleType)
		BEGIN
			EXEC InsertToDeletedTable 'Live_Module_Configuration',@whereConditionForLiveModule_Id;      
			DELETE FROM Live_Module_Configuration WHERE Live_Module_Id = @moduleId
		END	

		EXEC InsertToDeletedTable 'Learner_Module_Summary',@whereConditionForModule_Id;      
		DELETE FROM Learner_Module_Summary WHERE Module_Id = @moduleId
	 COMMIT TRANSACTION      
	END TRY      
	BEGIN CATCH      
	 IF(@@TRANCOUNT > 0)      
	  ROLLBACK TRANSACTION;      
	 THROW      
	END CATCH            
END

GO

  
---- End of Script 17


SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE OR ALTER PROCEDURE [dbo].[DeleteModuleEvaluations]    
 @moduleId NVARCHAR(MAX)
AS  
BEGIN   
	BEGIN TRY      
		BEGIN TRANSACTION		
				DECLARE @moduleEvaluationIds NVARCHAR(MAX) = ''
			
				-- Related Evaluations for the Module
				SET @moduleEvaluationIds =
				(
					SELECT DISTINCT STRING_AGG(Evaluation_Id,',') FROM Evaluations WHERE Evaluation_Entity_Id = @moduleId AND Evaluation_Type=1
				)

				IF(@moduleEvaluationIds IS NOT NULL AND @moduleEvaluationIds <> '')
				BEGIN	
					--DROP TABLE IF EXISTS #tempEvaluations	

					CREATE TABLE #tempEvaluations
					(
						Evaluation_Id INT
					)
		
					INSERT INTO #tempEvaluations
						SELECT Value FROM STRING_SPLIT(@moduleEvaluationIds, ',')
			
					DECLARE @whereConditionForEvaluation_Id NVARCHAR(MAX)   
					
					SET @whereConditionForEvaluation_Id = 'WHERE Evaluation_Audiences.Evaluation_Id IN (' + @moduleEvaluationIds +')'
					EXEC InsertToDeletedTable 'Evaluation_Audiences',@whereConditionForEvaluation_Id;
					DELETE Evaluation_Audiences FROM  Evaluation_Audiences INNER JOIN #tempEvaluations 
						ON #tempEvaluations.Evaluation_Id = Evaluation_Audiences.Evaluation_Id
					
					SET @whereConditionForEvaluation_Id = 'WHERE Evaluation_Runs.Evaluation_Id IN (' + @moduleEvaluationIds +')'
					EXEC InsertToDeletedTable 'Evaluation_Runs',@whereConditionForEvaluation_Id;
					DELETE Evaluation_Runs FROM Evaluation_Runs INNER JOIN #tempEvaluations 
						ON #tempEvaluations.Evaluation_Id =  Evaluation_Runs.Evaluation_Id

					SET @whereConditionForEvaluation_Id = 'WHERE Evaluation_Responses.Evaluation_Id IN (' + @moduleEvaluationIds +')'
					EXEC InsertToDeletedTable 'Evaluation_Responses',@whereConditionForEvaluation_Id;
					DELETE Evaluation_Responses FROM Evaluation_Responses INNER JOIN #tempEvaluations 
						ON #tempEvaluations.Evaluation_Id =  Evaluation_Responses.Evaluation_Id

					SET @whereConditionForEvaluation_Id = 'WHERE Evaluation_Aggregations.Evaluation_Id IN (' + @moduleEvaluationIds +')'
					EXEC InsertToDeletedTable 'Evaluation_Aggregations',@whereConditionForEvaluation_Id;
					DELETE Evaluation_Aggregations FROM Evaluation_Aggregations INNER JOIN #tempEvaluations 
						ON #tempEvaluations.Evaluation_Id = Evaluation_Aggregations.Evaluation_Id

					--Evaluation_Audiences_Import_Deleted Table missing, so skipping adding deletion part
					--SET @whereConditionForEvaluation_Id = 'WHERE Evaluation_Audiences_Import.Evaluation_Id IN (' + @moduleEvaluationIds +')'
					--EXEC InsertToDeletedTable 'Evaluation_Audiences_Import',@whereConditionForEvaluation_Id;
					DELETE Evaluation_Audiences_Import FROM Evaluation_Audiences_Import INNER JOIN #tempEvaluations 
						ON #tempEvaluations.Evaluation_Id = Evaluation_Audiences_Import.Evaluation_Id

					--Evaluation_Questions_Deleted Column Mismatch with Evaluation_Questions Table, so skipping adding deletion part
					DELETE Evaluation_Questions FROM Evaluation_Questions INNER JOIN #tempEvaluations 
						ON #tempEvaluations.Evaluation_Id = Evaluation_Questions.Evaluation_Id		

					--Evaluations_Deleted Column Mismatch with Evaluations Table, so skipping adding deletion part
					--SET @whereConditionForEvaluation_Id = 'WHERE Evaluation.Evaluation_Id IN (' + @moduleEvaluationIds +')'
					--EXEC InsertToDeletedTable 'Evaluations',@whereConditionForEvaluation_Id;  
					DELETE Evaluations FROM Evaluations INNER JOIN #tempEvaluations 
						ON #tempEvaluations.Evaluation_Id = Evaluations.Evaluation_Id
				END
		COMMIT TRANSACTION      
	END TRY      
	BEGIN CATCH      
	 IF(@@TRANCOUNT > 0)      
	  ROLLBACK TRANSACTION;      
	 THROW      
	END CATCH      
      
END

GO
---- End of Script 18


SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE OR ALTER PROCEDURE [dbo].[DeleteModuleJourneys]    
 @moduleId NVARCHAR(MAX)
AS  
BEGIN 
	BEGIN TRY      
		BEGIN TRANSACTION		
				--DROP TABLE IF EXISTS #tempJourneys
				CREATE TABLE #tempJourneys
				(
					Journey_Id INT
				)
			
				DECLARE @whereConditionForModule_Id NVARCHAR(MAX)      
				SET @whereConditionForModule_Id = 'WHERE Module_Id = ' + @moduleId

				--Delete the module from Journeys	
				INSERT INTO #tempJourneys
				Select DISTINCT Journey_Id as journeyId from Journey_Mandatory_Learning Where Learning_Item_Id = @moduleId and Learning_Item_Type = 1 
      
				DECLARE @JourneyModuleKeys NVARCHAR(MAX) = ''

				-- Related JourneyModules for the Modules
				SET @JourneyModuleKeys =
				(
					SELECT DISTINCT STRING_AGG(Journey_Module_Key,',') FROM Journey_Modules WHERE Module_ID = @moduleId
				)		

				DECLARE @whereConditionForJourneyModuleKeys NVARCHAR(MAX)      
				SET @whereConditionForJourneyModuleKeys = 'WHERE Journey_Module_Key IN (' + @JourneyModuleKeys +')'

				EXEC InsertToDeletedTable 'Journey_User_Module_Sequencing',@whereConditionForJourneyModuleKeys;  
				DELETE Journey_User_Module_Sequencing FROM Journey_User_Module_Sequencing INNER JOIN Journey_Modules 
					ON Journey_Modules.Journey_Module_Key = Journey_User_Module_Sequencing.Journey_Module_Key
					WHERE Journey_Modules.Module_ID = @moduleId

				EXEC InsertToDeletedTable 'Journey_Modules',@whereConditionForModule_Id;      
				DELETE FROM Journey_Modules WHERE Module_ID = @moduleId
			
	COMMIT TRANSACTION      
END TRY      
BEGIN CATCH      
 IF(@@TRANCOUNT > 0)      
  ROLLBACK TRANSACTION;      
 THROW      
END CATCH      
      
END

GO
---- End of Script 19


SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE OR ALTER PROCEDURE [dbo].[DeleteQuizActivities]    
 @activityIds NVARCHAR(MAX)
AS  
BEGIN            
	BEGIN TRY      
		BEGIN TRANSACTION
		IF(@activityIds IS NOT NULL AND @activityIds <> '')
			BEGIN		
				--DROP TABLE IF EXISTS #tempActivities					
				CREATE TABLE #tempActivities
				(
					Activity_ID INT
				)
				INSERT INTO #tempActivities
					SELECT Value from STRING_SPLIT(@activityIds,',')

				DECLARE @whereConditionForQuizActivity_Id NVARCHAR(MAX)      
				SET @whereConditionForQuizActivity_Id = 'WHERE Quiz_ID IN (' + @activityIds +')'

				DECLARE @whereConditionForActivity_Id NVARCHAR(MAX)      
				SET @whereConditionForActivity_Id = 'WHERE Activity_ID IN (' + @activityIds +')'
		
				DECLARE @whereConditionForGradeBook_Components NVARCHAR(MAX)      
				SET @whereConditionForGradeBook_Components = 'WHERE Component_Id IN (' + @activityIds +') AND Component_Type = 1'

				EXEC DeleteLearnerActivityAnalytics @activityIds

				EXEC InsertToDeletedTable 'GradeBook_Components',@whereConditionForGradeBook_Components;
				DELETE GradeBook_Components FROM GradeBook_Components INNER JOIN #tempActivities
					ON #tempActivities.Activity_ID = Component_Id AND Component_Type = 1

				EXEC InsertToDeletedTable 'Quiz_Participants_Past_Attempts',@whereConditionForQuizActivity_Id;
				DELETE Quiz_Participants_Past_Attempts FROM Quiz_Participants_Past_Attempts INNER JOIN #tempActivities
					ON #tempActivities.Activity_ID = Quiz_Participants_Past_Attempts.Quiz_ID

				EXEC InsertToDeletedTable 'Quiz_Participant_Answers_Past_Attempts',@whereConditionForQuizActivity_Id;
				DELETE Quiz_Participant_Answers_Past_Attempts FROM Quiz_Participant_Answers_Past_Attempts INNER JOIN #tempActivities
					ON #tempActivities.Activity_ID = Quiz_Participant_Answers_Past_Attempts.Quiz_ID

				EXEC InsertToDeletedTable 'Quiz_Participants',@whereConditionForQuizActivity_Id;
				DELETE Quiz_Participants FROM Quiz_Participants INNER JOIN #tempActivities
					ON #tempActivities.Activity_ID = Quiz_Participants.Quiz_ID

				EXEC InsertToDeletedTable 'Quiz_Participant_Answers',@whereConditionForQuizActivity_Id;
				DELETE Quiz_Participant_Answers FROM Quiz_Participant_Answers INNER JOIN #tempActivities
					ON #tempActivities.Activity_ID = Quiz_Participant_Answers.Quiz_ID

				EXEC InsertToDeletedTable 'Quiz_Question_Objects',@whereConditionForQuizActivity_Id;
				DELETE Quiz_Question_Objects FROM Quiz_Question_Objects INNER JOIN #tempActivities
					ON #tempActivities.Activity_ID = Quiz_Question_Objects.Quiz_ID
		
				EXEC InsertToDeletedTable 'Quizzes',@whereConditionForQuizActivity_Id;
				DELETE Quizzes FROM Quizzes INNER JOIN #tempActivities
					ON #tempActivities.Activity_ID = Quizzes.Quiz_ID

				EXEC InsertToDeletedTable 'Module_Activities_Mapping',@whereConditionForActivity_Id;      
				DELETE Module_Activities_Mapping FROM Module_Activities_Mapping INNER JOIN #tempActivities
					ON #tempActivities.Activity_ID = Module_Activities_Mapping.Activity_ID

				EXEC InsertToDeletedTable 'Activities',@whereConditionForActivity_Id;  
				DELETE Activities FROM Activities INNER JOIN #tempActivities
					ON #tempActivities.Activity_ID = Activities.Activity_ID
			END
		COMMIT TRANSACTION      
	END TRY      
	BEGIN CATCH      
	 IF(@@TRANCOUNT > 0)      
	  ROLLBACK TRANSACTION;      
	 THROW      
	END CATCH      
END

GO
---- End of Script 20


SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE OR ALTER PROCEDURE [dbo].[DeleteVideoActivities]    
 @activityIds NVARCHAR(MAX)
AS  
BEGIN      
	BEGIN TRY      
		BEGIN TRANSACTION
			IF(@activityIds IS NOT NULL AND @activityIds <> '')
			BEGIN		
				--DROP TABLE IF EXISTS #tempActivities					
				CREATE TABLE #tempActivities
				(
					Activity_ID INT
				)

				--DROP TABLE IF EXISTS #tempQuestions				
				CREATE TABLE #tempQuestions
				(
					Question_Id INT
				)

				INSERT INTO #tempActivities
					SELECT Value from STRING_SPLIT(@activityIds,',')

				DECLARE @QuestionIds NVARCHAR(MAX) = ''
				DECLARE @VIDEO_CONTEXT_TYPE INT = 1 

				-- Related QuestionId for the Activities
				SET @QuestionIds =
				(
					SELECT DISTINCT STRING_AGG(Question_Id,',') FROM Question_Collection INNER JOIN #tempActivities
					ON #tempActivities.Activity_ID = Question_Context_Id AND Question_Context_Type = @VIDEO_CONTEXT_TYPE
				)		

				INSERT INTO #tempQuestions
					SELECT Value from STRING_SPLIT(@QuestionIds,',')

				DECLARE @whereConditionForActivity_Id NVARCHAR(MAX)      
				SET @whereConditionForActivity_Id = 'WHERE Activity_Id IN (' + @activityIds +')'
			
				DECLARE @whereConditionForQuestionId NVARCHAR(MAX)      
				SET @whereConditionForQuestionId = 'WHERE Question_Id IN (' + @QuestionIds +')'

				EXEC DeleteLearnerActivityAnalytics @activityIds

				EXEC InsertToDeletedTable 'Question_User_Responses',@whereConditionForQuestionId;
				DELETE Question_User_Responses FROM Question_User_Responses INNER JOIN #tempQuestions
					ON #tempQuestions.Question_Id = Question_User_Responses.Question_Id
	
				EXEC InsertToDeletedTable 'Question_Collection',@whereConditionForQuestionId;
				DELETE Question_Collection FROM Question_Collection INNER JOIN #tempQuestions
					ON #tempQuestions.Question_Id = Question_Collection.Question_Id

				EXEC InsertToDeletedTable 'Activity_View_Log',@whereConditionForActivity_Id;
				DELETE Activity_View_Log FROM Activity_View_Log INNER JOIN #tempActivities
					ON #tempActivities.Activity_ID = Activity_View_Log.Activity_Id
				
				EXEC InsertToDeletedTable 'Document_Activity_Details',@whereConditionForActivity_Id;    
				DELETE Document_Activity_Details FROM Document_Activity_Details INNER JOIN #tempActivities
					ON #tempActivities.Activity_ID = Document_Activity_Details.Activity_Id

				EXEC InsertToDeletedTable 'Document_Activity_Pages',@whereConditionForActivity_Id;    
				DELETE Document_Activity_Pages FROM Document_Activity_Pages INNER JOIN #tempActivities
					ON #tempActivities.Activity_ID = Document_Activity_Pages.Activity_Id		
				
				EXEC InsertToDeletedTable 'Module_Activities_Mapping',@whereConditionForActivity_Id;      
				DELETE Module_Activities_Mapping FROM Module_Activities_Mapping INNER JOIN #tempActivities
					ON #tempActivities.Activity_ID = Module_Activities_Mapping.Activity_ID

				EXEC InsertToDeletedTable 'Activities',@whereConditionForActivity_Id;  
				DELETE #tempActivities FROM Activities INNER JOIN #tempActivities
					ON #tempActivities.Activity_ID = Activities.Activity_ID
			END
		COMMIT TRANSACTION      
	END TRY      
	BEGIN CATCH      
	 IF(@@TRANCOUNT > 0)      
	  ROLLBACK TRANSACTION;      
	 THROW      
	END CATCH    
END

GO
---- End of Script 21


SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE OR ALTER PROCEDURE [dbo].[GetModuleDetails]    
 @moduleId INT
AS  
      
BEGIN      
	--ModuleState
	DECLARE @moduleState_DRAFT INT = 1

	--ModuleType
	DECLARE @moduleType_LIVE INT = 2
	DECLARE @moduleType_CLASSROOM INT = 4

	--ContextType
	DECLARE @ContextType_MODULE_ATTACHMENT INT = 8
	DECLARE @ContextType_BATCH_ATTACHMENT INT = 7

	--ActivityType
	DECLARE @ActivityType_DIGITALWHITEBOARD INT = 1
	DECLARE @ActivityType_ASSIGNMENT INT = 2
	DECLARE @ActivityType_QUIZ INT = 3 
	DECLARE @ActivityType_VIDEO INT = 8
	DECLARE @ActivityType_INTERACTIVE INT = 9
	DECLARE @ActivityType_FLASHCARD INT = 12

	--Buzz
	DECLARE @BuzzContextType_BUZZ INT = 2
	DECLARE @BuzzContextType_BUZZ_COMMENT_ATTACHMENT INT = 5

	CREATE TABLE #tempActivityDetails
	(
		Activity_ID INT,
		Activity_Type INT
	)

	CREATE TABLE #tempBuzzPostDetails
	(
		BuzzPost_Id INT
	)

	DECLARE @moduleReopened BIT = 0
	DECLARE @moduleType INT
	DECLARE @moduleState INT

	SELECT @moduleType = Module_Type,
		   @moduleState = Module_State, 
		   @moduleReopened = CASE WHEN Module_Metadata IS NOT NULL AND ISJSON(Module_Metadata) > 0 THEN CAST(ISNULL(JSON_VALUE(Module_Metadata,'$.isReopened'),0) AS BIT) 
								  ELSE 0  END 
	FROM Modules WHERE Module_ID  = @moduleId

	IF(@moduleState <> @moduleState_DRAFT OR @moduleReopened = 1 OR @moduleType IN (@moduleType_LIVE, @moduleType_CLASSROOM))
	BEGIN 	
		SELECT CASE WHEN EXISTS (SELECT Module_Id FROM Module_Batches WHERE Module_ID = @moduleId) THEN 1 ELSE 0 END as hasModuleBatches 

		SELECT Orginal_File_Url as url FROM File_Attachments 
				WHERE Attachment_Context_Type = @ContextType_MODULE_ATTACHMENT AND Attachment_Context_ID = @moduleId
				AND Orginal_File_Url is not NULL AND Orginal_File_Url <> ''
		UNION
		SELECT Orginal_File_Url as url FROM File_Attachments INNER JOIN Module_Batches
				ON File_Attachments.Attachment_Context_Id = Module_Batches.Batch_Id AND MODULE_ID = @moduleId
				WHERE Attachment_Context_Type = @ContextType_BATCH_ATTACHMENT
				AND Orginal_File_Url is not NULL AND Orginal_File_Url <> ''	
	
		SELECT Module_SessionRecord_Id as SessionRecordId from Batch_Sessions WHERE Batch_Sessions.MODULE_ID = @moduleId

		SELECT User_Id as userId from MODULE_AUDIENCES WHERE Module_Id = @moduleId
	END
	INSERT INTO #tempActivityDetails
		SELECT Activities.Activity_ID, Activities.Activity_Type_ID 
				FROM Activities INNER JOIN Module_Activities_Mapping 
				ON Activities.Activity_ID = Module_Activities_Mapping.Activity_ID AND Module_Activities_Mapping.Module_ID = @moduleId

	SELECT Original_File_Url as documentURL from Document_Activity_Details DocumentActivityDetails INNER JOIN #tempActivityDetails 
		 ON #tempActivityDetails.Activity_ID = DocumentActivityDetails.Activity_Id AND
			#tempActivityDetails.Activity_Type IN (@ActivityType_VIDEO, @ActivityType_DIGITALWHITEBOARD, @ActivityType_FLASHCARD) WHERE Original_File_Url IS NOT NULL AND Original_File_Url <> ''

	SELECT Page_URL as pageURL FROM Document_Activity_Pages DocumentActivityPages INNER JOIN #tempActivityDetails 
		 ON #tempActivityDetails.Activity_ID = DocumentActivityPages.Activity_Id AND
			#tempActivityDetails.Activity_Type IN (@ActivityType_VIDEO, @ActivityType_DIGITALWHITEBOARD, @ActivityType_FLASHCARD) WHERE Page_URL IS NOT NULL AND Page_URL <> ''

	SELECT FlashCardPageItems.Item_Media_Resource as itemMediaResource FROM FlashCard_Page_Items FlashCardPageItems INNER JOIN #tempActivityDetails 
		 ON #tempActivityDetails.Activity_ID = FlashCardPageItems.FlashCard_Activity_Id WHERE 
			Item_Media_Resource IS NOT NULL AND Item_Media_Resource <> ''

	INSERT INTO #tempBuzzPostDetails
		SELECT BuzzPost_Id FROM BuzzPosts WHERE Buzz_Context_Id = @moduleId AND BuzzPost_Share_Type = 7
		
	SELECT BuzzPost_Id as buzzpostIds FROM #tempBuzzPostDetails

	SELECT Comment_Id as buzzpostCommentIds FROM #tempBuzzPostDetails INNER JOIN BuzzPost_Comments 
		ON #tempBuzzPostDetails.BuzzPost_Id = BuzzPost_Comments.BuzzPost_Id

	SELECT BuzzPostAttachments.Orginal_File_Url as BuzzPostfileurl FROM BuzzPost_Attachments BuzzPostAttachments INNER JOIN #tempBuzzPostDetails 
		 ON #tempBuzzPostDetails.BuzzPost_Id = BuzzPostAttachments.BuzzPost_Id WHERE 
			Orginal_File_Url IS NOT NULL AND Orginal_File_Url <> ''

	SELECT BuzzPostAttachmentPages.Page_Url as BuzzPostpageurl FROM BuzzPost_Attachment_Pages BuzzPostAttachmentPages INNER JOIN #tempBuzzPostDetails 
		 ON #tempBuzzPostDetails.BuzzPost_Id = BuzzPostAttachmentPages.BuzzPost_Id WHERE 
			Page_Url IS NOT NULL AND Page_Url <> ''

	SELECT FileAttachments.Orginal_File_Url as BuzzPostattachfileurl, FileAttachments.Attachment_MetaData as AttachmentMetaData FROM File_Attachments FileAttachments INNER JOIN #tempBuzzPostDetails 
		 ON #tempBuzzPostDetails.BuzzPost_Id = FileAttachments.Attachment_Context_Id WHERE 
		FileAttachments.Attachment_Context_Type IN (@BuzzContextType_BUZZ, @BuzzContextType_BUZZ_COMMENT_ATTACHMENT)

	SELECT Activity_ID as activityId FROM #tempActivityDetails WHERE Activity_Type = @ActivityType_ASSIGNMENT

END

  
GO
---- End of Script 22


CREATE OR ALTER FUNCTION [dbo].[GetTimeSpentQuery](@inputJson NVARCHAR(MAX))  
RETURNS NVARCHAR(MAX)  
AS  
BEGIN  
  

-- @fetchType 1 = Pagination Details, 2 = Results  
DECLARE @fetchType INT   
DECLARE @moduleType INT 
DECLARE @activityType INT   
DECLARE @provider INT   
DECLARE @offset INT   
DECLARE @fetchCount INT 
DECLARE @orderBy NVARCHAR(50)   
DECLARE @orderByType NVARCHAR(50)  
DECLARE @fromTimePeriod DATETIME  
DECLARE @toTimePeriod DATETIME   
DECLARE @whereQuery nvarchar(max)  
DECLARE @isReport bit 
DECLARE @includeTotalCount bit 
DECLARE @timezoneOffsetInMins int  
DECLARE @isudFilter int   
DECLARE @hasUserFilter int  

SET @fetchType = JSON_VALUE(@inputJson, '$.fetchType')
SET @moduleType = JSON_VALUE(@inputJson, '$.moduleType')
SET @activityType = JSON_VALUE(@inputJson, '$.activityType')
SET @provider = JSON_VALUE(@inputJson, '$.provider')
SET @offset = JSON_VALUE(@inputJson, '$.offset')
SET @fetchCount = JSON_VALUE(@inputJson, '$.fetchCount')
SET @orderBy = JSON_VALUE(@inputJson, '$.orderBy')
SET @orderByType = JSON_VALUE(@inputJson, '$.orderByType')
SET @fromTimePeriod = JSON_VALUE(@inputJson, '$.fromTimePeriod')
SET @toTimePeriod = JSON_VALUE(@inputJson, '$.toTimePeriod')
SET @whereQuery = JSON_VALUE(@inputJson, '$.whereQuery')
SET @isReport = JSON_VALUE(@inputJson, '$.isReport')
SET @includeTotalCount = JSON_VALUE(@inputJson, '$.includeTotalCount')
SET @timezoneOffsetInMins = JSON_VALUE(@inputJson, '$.timezoneOffsetInMins')
SET @isudFilter = JSON_VALUE(@inputJson, '$.isudfFilter')
SET @hasUserFilter = JSON_VALUE(@inputJson, '$.hasUserFilter')

DECLARE @spSelectColumns NVARCHAR(MAX)  
DECLARE @spQuery NVARCHAR(MAX) 
DECLARE @iltQuery NVARCHAR(MAX)   
DECLARE @iltPrePostQuery NVARCHAR(MAX)   
DECLARE @moocQuery NVARCHAR(MAX)   
DECLARE @artifactQuery  NVARCHAR(MAX)  
DECLARE @userIdsFilterQuery nvarchar(max) 
declare @ManagerHeaderColumnName AS nvarchar(max);
declare @ManagerHeaderColumnUserName AS nvarchar(max);

SET @userIdsFilterQuery  = '';
SET @spQuery = ''  
SET @iltQuery = ''
SET @iltPrePostQuery = ''
SET @moocQuery = '' 
SET @artifactQuery = '' 

DECLARE @Query NVARCHAR(MAX)  
DECLARE @udfSummaryColumnName NVARCHAR(MAX)  
DECLARE @udfSummaryFields NVARCHAR(MAX)  
DECLARE @isUdfOrderBy BIT   
DECLARE @managerColumnName nvarchar(max)  
DECLARE @managerColumnUserName nvarchar(max)  
DECLARE @ColumnEncrytpionEnabled BIT
SET @ColumnEncrytpionEnabled = (SELECT JSON_VALUE(Setting_Value,'$.piiDataEncyrpted') From Application_Settings Where Setting_Id = 41)

SELECT @udfSummaryColumnName = ISNULL(@udfSummaryColumnName + ',','')   
        + columnName  
FROM (SELECT Field_Id, case when Field_Type = 'String' then 'MAX(Field_Value_' + cast(Field_ID as varchar(10)) else 'MAX(List_Item_Value_' + cast(Field_ID as varchar(10)) end + ') as [' + IIF(ISNULL(@isReport,0) = 0, REPLACE(Field_Name,' ','_'),Field_Name
) + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames  
  


SELECT @udfSummaryFields = ISNULL(@udfSummaryFields + ',','')   
        + columnName  
FROM (SELECT Field_Id, IIF(ISNULL(@isReport,0) = 0, REPLACE(Field_Name,' ','_'),Field_Name) as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames  
  
IF EXISTS(select value from string_split(@udfSummaryFields,',') where value = @orderBy)  
    SET @isUdfOrderBy = 1  

IF @isReport = 1  
BEGIN  
	 SELECT @ManagerHeaderColumnName = ISNULL(@ManagerHeaderColumnName + ',', '') + managerHeaderColumnName
				FROM   (SELECT '(select Display_Name from Users where User_Id = MAX(#tblUserManagerMapping.[' + Manager_Type_Name + ' User Id])) as [' + Manager_Type_Name + ']' AS managerHeaderColumnName
						FROM   Manager_Type_Definitions) AS columnNames;
	SELECT @ManagerHeaderColumnUserName = ISNULL(@ManagerHeaderColumnUserName + ',', '') + managerColumnUserName
				FROM   (SELECT '(select User_Name from Users where User_Id = MAX(#tblUserManagerMapping.[' + Manager_Type_Name + ' User Id])) as [' + Manager_Type_Name + ' User Id]' AS managerColumnUserName
						FROM   Manager_Type_Definitions) AS columnNames;
END  
  
declare @moduleTerminology VARCHAR(300) 
declare @artifactTerminology VARCHAR(300)
declare @spTerminology VARCHAR(300)
declare @iltTerminology VARCHAR(300)    
declare @moocTerminology VARCHAR(300)   
declare @batchTerminology VARCHAR(300) 

SET @moduleTerminology = (select SingularForm from Terminology_View where ItemIdentifier = 'term_module' and Language = 'en')  
SET @artifactTerminology = (select SingularForm from Terminology_View where ItemIdentifier = 'term_artefact' and Language = 'en')  
SET @spTerminology = (select SingularForm from Terminology_View where ItemIdentifier = 'term_selfpaced_module' and Language = 'en')  
SET @iltTerminology = (select SingularForm from Terminology_View where ItemIdentifier = 'term_classroom_module' and Language = 'en')    
SET @moocTerminology = (select SingularForm from Terminology_View where ItemIdentifier = 'term_mooc_module' and Language = 'en')    
SET @batchTerminology = 'Batch' 

  
declare @activityTypeHeaderAlias VARCHAR(300) 
declare @activityNameHeaderAlias VARCHAR(300)
declare @providerHeaderAlias VARCHAR(300) 
declare @moduleTypeHeaderAlias VARCHAR(300) 
declare @moduleNameHeaderAlias VARCHAR(300)
declare @activityStatusHeaderAlias VARCHAR(300) 
declare @durationHeaderAlias VARCHAR(300) 
declare @enrolledOnHeaderAlias VARCHAR(300) 
declare @completedOnHeaderAlias VARCHAR(300) 
declare @languageHeaderAlias VARCHAR(300)
declare @userIdAlias VARCHAR(300)
declare @userNameAlias VARCHAR(300) 
declare @emailAlias VARCHAR(300) 
declare @userStatusAlias VARCHAR(300) 

SET @activityTypeHeaderAlias = iif(@isReport = 1, '[Activity Type]', 'activityType')  
SET @activityNameHeaderAlias = iif(@isReport = 1, '[Activity Name]', 'activityName')  
SET @providerHeaderAlias = iif(@isReport = 1, '[Provider]', 'provider')  
SET @moduleTypeHeaderAlias = iif(@isReport = 1, '[' + @moduleTerminology + ' Type]', 'moduleType')  
SET @moduleNameHeaderAlias = iif(@isReport = 1, '[' + @moduleTerminology + ' Name]', 'moduleName')  
SET @activityStatusHeaderAlias = iif(@isReport = 1, '[Activity Status]', 'activityStatus')  
SET @durationHeaderAlias = iif(@isReport = 1, '[Duration (mins)]', 'duration')  
SET @enrolledOnHeaderAlias = iif(@isReport = 1, '[Enrolled On]', 'enrolledOn')  
SET @completedOnHeaderAlias = iif(@isReport = 1, '[Completed On]', 'completedOn')  
SET @languageHeaderAlias = iif(@isReport = 1, '[Language]', 'language')  
SET @userIdAlias = iif(@isReport = 1, '[User ID]', 'userId')  
SET @userNameAlias = iif(@isReport = 1, '[User Name]', 'userName')  
SET @emailAlias = iif(@isReport = 1, '[Email]', 'email')  
SET @userStatusAlias = iif(@isReport = 1, '[User Status]', 'userStatus')  


DECLARE @isArtifactAvailable bit 
SET @isArtifactAvailable  = iif(exists (select 1 from Application_Settings where Setting_Id = 44 and JSON_VALUE(Setting_Value, '$.artifactModuleConfig.enabled') = 'true'), 1, 0);  

declare @userDetailsColumns nvarchar(max)
declare @dummySelectQuery nvarchar(max) 
SET @userDetailsColumns = '' ;
SET @dummySelectQuery = '' ;


	set @userDetailsColumns = N'
		 null ' + iif(@isReport = 1, '[User ID]', 'userId') + ',
		 null  ' + iif(@isReport = 1, '[User Name]', 'userName') + ',
		 null ' + iif(@isReport = 1, '[Email]', 'email') + ',
		 null  ' + iif(@isReport = 1, '[User Status]', 'userStatus') + '
	'

	set @dummySelectQuery = N' 
		select top 0 
			' + @userDetailsColumns + '
			' + IIF(@managerColumnName is not null, ',' + @managerColumnName,'') + '
			' + IIF(@managerColumnUserName is not null, ',' + @managerColumnUserName,'') + ',
			null ' + @languageHeaderAlias + ',
			null ' + @moduleNameHeaderAlias + ',
			null ' + @moduleTypeHeaderAlias + ',
			null ' + @providerHeaderAlias +',
			null ' + @activityTypeHeaderAlias + ',
			null ' + @activityNameHeaderAlias + ',
			null ' + @activityStatusHeaderAlias + ',
			null ' + @durationHeaderAlias + ',
			null timeSpent,
			null ' + @enrolledOnHeaderAlias + ',
			null ' + @completedOnHeaderAlias + '
			' + iif(isnull(@udfSummaryColumnName, '') <> '', ' , ' + @udfSummaryColumnName, '') + '
		from Users
		LEFT JOIN UDF_Summary on Users.User_Id = UDF_Summary.User_Id
		' + iif(@isReport = 1, 'LEFT JOIN #tblUserManagerMapping on #tblUserManagerMapping.User_Id = Users.User_Id', '') + '
	'

IF isnull(@moduleType, 1) = 1  
BEGIN  
        SET @spSelectColumns = N'  
        ' + IIF(@fetchType = 1,'null as TotalCount,',iif(@includeTotalCount = 1 and isnull(@isReport, 0) <> 1,'MAX(TotalCount) as TotalCount','')) + '  
        ' + IIF(@fetchType = 1,'Learner_Activity_Analytics.User_Id,','') + '  
        ' + IIF(@fetchType = 1,'cast(Activities.Activity_Id as nvarchar(100)) as Entity_Id,','') + '  
        ' + IIF(@fetchType = 1,'1 as Entity_Type','') + '  
        ' + IIF(@orderBy = 'userId' or @fetchType = 2, iif((@includeTotalCount = 1 and isnull(@isReport, 0) <> 1) OR (@orderBy = 'userId' AND @fetchType = 1),',','') + 'Users.User_Name ' + @userIdAlias,'') + ' 
        ' + IIF(@orderBy = 'userName' or @fetchType = 2,',Users.Display_Name ' + @userNameAlias,'') + '  
        ' + IIF(@orderBy = 'email' or @fetchType = 2,',[Email] ' + @emailAlias,'') + '  
        ' + IIF(@orderBy = 'userStatus' or @fetchType = 2,',case  
                                            when Users.User_Status = 1 then  
                                                ''Active''  
                                            when Users.User_Status = 2 then  
                                                ''Inactive''  
                                            when Users.User_Status = 3 then  
                                                ''Locked''  
                                            when Users.User_Status = 4 then  
                                                ''Guest''  
                                            else ''Unknown''  
                                        end as  ' + @userStatusAlias,'') + '  
		' + IIF(@fetchType = 2 and @isReport = 1 and ISNULL(@ManagerHeaderColumnName,'') <> '', ',' + @ManagerHeaderColumnName , '') + '
		' + IIF(@fetchType = 2 and @isReport = 1 and ISNULL(@ManagerHeaderColumnUserName,'') <> '', ',' + @ManagerHeaderColumnUserName , '') +  '
        ' + IIF(@orderBy = 'language' or @fetchType = 2, ',isnull(Constants_Language.Language_Name, ''English'') ' + @languageHeaderAlias ,'') + '  
        ' + IIF(@orderBy = 'moduleName' or @fetchType = 2,',Modules.Module_Name ' + @moduleNameHeaderAlias,'') + '  
        ' + IIF(@orderBy = 'moduleType' or @fetchType = 2,',''' + @spTerminology + ''' ' + @moduleTypeHeaderAlias,'') + '  
        ' + IIF(@orderBy = 'provider' or @fetchType = 2,',MOOC_PARTNERS.Partner_Name ' + @providerHeaderAlias,'') + '  
        ' + IIF(@orderBy = 'activityType' or @fetchType = 2,',case   
            when Document_Activity_Details.Activity_Id is not null then  
                ''Go1 Activity''  
            else Constants_Activity_Types.Type_Name   
            end as ' + @activityTypeHeaderAlias,'') + '  
        ' + IIF(@orderBy = 'activityName' or @fetchType = 2,',Activities.Activity_Name ' + @activityNameHeaderAlias,'') + '  
        ' + IIF(@orderBy = 'activityStatus' or @fetchType = 2,',case when Learner_Activity_Completion.Is_Complete = 1   
        then ''Completed''  
        else ''In Progress''  
        end as ' + @activityStatusHeaderAlias,'') + '  
        ' + IIF(@orderBy = 'duration' or @fetchType = 2,',CAST(Activities.Estimated_Duration/60.0 as decimal(18,2)) as ' + @durationHeaderAlias,'') + '  
          
        ' + IIF((@orderBy = 'timeSpent' or @fetchType = 2) and ISNULL(@isReport,0) <> 1,',cast(dbo.MinOfTwo(  
            sum(DATEDIFF(second, Learner_Activity_Analytics.start_time, Learner_Activity_Analytics.end_time)),   
            2 * MAX(Activities.Estimated_Duration)  
        ) / 60.0 as decimal(18,2)) timeSpent','') + '  
		' +  IIF((@orderBy = 'timeSpent' or @fetchType = 2) and ISNULL(@isReport,0) = 1,',IIF(cast(dbo.MinOfTwo(  
            sum(DATEDIFF(second, Learner_Activity_Analytics.start_time, Learner_Activity_Analytics.end_time)),   
            2 * MAX(Activities.Estimated_Duration)  
        ) / 60.0 as decimal(18,2)) between 0.01 and 0.99,''< 1 Minute'',cast(cast(dbo.MinOfTwo(  
            sum(DATEDIFF(second, Learner_Activity_Analytics.start_time, Learner_Activity_Analytics.end_time)),   
            2 * MAX(Activities.Estimated_Duration)  
        ) / 60.0 as decimal(18,2)) as nvarchar(150))) [Time Spent (mins)]','') + '   
        ' + IIF(@orderBy = 'enrolledOn' or @fetchType = 2,',cast(SWITCHOFFSET(Activity_Audiences.start_time, ' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') as Datetime) ' + @enrolledOnHeaderAlias,'') + '  
        ' + IIF(@orderBy = 'completedOn' or @fetchType = 2,',cast(SWITCHOFFSET(Learner_Activity_Completion.Completed_On, ' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') as Datetime) ' + @completedOnHeaderAlias,'') + '  
        ' + iif((@isUdfOrderBy = 1 or @fetchType = 2) and isnull(@udfSummaryColumnName, '') <> '', ' , ' + @udfSummaryColumnName, '') + '  
        '  
  
        set @spQuery = N'               
        select  
            ' + @spSelectColumns + '  
        from   
        ' + IIF(@fetchType = 1,'Learner_Activity_Analytics','#tblEntities inner join Learner_Activity_Analytics on #tblEntities.User_Id = Learner_Activity_Analytics.User_Id and #tblEntities.Entity_Id = Learner_Activity_Analytics.Activity_Id and Entity_Type = 1') + '  
        inner join Module_Activities_Mapping on  Module_Activities_Mapping.Activity_ID = Learner_Activity_Analytics.Activity_Id  
        inner join Activities on Activities.Activity_Id = Learner_Activity_Analytics.Activity_Id  
        inner join Modules on Modules.Module_ID = Module_Activities_Mapping.Module_Id  
         
        ' + IIF(@orderBy = 'activityType' or @fetchType = 2,'inner join Constants_Activity_Types on Constants_Activity_Types.Type_Id = Activities.Activity_Type_Id','') + '  
        ' + IIF(@orderBy in ('activityStatus','completedOn') or @fetchType = 2,'left join Learner_Activity_Completion on Learner_Activity_Completion.Activity_Id = Learner_Activity_Analytics.Activity_Id and Learner_Activity_Completion.User_Id = Learner_Activity_Analytics.User_Id','') + '  
        ' + IIF(@orderBy = 'language' or @fetchType = 2, 'left join Constants_Language   
            on Constants_Language.Disprz_Language_Code in (  
                iif(isjson(Module_Activities_Mapping.Mapping_Meta_Data) = 1, json_value(Module_Activities_Mapping.Mapping_Meta_Data, ''$.contentLanguage''), null),  
                iif(isjson(Modules.Module_Metadata) = 1, json_value(Modules.Module_Metadata, ''$.language''), null)  
            )','') + '  
        ' + IIF(@orderBy = 'activityType' or @activityType is not null or @fetchType = 2,'left join Document_Activity_Details on Document_Activity_Details.Activity_Id = Learner_Activity_Analytics.Activity_Id  
            and Document_Activity_Details.file_extn=''zip''  
            and isnumeric(substring(reverse(Original_File_Url), 4, charindex(''/'', reverse(Original_File_Url)) - 4)) = 1','') + '  
        ' + IIF(@orderBy = 'provider' or @provider is not null or @fetchType = 2,'left join MOOC_PARTNERS on IIF(Modules.Module_Metadata = '''',0,cast(JSON_VALUE(Modules.Module_Metadata,''$.moduleCourseType'') as int)) = Partner_Id','') + '  
        ' + IIF(@hasUserFilter=1 or @orderBy in ('userId','userName','email','userStatus') or @isUdfOrderBy = 1 or @isudFilter = 1 or @fetchType = 2,'INNER JOIN Users on Learner_Activity_Analytics.User_Id = Users.User_Id','') + '  
        ' + IIF(@isUdfOrderBy = 1 or @isudFilter = 1 or @fetchType = 2,'LEFT JOIN UDF_Summary on Learner_Activity_Analytics.User_Id = UDF_Summary.User_Id','') + '  
        ' + iif(@fetchType = 2 and @isReport = 1, 'LEFT JOIN #tblUserManagerMapping on #tblUserManagerMapping.User_Id = Users.User_Id', '') + '  
        ' + IIF(@orderBy = 'enrolledOn' or @fetchType = 2,'cross apply (  
                select min(start_time) start_time, activity_id, user_id   
                from Learner_Activity_Analytics innerActAnalytics  
                where innerActAnalytics.Activity_Id = Learner_Activity_Analytics.Activity_Id and innerActAnalytics.User_Id = Learner_Activity_Analytics.User_Id  
                group by activity_id, user_id   
            ) Activity_Audiences ','') + '  
  
        where Learner_Activity_Analytics.start_time >= ''' + cast(@fromTimePeriod as varchar(100)) + '''  
        and Learner_Activity_Analytics.start_time <= ''' + cast(@toTimePeriod as varchar(100)) + '''  
        and Modules.Module_Type=1  
        ' + iif(  
                @activityType is not null,   
                iif(  
                    @activityType = 100,   
                    ' and Document_Activity_Details.Activity_Id is not null '  
                    , ' and Document_Activity_Details.Activity_Id is null and Activities.Activity_Type_Id = ' + cast(@activityType as varchar(50)))   
            , '') + '  
        ' + iif(@provider is not null, ' and MOOC_PARTNERS.Partner_Id = ' + cast(@provider as nvarchar(50)), '') + '  
        ' + iif(@whereQuery <> '', ' and ', '') + @whereQuery + '  
        group by   
            Learner_Activity_Analytics.User_Id,  
            Activities.Activity_ID  
            ' + IIF(@orderBy = 'activityName' or @fetchType = 2,',Activities.Activity_Name','') + '  
            ' + IIF(@orderBy in ('duration','timeSpent') or @fetchType = 2,',Activities.Estimated_Duration','') + '  
            ' + IIF(@orderBy = 'moduleName' or @fetchType = 2,',Modules.Module_Name','') + '   
            ' + IIF(@orderBy = 'activityType' or @fetchType = 2,',Document_Activity_Details.Activity_Id','') + '  
            ' + IIF(@orderBy = 'activityType' or @fetchType = 2,',Constants_Activity_Types.Type_Name','') + '  
            ' + IIF(@orderBy = 'language' or @fetchType = 2, ',Constants_Language.Language_Name','') + '  
            ' + IIF(@orderBy = 'provider' or @fetchType = 2,',MOOC_PARTNERS.Partner_Name','') + '  
            ' + IIF(@orderBy = 'activityStatus' or @fetchType = 2,',Learner_Activity_Completion.Is_Complete','') + '  
            ' + IIF(@orderBy = 'enrolledOn' or @fetchType = 2,',Activity_Audiences.start_time','') + '  
            ' + IIF(@orderBy = 'completedOn' or @fetchType = 2,',Learner_Activity_Completion.Completed_On','') + '  
            ' + IIF(@orderBy = 'userId' or @fetchType = 2,',Users.User_Name','') + '  
            ' + IIF(@orderBy = 'userName' or @fetchType = 2,',Users.Display_Name','') + '  
            ' + IIF(@orderBy = 'email' or @fetchType = 2,',[Email]','') + '  
            ' + IIF(@orderBy = 'userStatus' or @fetchType = 2,',Users.User_Status','') + '              
        ' 
END  
 
IF isnull(@moduleType, 4) = 4 and isnull(@activityType, 101) = 101 and @provider is null  
BEGIN  
    set @iltQuery = N'  
    select   
            ' + IIF(@fetchType = 1,'null as TotalCount,',iif(@includeTotalCount = 1 and isnull(@isReport, 0) <> 1,'MAX(TotalCount) as TotalCount','')) + '  
            ' + IIF(@fetchType = 1,'Module_Audiences.User_Id,','') + '  
            ' + IIF(@fetchType = 1,'cast(Modules.Module_Id  as nvarchar(100))as Entity_Id,','') + '  
            ' + IIF(@fetchType = 1,'4 as Entity_Type','') + '  
  
			' + IIF(@orderBy = 'userId' or @fetchType = 2, iif((@includeTotalCount = 1 and isnull(@isReport, 0) <> 1) OR (@orderBy = 'userId' AND @fetchType = 1),',','') + 'Users.User_Name ' + @userIdAlias,'') + '  
            ' + IIF(@orderBy = 'userName' or @fetchType = 2,',Users.Display_Name ' + @userNameAlias,'') + '  
            ' + IIF(@orderBy = 'email' or @fetchType = 2,',[Email] ' + @emailAlias,'') + '  
            ' + IIF(@orderBy = 'userStatus' or @fetchType = 2,',case  
                                                when Users.User_Status = 1 then  
                                                    ''Active''  
                                                when Users.User_Status = 2 then  
                                                    ''Inactive''  
                                                when Users.User_Status = 3 then  
                                                    ''Locked''  
                                                when Users.User_Status = 4 then  
                                                    ''Guest''  
                                                else ''Unknown''  
                                            end as  ' + @userStatusAlias,'') + '  
			' + IIF(@fetchType = 2 and @isReport = 1 and ISNULL(@ManagerHeaderColumnName,'') <> '', ',' + @ManagerHeaderColumnName , '') + '
			' + IIF(@fetchType = 2 and @isReport = 1 and ISNULL(@ManagerHeaderColumnUserName,'') <> '', ',' + @ManagerHeaderColumnUserName , '') +  + '
            ' + IIF(@orderBy = 'language' or @fetchType = 2, ',''English'' ' + @languageHeaderAlias,'') + '  
            ' + IIF(@orderBy = 'moduleName' or @fetchType = 2,',Modules.Module_Name ' + @moduleNameHeaderAlias,'') + '  
            ' + IIF(@orderBy = 'moduleType' or @fetchType = 2,',''' + @iltTerminology + ''' ' + @moduleTypeHeaderAlias,'') + '  
            ' + IIF(@orderBy = 'provider' or @fetchType = 2,',null ' + @providerHeaderAlias,'') + '  
            ' + IIF(@orderBy = 'activityType' or @fetchType = 2,',''' + @batchTerminology + ''' ' + @activityTypeHeaderAlias,'') + '  
            ' + IIF(@orderBy = 'activityName' or @fetchType = 2,',Module_Batches.Batch_Name ' + @activityNameHeaderAlias,'') + '  
            ' + IIF(@orderBy = 'activityStatus' or @fetchType = 2,',case when (Module_Audiences.Is_Complete = 1 and Module_Audiences.Completion_Percentage > 0)  
                then ''Completed''  
                when (Module_Audiences.Is_Complete = 0 and Module_Audiences.Completion_Percentage > 0 and  Module_Audiences.Completion_Percentage < 100)  
                then ''In Progress''  
                else  
                ''Not Started''  
                end as ' + @activityStatusHeaderAlias,'') + '  
            ' + IIF(@orderBy = 'duration' or @fetchType = 2,',CAST(Modules.Module_Est_Time/60.0 as decimal(18,2)) as ' + @durationHeaderAlias,'') + '  
            ' + IIF((@orderBy = 'timeSpent' or @fetchType = 2) and ISNULL(@isReport,0) <> 1,',SUM(Cumulative_Time_Spent)  timeSpent','') + '  
			' + IIF((@orderBy = 'timeSpent' or @fetchType = 2) and ISNULL(@isReport,0) = 1,',IIF(SUM(Cumulative_Time_Spent) between 0.01 and 0.99,''< 1 Minute'',cast(SUM(Cumulative_Time_Spent) as nvarchar(150))) [Time Spent (mins)]','') + '   
            ' + IIF(@orderBy = 'enrolledOn' or @fetchType = 2,',cast(SWITCHOFFSET(Module_Audiences.Published_On, ' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') as Datetime) ' + @enrolledOnHeaderAlias,'') + '  
            ' + IIF(@orderBy = 'completedOn' or @fetchType = 2,',cast(SWITCHOFFSET(Module_Audiences.Completed_On, ' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') as Datetime) ' + @completedOnHeaderAlias,'') + '  
            ' + iif((@isUdfOrderBy = 1 or @fetchType = 2) and isnull(@udfSummaryColumnName, '') <> '', ' , ' + @udfSummaryColumnName, '') + '  
        FROM   
        ' + IIF(@fetchType = 1,'Module_Audiences','#tblEntities inner join Module_Audiences on #tblEntities.User_Id = Module_Audiences.User_Id and #tblEntities.Entity_Id = Module_Audiences.Module_Id and Entity_Type = 4') + '  
          
        INNER JOIN Modules ON Modules.Module_ID = Module_Audiences.Module_ID  
        INNER JOIN Module_Batches on Module_Batches.Module_Id = Module_Audiences.Module_ID   
            AND Module_Batches.Batch_Id = Module_Audiences.Audience_Batch_Id  
        ' + IIF(@hasUserFilter=1 or @orderBy in ('userId','userName','email','userStatus') or @isUdfOrderBy = 1 or @isudFilter = 1 or @fetchType = 2,'INNER JOIN Users on Module_Audiences.User_Id = Users.User_Id','') + '  
        ' + IIF(@isUdfOrderBy = 1 or @isudFilter = 1 or @fetchType = 2,'LEFT JOIN UDF_Summary on Users.User_Id = UDF_Summary.User_Id','') + '  
        ' + iif(@fetchType = 2 and @isReport = 1, 'LEFT JOIN #tblUserManagerMapping on #tblUserManagerMapping.User_Id = Users.User_Id', '') + '  
        WHERE Modules.Module_Type = 4  
        AND Audience_Metadata IS NOT NULL and Audience_Metadata <> ''''  
        and Module_Audiences.Is_Complete = 1  
        and Module_Batches.Batch_Start_Date >= ''' + cast(@fromTimePeriod as varchar(100)) + '''  
        and Module_Batches.Batch_Start_Date <= ''' + cast(@toTimePeriod as varchar(100)) + '''  
        ' + iif(@whereQuery <> '', ' and ', '') + @whereQuery + '  
        group by   
            Modules.Module_Id,   
            Modules.Module_Name,   
            Module_Audiences.User_Id,   
            Module_Batches.Batch_Name,  
            Modules.Module_Est_Time,  
            Module_Audiences.Is_Complete,  
            Module_Audiences.Completion_Percentage,  
            Module_Audiences.Published_On,  
            Module_Audiences.Completed_On  
            ' + IIF(@orderBy = 'userId' or @fetchType = 2,',Users.User_Name','') + '  
            ' + IIF(@orderBy = 'userName' or @fetchType = 2,',Users.Display_Name','') + '  
            ' + IIF(@orderBy = 'email' or @fetchType = 2,',[Email]','') + '  
            ' + IIF(@orderBy = 'userStatus' or @fetchType = 2,',Users.User_Status','') + '  
    '  
END  

if isnull(@moduleType, 4) = 4 and isnull(@activityType, 0) <> 100 and @provider is null
BEGIN  
     SET @spSelectColumns = N'  
        ' + IIF(@fetchType = 1,'null as TotalCount,',iif(@includeTotalCount = 1 and isnull(@isReport, 0) <> 1,'MAX(TotalCount) as TotalCount','')) + '  
        ' + IIF(@fetchType = 1,'Learner_Activity_Analytics.User_Id,','') + '  
        ' + IIF(@fetchType = 1,'cast(Learner_Activity_Analytics.Activity_Id  as nvarchar(100)) as Entity_Id,','') + '  
        ' + IIF(@fetchType = 1,'40 as Entity_Type','') + '  
        ' + IIF(@orderBy = 'userId' or @fetchType = 2, iif((@includeTotalCount = 1 and isnull(@isReport, 0) <> 1) OR (@orderBy = 'userId' AND @fetchType = 1),',','') + 'Users.User_Name ' + @userIdAlias,'') + ' 
        ' + IIF(@orderBy = 'userName' or @fetchType = 2,',Users.Display_Name ' + @userNameAlias,'') + '  
        ' + IIF(@orderBy = 'email' or @fetchType = 2,',[Email] ' + @emailAlias,'') + '  
        ' + IIF(@orderBy = 'userStatus' or @fetchType = 2,',case  
                                            when Users.User_Status = 1 then  
                                                ''Active''  
                                            when Users.User_Status = 2 then  
                                                ''Inactive''  
                                            when Users.User_Status = 3 then  
                                                ''Locked''  
                                            when Users.User_Status = 4 then  
                                                ''Guest''  
                                            else ''Unknown''  
                                        end as  ' + @userStatusAlias,'') + '  
		' + IIF(@fetchType = 2 and @isReport = 1 and ISNULL(@ManagerHeaderColumnName,'') <> '', ',' + @ManagerHeaderColumnName , '') + '
		' + IIF(@fetchType = 2 and @isReport = 1 and ISNULL(@ManagerHeaderColumnUserName,'') <> '', ',' + @ManagerHeaderColumnUserName , '') +  '
        ' + IIF(@orderBy = 'language' or @fetchType = 2, ',isnull(Constants_Language.Language_Name, ''English'') ' + @languageHeaderAlias ,'') + '  
        ' + IIF(@orderBy = 'moduleName' or @fetchType = 2,',Modules.Module_Name ' + @moduleNameHeaderAlias,'') + '  
        ' + IIF(@orderBy = 'moduleType' or @fetchType = 2,',''' + @iltTerminology + ''' ' + @moduleTypeHeaderAlias,'') + '  
        ' + IIF(@orderBy = 'provider' or @fetchType = 2,',null ' + @providerHeaderAlias,'') + '  
        ' + IIF(@orderBy = 'activityType' or @fetchType = 2,',Constants_Activity_Types.Type_Name ' + @activityTypeHeaderAlias,'') + '  
        ' + IIF(@orderBy = 'activityName' or @fetchType = 2,',Activities.Activity_Name ' + @activityNameHeaderAlias,'') + '  
        ' + IIF(@orderBy = 'activityStatus' or @fetchType = 2,',case when Learner_Activity_Completion.Is_Complete = 1 
					then ''Completed''
					else ''In Progress''
					end as ' + @activityStatusHeaderAlias,'') + '  
        ' + IIF(@orderBy = 'duration' or @fetchType = 2,',CAST(Activities.Estimated_Duration/60.0 as decimal(18,2)) as ' + @durationHeaderAlias,'') + '  
          
        ' + IIF((@orderBy = 'timeSpent' or @fetchType = 2) and ISNULL(@isReport,0) <> 1,',cast(dbo.MinOfTwo(
						sum(DATEDIFF(second, Learner_Activity_Analytics.start_time, Learner_Activity_Analytics.end_time)), 
						(2 * MAX(Activities.Estimated_Duration))
					) / 60.0 as decimal(18,2)) timeSpent','') + '  
		' +  IIF((@orderBy = 'timeSpent' or @fetchType = 2) and ISNULL(@isReport,0) = 1,',IIF(cast(dbo.MinOfTwo(  
					sum(DATEDIFF(second, Learner_Activity_Analytics.start_time, Learner_Activity_Analytics.end_time)),   
					2 * MAX(Activities.Estimated_Duration)  
				) / 60.0 as decimal(18,2)) between 0.01 and 0.99,''< 1 Minute'',cast(cast(dbo.MinOfTwo(  
					sum(DATEDIFF(second, Learner_Activity_Analytics.start_time, Learner_Activity_Analytics.end_time)),   
					2 * MAX(Activities.Estimated_Duration)  
				) / 60.0 as decimal(18,2)) as nvarchar(150))) [Time Spent (mins)]','') + '   
        ' + IIF(@orderBy = 'enrolledOn' or @fetchType = 2,',cast(SWITCHOFFSET(Activity_Audiences.start_time, ' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') as Datetime) ' + @enrolledOnHeaderAlias,'') + '  
        ' + IIF(@orderBy = 'completedOn' or @fetchType = 2,',cast(SWITCHOFFSET(Learner_Activity_Completion.Completed_On, ' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') as Datetime) ' + @completedOnHeaderAlias,'') + '  
        ' + iif((@isUdfOrderBy = 1 or @fetchType = 2) and isnull(@udfSummaryColumnName, '') <> '', ' , ' + @udfSummaryColumnName, '') + '  
        '  
  
        set @iltPrePostQuery = N'  
              
        select  
            ' + @spSelectColumns + '  
        from   
        ' + IIF(@fetchType = 1,'Learner_Activity_Analytics','#tblEntities inner join Learner_Activity_Analytics on #tblEntities.User_Id = Learner_Activity_Analytics.User_Id and #tblEntities.Entity_Id = Learner_Activity_Analytics.Activity_Id and Entity_Type = 40') + '  
        inner join Module_Activities_Mapping on  Module_Activities_Mapping.Activity_ID = Learner_Activity_Analytics.Activity_Id  
        inner join Activities on Activities.Activity_Id = Learner_Activity_Analytics.Activity_Id  
        inner join Modules on Modules.Module_ID = Module_Activities_Mapping.Module_Id  
         
        ' + IIF(@orderBy = 'activityType' or @fetchType = 2,'inner join Constants_Activity_Types on Constants_Activity_Types.Type_Id = Activities.Activity_Type_Id','') + '  
        ' + IIF(@orderBy in ('activityStatus','completedOn') or @fetchType = 2,'left join Learner_Activity_Completion on Learner_Activity_Completion.Activity_Id = Learner_Activity_Analytics.Activity_Id and Learner_Activity_Completion.User_Id = Learner_Activity_Analytics.User_Id','') + '  
        ' + IIF(@orderBy = 'language' or @fetchType = 2, 'left join Constants_Language   
            on Constants_Language.Disprz_Language_Code in (  
                iif(isjson(Module_Activities_Mapping.Mapping_Meta_Data) = 1, json_value(Module_Activities_Mapping.Mapping_Meta_Data, ''$.contentLanguage''), null),  
                iif(isjson(Modules.Module_Metadata) = 1, json_value(Modules.Module_Metadata, ''$.language''), null)  
            )','') + '
        ' + IIF(@hasUserFilter=1 or @orderBy in ('userId','userName','email','userStatus') or @isUdfOrderBy = 1 or @isudFilter = 1 or @fetchType = 2,'INNER JOIN Users on Learner_Activity_Analytics.User_Id = Users.User_Id','') + '  
        ' + IIF(@isUdfOrderBy = 1 or @isudFilter = 1 or @fetchType = 2,'LEFT JOIN UDF_Summary on Learner_Activity_Analytics.User_Id = UDF_Summary.User_Id','') + '  
        ' + iif(@fetchType = 2 and @isReport = 1, 'LEFT JOIN #tblUserManagerMapping on #tblUserManagerMapping.User_Id = Users.User_Id', '') + '  
        ' + IIF(@orderBy = 'enrolledOn' or @fetchType = 2,'cross apply (  
                select min(start_time) start_time, activity_id, user_id   
                from Learner_Activity_Analytics innerActAnalytics  
                where innerActAnalytics.Activity_Id = Learner_Activity_Analytics.Activity_Id and innerActAnalytics.User_Id = Learner_Activity_Analytics.User_Id  
                group by activity_id, user_id   
            ) Activity_Audiences ','') + '  
  
        where Learner_Activity_Analytics.start_time >= ''' + cast(@fromTimePeriod as varchar(100)) + '''  
        and Learner_Activity_Analytics.start_time <= ''' + cast(@toTimePeriod as varchar(100)) + '''  
        and Modules.Module_Type=4  
        ' + iif(@activityType is not null, ' and Activities.Activity_Type_Id = ' + cast(@activityType as varchar(50)), '') + '   
        ' + iif(@whereQuery <> '', ' and ', '') + @whereQuery + '  
        group by   
            Learner_Activity_Analytics.User_Id,  
            Learner_Activity_Analytics.Activity_Id 
            ' + IIF(@orderBy = 'activityName' or @fetchType = 2,',Activities.Activity_Name','') + '  
            ' + IIF(@orderBy in ('duration','timeSpent') or @fetchType = 2,',Activities.Estimated_Duration','') + '  
            ' + IIF(@orderBy = 'moduleName' or @fetchType = 2,',Modules.Module_Name','') + '   
            '  + IIF(@orderBy = 'activityType' or @fetchType = 2,',Constants_Activity_Types.Type_Name','') + '  
            ' + IIF(@orderBy = 'language' or @fetchType = 2, ',Constants_Language.Language_Name','') + '  
            ' + IIF(@orderBy = 'activityStatus' or @fetchType = 2,',Learner_Activity_Completion.Is_Complete','') + '  
            ' + IIF(@orderBy = 'enrolledOn' or @fetchType = 2,',Activity_Audiences.start_time','') + '  
            ' + IIF(@orderBy = 'completedOn' or @fetchType = 2,',Learner_Activity_Completion.Completed_On','') + '  
            ' + IIF(@orderBy = 'userId' or @fetchType = 2,',Users.User_Name','') + '  
            ' + IIF(@orderBy = 'userName' or @fetchType = 2,',Users.Display_Name','') + '  
            ' + IIF(@orderBy = 'email' or @fetchType = 2,',[Email]','') + '  
            ' + IIF(@orderBy = 'userStatus' or @fetchType = 2,',Users.User_Status','') + '
    '  
END   

if isnull(@moduleType, 3) = 3 and @activityType is null
BEGIN  
        SET @spSelectColumns = N'  
        ' + IIF(@fetchType = 1,'null as TotalCount,',iif(@includeTotalCount = 1 and isnull(@isReport, 0) <> 1,'MAX(TotalCount) as TotalCount','')) + '  
        ' + IIF(@fetchType = 1,'Module_Audiences.User_Id,','') + '  
        ' + IIF(@fetchType = 1,'cast(Modules.Module_Id as nvarchar(100)) as Entity_Id,','') + '  
        ' + IIF(@fetchType = 1,'3 as Entity_Type','') + '  
        ' + IIF(@orderBy = 'userId' or @fetchType = 2, iif((@includeTotalCount = 1 and isnull(@isReport, 0) <> 1) OR (@orderBy = 'userId' AND @fetchType = 1),',','') + 'Users.User_Name ' + @userIdAlias,'') + ' 
        ' + IIF(@orderBy = 'userName' or @fetchType = 2,',Users.Display_Name ' + @userNameAlias,'') + '  
        ' + IIF(@orderBy = 'email' or @fetchType = 2,',[Email] ' + @emailAlias,'') + '  
        ' + IIF(@orderBy = 'userStatus' or @fetchType = 2,',case  
                                            when Users.User_Status = 1 then  
                                                ''Active''  
                                            when Users.User_Status = 2 then  
                                                ''Inactive''  
                                            when Users.User_Status = 3 then  
                                                ''Locked''  
                                            when Users.User_Status = 4 then  
                                                ''Guest''  
                                            else ''Unknown''  
                                        end as  ' + @userStatusAlias,'') + '  
		' + IIF(@fetchType = 2 and @isReport = 1 and ISNULL(@ManagerHeaderColumnName,'') <> '', ',' + @ManagerHeaderColumnName , '') + '
		' + IIF(@fetchType = 2 and @isReport = 1 and ISNULL(@ManagerHeaderColumnUserName,'') <> '', ',' + @ManagerHeaderColumnUserName , '') +  '		
        ' + IIF(@orderBy = 'language' or @fetchType = 2, ',isnull(Constants_Language.Language_Name, ''English'') ' + @languageHeaderAlias ,'') + '  
        ' + IIF(@orderBy = 'moduleName' or @fetchType = 2,',Modules.Module_Name ' + @moduleNameHeaderAlias,'') + '  
        ' + IIF(@orderBy = 'moduleType' or @fetchType = 2,',''' + @moocTerminology + ''' ' + @moduleTypeHeaderAlias,'') + ' 		
        ' + IIF(@orderBy = 'provider' or @fetchType = 2,',MOOC_PARTNERS.Partner_Name ' + @providerHeaderAlias,'') + '  
        ' + IIF(@orderBy = 'activityType' or @fetchType = 2,',null ' + @activityTypeHeaderAlias,'') + '  
        ' + IIF(@orderBy = 'activityName' or @fetchType = 2,',null ' + @activityNameHeaderAlias,'') + '  
         ' + IIF(@orderBy = 'activityStatus' or @fetchType = 2,',case when (Module_Audiences.Is_Complete = 1 and Module_Audiences.Completion_Percentage > 0)
					then ''Completed''
					when (Module_Audiences.Is_Complete = 0 and Module_Audiences.Completion_Percentage > 0 and  Module_Audiences.Completion_Percentage < 100)
					then ''In Progress''
					else
					''Not Started''
					end as ' + @activityStatusHeaderAlias,'') + '   
		 ' + IIF(@orderBy = 'duration' or @fetchType = 2,',CAST(Modules.Module_Est_Time/60.0 as decimal(18,2)) ' + @durationHeaderAlias,'') + '  
		 ' + IIF((@orderBy = 'timeSpent' or @fetchType = 2) and ISNULL(@isReport,0) <> 1,',cast(case when Module_Audiences.Cumulative_Time_Spent > 0 then
							dbo.MinOfTwo(Module_Audiences.Cumulative_Time_Spent, 2 * Modules.Module_Est_Time)
						else 
							(Modules.Module_Est_Time * Module_Audiences.Completion_Percentage) / 100.0
						end as decimal(18,2)) as timeSpent','') + '  
		' +  IIF((@orderBy = 'timeSpent' or @fetchType = 2) and ISNULL(@isReport,0) = 1,',IIF(cast(case when Module_Audiences.Cumulative_Time_Spent > 0 then
							dbo.MinOfTwo(Module_Audiences.Cumulative_Time_Spent, 2 * Modules.Module_Est_Time)
						else 
							(Modules.Module_Est_Time * Module_Audiences.Completion_Percentage) / 100.0
						end as decimal(18,2)) between 0.01 and 0.99,''< 1 Minute'',cast(cast(case when Module_Audiences.Cumulative_Time_Spent > 0 then
							dbo.MinOfTwo(Module_Audiences.Cumulative_Time_Spent, 2 * Modules.Module_Est_Time)
						else 
							(Modules.Module_Est_Time * Module_Audiences.Completion_Percentage) / 100.0
						end as decimal(18,2)) as nvarchar(150))) [Time Spent (mins)]','') + '   
        ' + IIF(@orderBy = 'enrolledOn' or @fetchType = 2,',cast(SWITCHOFFSET(Module_Audiences.Published_On, ' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') as Datetime) ' + @enrolledOnHeaderAlias,'') + '  
        ' + IIF(@orderBy = 'completedOn' or @fetchType = 2,',cast(SWITCHOFFSET(Module_Audiences.Completed_On, ' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') as Datetime) ' + @completedOnHeaderAlias,'') + '  
        ' + iif((@isUdfOrderBy = 1 or @fetchType = 2) and isnull(@udfSummaryColumnName, '') <> '', ' , ' + @udfSummaryColumnName, '') + '  
        '  
  
        set @moocQuery = N'               
        select  
            ' + @spSelectColumns + '  
        from   
         ' + IIF(@fetchType = 1,'Module_Audiences','#tblEntities inner join Module_Audiences on #tblEntities.User_Id = Module_Audiences.User_Id and #tblEntities.Entity_Id = Module_Audiences.Module_Id and Entity_Type = 3') + ' 
			INNER JOIN Modules ON Modules.Module_ID = Module_Audiences.Module_ID 
			inner join MOOC_Course_Catalog on MOOC_Course_Catalog.MOOC_Course_ID = Modules.Module_LessonId
			inner join MOOC_PARTNERS on MOOC_PARTNERS.Partner_Id = MOOC_Course_Catalog.Partner_Id        
        ' + IIF(@hasUserFilter=1 or @orderBy in ('userId','userName','email','userStatus') or @isUdfOrderBy = 1 or @isudFilter = 1 or @fetchType = 2,'INNER JOIN Users on Module_Audiences.User_Id = Users.User_Id','') + '  
        ' + IIF(@isUdfOrderBy = 1 or @isudFilter = 1 or @fetchType = 2,'LEFT JOIN UDF_Summary on Users.User_Id = UDF_Summary.User_Id','') + '  
		' + IIF(@orderBy = 'language' or @fetchType = 2, 'left join Constants_Language   
            on Constants_Language.Disprz_Language_Code = iif(isjson(Modules.Module_Metadata) = 1, json_value(Modules.Module_Metadata, ''$.language''), null)','') + '  
        ' + iif(@fetchType = 2 and @isReport = 1, 'LEFT JOIN #tblUserManagerMapping on #tblUserManagerMapping.User_Id = Users.User_Id', '') + '  
        WHERE Modules.Module_Type = 3
        and Module_Audiences.Published_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''  
        and Module_Audiences.Published_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''  
		' + iif(@provider is not null, ' and MOOC_PARTNERS.Partner_Id = ' + cast(@provider as nvarchar(50)), '') + '
        ' + iif(@whereQuery <> '', ' and ', '') + @whereQuery + '  
        group by   
            Modules.Module_Id,   
            Modules.Module_Name,   
            Module_Audiences.User_Id,   
		    Module_Audiences.Cumulative_Time_Spent,
            Modules.Module_Est_Time,  
            Module_Audiences.Is_Complete,  
            Module_Audiences.Completion_Percentage,  
            Module_Audiences.Published_On,  
            Module_Audiences.Completed_On,
			MOOC_PARTNERS.Partner_Name
            ' + IIF(@orderBy = 'userId' or @fetchType = 2,',Users.User_Name','') + '  
            ' + IIF(@orderBy = 'userName' or @fetchType = 2,',Users.Display_Name','') + '  
            ' + IIF(@orderBy = 'email' or @fetchType = 2,',[Email]','') + '  
            ' + IIF(@orderBy = 'userStatus' or @fetchType = 2,',Users.User_Status','') + '  			 
			' + IIF(@orderBy = 'language' or @fetchType = 2, ',Constants_Language.Language_Name','') + '  			
            ' + IIF(@orderBy = 'moduleName' or @fetchType = 2,',Modules.Module_Name','') + '                    
        ' 
END  

if @activityType is null and isnull(@moduleType, 5) = 5 and @isArtifactAvailable = 1 and isnull(@provider, 60000) between 60000 and 69999
BEGIN 
	SET @spSelectColumns = N'  
        ' + IIF(@fetchType = 1,'null as TotalCount,',iif(@includeTotalCount = 1 and isnull(@isReport, 0) <> 1,'MAX(TotalCount) as TotalCount','')) + '  
        ' + IIF(@fetchType = 1,'Learner_Artifact_Analytics.User_Id,','') + '  
        ' + IIF(@fetchType = 1,'Artifacts.Artifact_Id as Entity_Id,','') + '  
        ' + IIF(@fetchType = 1,'5 as Entity_Type','') + '  
        ' + IIF(@orderBy = 'userId' or @fetchType = 2, iif((@includeTotalCount = 1 and isnull(@isReport, 0) <> 1) OR (@orderBy = 'userId' AND @fetchType = 1),',','') + 'Users.User_Name ' + @userIdAlias,'') + '  
        ' + IIF(@orderBy = 'userName' or @fetchType = 2,',Users.Display_Name ' + @userNameAlias,'') + '  
        ' + IIF(@orderBy = 'email' or @fetchType = 2,',[Email] ' + @emailAlias,'') + '  
        ' + IIF(@orderBy = 'userStatus' or @fetchType = 2,',case  
                                            when Users.User_Status = 1 then  
                                                ''Active''  
                                            when Users.User_Status = 2 then  
                                                ''Inactive''  
                                            when Users.User_Status = 3 then  
                                                ''Locked''  
                                            when Users.User_Status = 4 then  
                                                ''Guest''  
                                            else ''Unknown''  
                                        end as  ' + @userStatusAlias,'') + '  
		' + IIF(@fetchType = 2 and @isReport = 1 and ISNULL(@ManagerHeaderColumnName,'') <> '', ',' + @ManagerHeaderColumnName , '') + '
		' + IIF(@fetchType = 2 and @isReport = 1 and ISNULL(@ManagerHeaderColumnUserName,'') <> '', ',' + @ManagerHeaderColumnUserName , '') + '
        ' + IIF(@orderBy = 'language' or @fetchType = 2, ',''English''' + @languageHeaderAlias ,'') + '  
        ' + IIF(@orderBy = 'moduleName' or @fetchType = 2,',Artifacts.Artifact_Name ' + @moduleNameHeaderAlias,'') + '  
        ' + IIF(@orderBy = 'moduleType' or @fetchType = 2,',''' + @artifactTerminology + ''' ' + @moduleTypeHeaderAlias,'') + ' 		
        ' + IIF(@orderBy = 'provider' or @fetchType = 2,',concat(Constants_Artifact_Providers.Provider_Name, '' - '', Constants_Artifact_Providers.Provider_Type)  ' + @providerHeaderAlias,'') + '  
        ' + IIF(@orderBy = 'activityType' or @fetchType = 2,',null ' + @activityTypeHeaderAlias,'') + '  
        ' + IIF(@orderBy = 'activityName' or @fetchType = 2,',null ' + @activityNameHeaderAlias,'') + '  
         ' + IIF(@orderBy = 'activityStatus' or @fetchType = 2,',case when Artifact_Audiences.Is_Complete = 1
					then ''Completed''
					else ''In Progress'' end as ' + @activityStatusHeaderAlias,'') + '   
		 ' + IIF(@orderBy = 'duration' or @fetchType = 2,',CAST(Artifacts.Estimated_Duration_Seconds/60.0 as decimal(18,2)) as ' + @durationHeaderAlias,'') + '  
		 ' + IIF((@orderBy = 'timeSpent' or @fetchType = 2) and ISNULL(@isReport,0) <> 1,',cast(
						dbo.MinOfTwo(
							sum(Learner_Artifact_Analytics.Time_Spent), 
							1.5 * max(Artifacts.Estimated_Duration_Seconds)
						) / 60.0 
					as decimal(18,2)) as timeSpent','') + '  
		' +  IIF((@orderBy = 'timeSpent' or @fetchType = 2) and ISNULL(@isReport,0) = 1,',IIF(cast(
						dbo.MinOfTwo(
							sum(Learner_Artifact_Analytics.Time_Spent), 
							1.5 * max(Artifacts.Estimated_Duration_Seconds)
						) / 60.0 
					as decimal(18,2)) between 0.01 and 0.99,''< 1 Minute'',cast(cast(
						dbo.MinOfTwo(
							sum(Learner_Artifact_Analytics.Time_Spent), 
							1.5 * max(Artifacts.Estimated_Duration_Seconds)
						) / 60.0 
					as decimal(18,2)) as nvarchar(150))) [Time Spent (mins)]','') + '   
        ' + IIF(@orderBy = 'enrolledOn' or @fetchType = 2,',cast(SWITCHOFFSET(Artifact_Audiences.Enrolled_On, ' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') as Datetime) ' + @enrolledOnHeaderAlias,'') + ' 
        ' + IIF(@orderBy = 'completedOn' or @fetchType = 2,',cast(SWITCHOFFSET(Artifact_Audiences.Completed_On, ' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') as Datetime) ' + @completedOnHeaderAlias,'') + '   
        ' + iif((@isUdfOrderBy = 1 or @fetchType = 2) and isnull(@udfSummaryColumnName, '') <> '', ' , ' + @udfSummaryColumnName, '') + '  
        '  
  
        set @artifactQuery = N'               
          select  
            ' + @spSelectColumns + '  
        from   
         ' + IIF(@fetchType = 1,'Learner_Artifact_Analytics','#tblEntities INNER JOIN Learner_Artifact_Analytics
		  on  #tblEntities.User_Id = Learner_Artifact_Analytics.User_Id and #tblEntities.Entity_Id = Learner_Artifact_Analytics.Artifact_Id and Entity_Type = 5') + ' 
				INNER JOIN Artifacts ON Learner_Artifact_Analytics.Artifact_Id = Artifacts.Artifact_Id
				INNER JOIN Artifact_Audiences on Artifact_Audiences.User_Id = Learner_Artifact_Analytics.User_Id and Artifact_Audiences.Artifact_Id = Learner_Artifact_Analytics.Artifact_Id
				INNER JOIN Constants_Artifact_Providers 
					on Artifacts.Artifact_Provider = Constants_Artifact_Providers.Provider_Code
					and Artifacts.Artifact_Provider_Type = Constants_Artifact_Providers.Provider_Type   
        ' + IIF(@hasUserFilter=1 or @orderBy in ('userId','userName','email','userStatus') or @isUdfOrderBy = 1 or @isudFilter = 1 or @fetchType = 2,'INNER JOIN Users on Learner_Artifact_Analytics.User_Id = Users.User_Id','') + '  
        ' + IIF(@isUdfOrderBy = 1 or @isudFilter = 1 or @fetchType = 2,'LEFT JOIN UDF_Summary on Users.User_Id = UDF_Summary.User_Id','') + ' 		
        ' + iif(@fetchType = 2 and @isReport = 1, 'LEFT JOIN #tblUserManagerMapping on #tblUserManagerMapping.User_Id = Users.User_Id', '') + '  		
        WHERE  Learner_Artifact_Analytics.Viewed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''  
        and Learner_Artifact_Analytics.Viewed_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''  
		' + iif(@provider is not null, ' and Constants_Artifact_Providers.Provider_Id = ' + cast(@provider as varchar(100)), '') + '
        ' + iif(@whereQuery <> '', ' and ', '') + @whereQuery + '  
        group by   
           Artifacts.Artifact_Id, 
			Artifacts.Artifact_Name, 
			Learner_Artifact_Analytics.User_Id, 
			Artifacts.Estimated_Duration_Seconds,
			Artifact_Audiences.Is_Complete,
			Artifact_Audiences.Enrolled_On,
			Artifact_Audiences.Completed_On,
			Constants_Artifact_Providers.Provider_Type,
			Constants_Artifact_Providers.Provider_Name
            ' + IIF(@orderBy = 'userId' or @fetchType = 2,',Users.User_Name','') + '  
            ' + IIF(@orderBy = 'userName' or @fetchType = 2,',Users.Display_Name','') + '  
            ' + IIF(@orderBy = 'email' or @fetchType = 2,',[Email]','') + '  
            ' + IIF(@orderBy = 'userStatus' or @fetchType = 2,',Users.User_Status','') + '  		        
        ' 
END  

DECLARE @subQuery NVARCHAR(MAX)
SET @subQuery = ''  
IF @spQuery <> ''  
    SET @subQuery = @spQuery  
  
IF @iltQuery <> ''  
BEGIN  
    IF @subQuery <> ''  
        SET @subQuery = @subQuery + ' UNION ALL ' + @iltQuery  
    ELSE  
        SET @subQuery = @iltQuery  
END  

IF @iltPrePostQuery <> ''  
BEGIN  
    IF @subQuery <> ''  
        SET @subQuery = @subQuery + ' UNION ALL ' +  @iltPrePostQuery 
    ELSE  
        SET @subQuery = @iltPrePostQuery  
END

IF @moocQuery <> ''  
BEGIN  
    IF @subQuery <> ''  
        SET @subQuery = @subQuery + ' UNION ALL ' +  @moocQuery 
    ELSE  
        SET @subQuery = @moocQuery  
END

IF @artifactQuery <> ''  
BEGIN  
    IF @subQuery <> ''  
        SET @subQuery = @subQuery + ' UNION ALL ' +  @artifactQuery 
    ELSE  
        SET @subQuery = @artifactQuery  
END

IF(@subQuery <> '')
BEGIN
	IF @fetchType = 1  
	BEGIN     
		SET @Query = N'  
		insert into #tblEntities  
		select TotalCount,User_Id,Entity_Id,Entity_Type from  
		(  
			select ' + iif(@includeTotalCount = 1 and isnull(@isReport, 0) <> 1, 'COUNT(1) OVER() as TotalCount', 'null as TotalCount') + ',User_Id,Entity_Id,Entity_Type from  
			(  
			' + @subQuery + '  
			)a ' 
			+
		   iif(@isReport = 1,
				' order by ' + IIF((ISNULL(@ColumnEncrytpionEnabled,0) = 1), @enrolledOnHeaderAlias, @userNameAlias)+',Entity_Type,Entity_Id ','order by [' + @orderBy + '],Entity_Type,Entity_Id ') + ISNULL(@orderByType,'asc ') + '  
			' + IIF(@fetchType = 1,'OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS ','') + '  
			' + IIF(@fetchType = 1,'FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY','') + '  
		)a  
		'  
	END  
	ELSE
	BEGIN
		SET @Query = @subQuery + iif(@isReport = 1,
				' order by ' + IIF((ISNULL(@ColumnEncrytpionEnabled,0) = 1), @enrolledOnHeaderAlias, @userNameAlias),'order by [' + @orderBy + '] ') + ISNULL(@orderByType,'asc ')   
	END  
END
ELSE IF(@fetchType = 2)
BEGIN  
	SET @Query = @dummySelectQuery
END
  
RETURN @Query  
  
END
GO
---- End of Script 23


--Added for column encryption

IF COL_LENGTH('USERS', 'Display_Name') IS NULL
BEGIN
	ALTER TABLE USERS ADD  Display_Name NVARCHAR(300)
END
GO

IF COL_LENGTH('USERS_DELETED', 'Display_Name') IS NULL
BEGIN
	ALTER TABLE USERS_DELETED ADD Display_Name NVARCHAR(300)
END
GO

IF (Select JSON_VALUE(Setting_Value,'$.piiDataEncyrpted') from Application_Settings where Setting_Id = 41) IS NULL
BEGIN
	UPDATE Application_Settings set Setting_Value = JSON_MODIFY(Setting_Value,'$.piiDataEncyrpted',CAST(0 AS BIT)) where Setting_Id = 41
END 

GO


---- End of Script 24


CREATE OR ALTER   PROCEDURE [dbo].[GetJourneyUsers]
	@udfFilterJson NVARCHAR(MAX),
	@journeyId INT = null,
	@offset INT,
	@fetchCount INT,
	@adminUserId INT,
	@firstName NVARCHAR(100),
	@lastName NVARCHAR(100),
	@userName NVARCHAR(150),
	@email NVARCHAR(150),
	@searchText NVARCHAR(150),
	@includeInActiveUsers BIT,
	@journeyLaunchDateFilter NVARCHAR(MAX),
	@userNameForEncryption NVARCHAR(150) =  null,
	@emailForEncryption NVARCHAR(150) = null,
	@searchStringForEncryption NVARCHAR(150) = null
AS

BEGIN
--DROP TABLE IF EXISTS #tblFilteredUserIds
CREATE TABLE #tblFilteredUserIds
(
User_Id INT
)
DECLARE @ColumnEncrytpionEnabled BIT
SET @ColumnEncrytpionEnabled = (SELECT JSON_VALUE(Setting_Value,'$.piiDataEncyrpted') From Application_Settings Where Setting_Id = 41)

IF(ISNULL(@ColumnEncrytpionEnabled,0) = 1)
BEGIN
	insert into #tblFilteredUserIds
	exec FilterUserIdsForEncryptedDB @udfFilterJson,null,null,null,null,@adminUserId,@firstName,@lastName,@userNameForEncryption,@emailForEncryption,null,null,@journeyId,@includeInActiveUsers,@searchStringForEncryption,null,null,null,@journeyLaunchDateFilter
END
ELSE
BEGIN
	insert into #tblFilteredUserIds
	exec FilterUserIds @udfFilterJson,null,null,null,null,@adminUserId,@firstName,@lastName,@userName,@email,null,null,@journeyId,@includeInActiveUsers,@searchText,null,null,null,@journeyLaunchDateFilter
END

DECLARE @totalCount INT;

SET @totalCount = (Select count(1) from #tblFilteredUserIds);

DECLARE @Query NVARCHAR(MAX)

SET @Query = 'select
users.User_id as dbId,
users.User_Name as userId,
users.User_Status as userStatus,
'+CAST(@totalCount AS NVARCHAR(100))+' as totalCount,
users.Display_Name as userName
from users inner join #tblFilteredUserIds on users.User_Id = #tblFilteredUserIds.User_Id
ORDER BY '+IIF(ISNULL(@ColumnEncrytpionEnabled,0)=1,'totalCount ',' userName ')
+' ASC
OFFSET ISNULL('+CAST(@offset AS NVARCHAR(100))+',0) ROWS
FETCH NEXT ISNULL('+CAST(@fetchCount AS NVARCHAR(100))+',2000000000) ROWS ONLY'
EXEC(@Query)


END
GO
---- End of Script 25


CREATE OR ALTER PROCEDURE Evaluations_GetEvaluationResponsesByUserForEntity
	@entityId INT,
	@runEntityId INT,
	@timezoneOffsetInMins INT
AS
BEGIN
    --DROP TABLE IF EXISTS #tblResponses
    DECLARE @Questions AS NVARCHAR (MAX);
    DECLARE @QuestionsAlias AS NVARCHAR (MAX);
    DECLARE @QuestionsColumn AS NVARCHAR (MAX);
    DECLARE @UdfSummaryColumnName AS NVARCHAR (MAX);
    DECLARE @Query AS NVARCHAR (MAX);
    DECLARE @evaluationId AS INT;
    DECLARE @evaluationRunId AS INT;
    DECLARE @moduleHasBatch AS BIT;
    CREATE TABLE #tblResponses (
        User_Id           INT     ,
        Evaluation_Run_Id INT     ,
        SubmittedOn       DATETIME
    );
    DECLARE @ColumnEncrytpionEnabled AS BIT = (SELECT JSON_VALUE(Setting_Value, '$.piiDataEncyrpted')
                                               FROM   Application_Settings
                                               WHERE  Setting_Id = 41);
    SET @evaluationId = (SELECT Evaluation_Id
                         FROM   Evaluations
                         WHERE  Evaluation_Entity_Id = @entityId);
    SET @evaluationRunId = (SELECT Evaluation_Run_Id
                            FROM   Evaluation_Runs
                            WHERE  Evaluation_Id = @evaluationId
                                   AND Evaluation_Run_Entity_Id = @runEntityId);
    SET @moduleHasBatch = (SELECT TOP 1 CAST (1 AS BIT)
                           FROM   Evaluations
                                  INNER JOIN
                                  Module_Batches
                                  ON Evaluations.Evaluation_Entity_Id = Module_Batches.Module_Id
                           WHERE  Evaluation_Entity_Id = @entityId
                                  AND Evaluation_Type = 1);
    SET @timezoneOffsetInMins = @timezoneOffsetInMins * -1;
    SELECT @UdfSummaryColumnName = ISNULL(@UdfSummaryColumnName + ',', '') + columnName
    FROM   (SELECT Field_Id,
                   CASE WHEN Field_Type = 'String' THEN 'Field_Value_' + CAST (Field_ID AS VARCHAR (10)) ELSE 'List_Item_Value_' + CAST (Field_ID AS VARCHAR (10)) END + ' as [' + Field_Name + ']' AS columnName
            FROM   Organisation_Meta_Data_Definitions) AS columnNames;
    SELECT   @Questions = ISNULL(@Questions + ',', '') + QUOTENAME(Evaluation_Question_Id)
    FROM     (SELECT DISTINCT Evaluation_Question_Id
              FROM   Evaluation_Questions
              WHERE  Evaluation_Id = @evaluationId) AS columnNames
    ORDER BY Evaluation_Question_Id;
    SELECT   @QuestionsAlias = ISNULL(@QuestionsAlias + ',', '') + EvaluationQuestion
    FROM     (SELECT DISTINCT CONCAT(QUOTENAME(Evaluation_Question_Id), ' as ', QUOTENAME(CONCAT(ROW_NUMBER() OVER (ORDER BY Evaluation_Question_Id), '. ', CAST (Evaluation_Question AS NVARCHAR (100))))) AS EvaluationQuestion,
                              Evaluation_Question_Id
              FROM   Evaluation_Questions
              WHERE  Evaluation_Id = @evaluationId) AS columnNames
    ORDER BY Evaluation_Question_Id;
    SELECT   @QuestionsColumn = ISNULL(@QuestionsColumn + ',', '') + columnName
    FROM     (SELECT DISTINCT QUOTENAME(Evaluation_Question_Id) + ' NVARCHAR(MAX)' AS columnName,
                              Evaluation_Question_Id
              FROM   Evaluation_Questions
              WHERE  Evaluation_Id = @evaluationId) AS columnNames
    ORDER BY Evaluation_Question_Id;
    SET @Query = 'ALTER TABLE #tblResponses ADD ' + @QuestionsColumn;
    EXECUTE (@Query);
    SET @Query = N'
insert into #tblResponses
select
*
from
(
select 
Evaluation_Responses.Evaluator_User_Id,
Evaluation_Responses.Evaluation_Run_Id,
Question.Evaluation_Question_Id as Question,
case
when Question.Evaluation_Question_Type = 1 then convert(nvarchar,convert(DOUBLE PRECISION,Evaluation_Responses.Points))
when Question.Evaluation_Question_Type = 2 then case when Yes_Or_No = 1 then ''Yes'' when Yes_Or_No = 0 then ''No'' else ''-'' end
when Question.Evaluation_Question_Type = 3 then 
case when ISJSON(Choice) > 0 THEN
CASE WHEN ''Others'' IN ( SELECT value FROM OPENJSON(Choice,''$''))  
	THEN
	(select STRING_AGG([value],'','') from OPENJSON(Choice)) +'' - '' + [Response_Text]
	ELSE
	(select STRING_AGG([value],'','') from OPENJSON(Choice))
	END
ELSE
	Choice
END
when Question.Evaluation_Question_Type = 4 then Response_Text
end
as UserResponse,
Evaluation_Audiences.Updated_on as SubmittedOn
from Evaluations
inner join Evaluation_Questions Question on Evaluations.Evaluation_Id = Question.Evaluation_Id
left join Evaluation_Responses on Evaluations.Evaluation_Id = Evaluation_Responses.Evaluation_Id and Question.Evaluation_Question_Id = Evaluation_Responses.Evaluation_Question_Id
left join Evaluation_Audiences on Evaluations.Evaluation_Id = Evaluation_Audiences.Evaluation_Id
AND Evaluation_Responses.Evaluator_User_Id = Evaluation_Audiences.Evaluator_User_ID

where 
Evaluation_Entity_Id = ' + CAST (@entityId AS VARCHAR (50)) + ' 
' + IIF (@runEntityId IS NOT NULL, ' and Evaluation_Responses.Evaluation_Run_Id = ' + CAST (@evaluationRunId AS VARCHAR (50)), '') + '

)sourceTable
PIVOT
(
	MAX(UserResponse) FOR Question in (' + @Questions + ')
)pivotTable
';
    EXECUTE (@Query);
    SET @Query = N'
select 
User_Name as [User Id], Display_Name as [User Name], ' + IIF (ISNULL(@moduleHasBatch, 0) = 1, ' Batch_Name as [Batch Name],CAST(SWITCHOFFSET(Batch_Start_Date,' + CAST (ISNULL(@timezoneOffsetInMins, '330') AS VARCHAR (5)) + ') AS DATETIME) as [Batch Start Date],CAST(SWITCHOFFSET(Batch_End_Date,' + CAST (ISNULL(@timezoneOffsetInMins, '330') AS VARCHAR (5)) + ') AS DATETIME) as [Batch End Date],', '') + IIF (@ColumnEncrytpionEnabled = 0
                                                                                                                                                                                                                                                                                                                                                                                                                                                       AND ISNULL(@moduleHasBatch, 0) = 1, 'Instructors,', '') + '
' + REPLACE(REPLACE(@QuestionsAlias, CHAR(10), ''), CHAR(13), '') + ',
CAST(SWITCHOFFSET(SubmittedOn,' + CAST (ISNULL(@timezoneOffsetInMins, '330') AS VARCHAR (5)) + ') AS DATETIME) as [Submitted On],
case when User_Status = 1 then ''Active'' when User_Status = 2 then ''Inactive'' when User_Status = 3 then ''Locked'' when User_Status = 4 then ''Guest'' else ''Active'' end as [User Status],
' + @UdfSummaryColumnName + '
from
#tblResponses
inner join Users on #tblResponses.User_Id = Users.User_Id
' + CASE WHEN ISNULL(@moduleHasBatch, 0) = 1 THEN 'inner join Evaluation_Runs on  #tblResponses.Evaluation_Run_Id = Evaluation_Runs.Evaluation_Run_Id
inner join Module_Batches on Evaluation_Runs.Evaluation_Run_Entity_Id = Module_Batches.Batch_Id and Module_Batches.Module_Id = ' + CAST (@entityId AS VARCHAR (50)) + CASE WHEN @ColumnEncrytpionEnabled = 0 THEN 'cross apply
(
	select
	STRING_AGG(Display_Name,'','') Instructors
	from Module_Batch_Instructors
	inner join Users on Module_Batch_Instructors.Instructor_User_Id = Users.User_Id
	where Module_Id = Module_Batches.Module_Id and
	Batch_Id = Module_Batches.Batch_Id
)  as Instructors' ELSE '' END + '
' ELSE '' END + '
left join UDF_Summary on Users.User_Id = UDF_Summary.User_Id
where (Users.Is_Archived is null or Users.Is_Archived <> 1)
' + ' ORDER BY ' + IIF (1 = @ColumnEncrytpionEnabled, ' Users.Updated_On', ' Users.Display_Name');
    PRINT (@Query);
    EXECUTE (@Query);
END

GO
---- End of Script 26


CREATE OR ALTER PROCEDURE Evaluations_GetEvaluteesForEvaluationCategory
@userId INT,
@evaluationId INT,
@evaluationRunId INT,
@evaluationCategory INT
AS

BEGIN

DECLARE @ColumnEncrytpionEnabled NVARCHAR(50)
SET @ColumnEncrytpionEnabled = (SELECT JSON_VALUE(Setting_Value,'$.piiDataEncyrpted') From Application_Settings Where Setting_Id = 41)

select
Evaluatee_User_Id as EvaluteeUserId,
User_Name as EvaluteeUserName,
 Display_Name as EvaluteeName,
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
---- End of Script 27


CREATE OR ALTER     PROCEDURE [dbo].[FilterUserIds]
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
	@searchText NVARCHAR(150),
	@journeyIds VARCHAR(MAX) = null,
	@additionalFilterQuery NVARCHAR(MAX) = null,
	@userIds NVARCHAR(MAX) = null,
	@journeyLaunchDateFilter NVARCHAR(Max) = null
AS
BEGIN

--DROP TABLE IF EXISTS #tblFilteredUserIds
--DROP TABLE IF EXISTS #tblJourneyLaunchDateFilter

DECLARE @Query AS NVARCHAR(MAX)
DECLARE @UdfFilterQuery AS NVARCHAR(MAX)
DECLARE @isLaunchedDateFilterAvailable AS INT
SET @isLaunchedDateFilterAvailable = 0


CREATE TABLE #tblFilteredUserIds
(
User_Id INT
)

CREATE TABLE #tblJourneyLaunchDateFilter
(
	learnerLaunchedDate DATE,
)

IF @journeyLaunchDateFilter is not null and ISJSON(@journeyLaunchDateFilter) > 0
BEGIN
	INSERT INTO #tblJourneyLaunchDateFilter
		select value as learnerLaunchedDate from OPENJSON(@journeyLaunchDateFilter) 
	SET @isLaunchedDateFilterAvailable = (select count(1) from #tblJourneyLaunchDateFilter)
END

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
	SELECT @UdfFilterQuery= ISNULL(@UdfFilterQuery + ' UNION ALL ','') 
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

	IF ISNULL(@UdfFilterQuery,'') <> ''
	BEGIN
		DECLARE @udfFilterCount INT = (select count(1) from OPENJSON(@udfFilterJson))
		SET @UdfFilterQuery = 'select User_Id from
								(
								' + @UdfFilterQuery + '
								)a group by User_Id having count(1) = ' + cast(@udfFilterCount as varchar(5)) 
		SET @Query = @Query + @UdfFilterQuery
	END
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

IF (@userIds <> '' AND @userIds IS NOT NULL)
BEGIN
	IF @Query <> ''
	BEGIN
		SET @Query = @Query + ' INTERSECT '
	END
	ELSE
	BEGIN
		SET @Query = '{insertQuery}'
	END
	SET @Query = @Query + N'SELECT value as User_Id from string_split('''+@userIds+''','','')'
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

IF @additionalFilterQuery is not null
BEGIN
	IF @Query <> ''
	BEGIN
		SET @Query = @Query + ' INTERSECT '
	END
	ELSE
	BEGIN
		SET @Query = '{insertQuery}'
	END
	SET @Query = @Query + @additionalFilterQuery
END


IF @Query <> ''
BEGIN
	SET @Query = REPLACE(@Query, '{insertQuery}', 'insert into #tblFilteredUserIds ');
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
	left join #tblJourneyLaunchDateFilter on  #tblJourneyLaunchDateFilter.learnerLaunchedDate = cast(journey_users.Launched_Date as Date) and journey_id = @journeyId
	WHERE  journey_users.User_Id is null or (@isLaunchedDateFilterAvailable <> 0 and learnerLaunchedDate is null)
END

IF @journeyIds IS NOT NULL
BEGIN
	DELETE #tblFilteredUserIds FROM #tblFilteredUserIds 
	left join journey_users on #tblFilteredUserIds.User_Id = journey_users.User_Id and journey_id in (SELECT value FROM STRING_SPLIT( @journeyIds,','))
	WHERE  journey_users.User_Id is null
END

select #tblFilteredUserIds.User_Id from #tblFilteredUserIds
inner join Users on #tblFilteredUserIds.User_Id = Users.User_Id
where (User_Status != 2 or ISNULL(@includeInActiveUsers,0) = 1) and (Users.Is_Archived is null or Users.Is_Archived <> 1)

END

GO

---- End of Script 28


/****** Object:  StoredProcedure [dbo].[FilterUserIdsForEncryptedDB]    Script Date: 22-08-2022 2.05.26 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE OR ALTER PROCEDURE [dbo].[FilterUserIdsForEncryptedDB]
@udfFilterJson NVARCHAR (MAX), @managerId INT, @managerTypeId INT, @fetchNestedReportees BIT, @userId INT, @adminUserId INT, @firstName NVARCHAR (100), @lastName NVARCHAR (100), @userName NVARCHAR (150), @email NVARCHAR (150), @userContexts NVARCHAR (50), @userStatus INT, @journeyId INT, @includeInActiveUsers BIT, @searchText NVARCHAR (150), @journeyIds VARCHAR (MAX)=NULL, @additionalFilterQuery NVARCHAR (MAX)=NULL, @userIds NVARCHAR (MAX)=NULL, @journeyLaunchDateFilter NVARCHAR (MAX)=NULL
AS
BEGIN
    DECLARE @Query AS NVARCHAR (MAX) = NULL;
    DECLARE @UdfFilterQuery AS NVARCHAR (MAX) = NULL;
    DECLARE @isLaunchedDateFilterAvailable AS INT = NULL;
    DECLARE @userFilterApplied AS BIT = NULL;
    SET @isLaunchedDateFilterAvailable = 0;
    CREATE TABLE #tblFilteredUserIds (
        User_Id INT
    );
    CREATE TABLE #tblJourneyLaunchDateFilter (
        learnerLaunchedDate DATE
    );
    IF @journeyLaunchDateFilter IS NOT NULL
       AND ISJSON(@journeyLaunchDateFilter) > 0
        BEGIN
            INSERT INTO #tblJourneyLaunchDateFilter
            SELECT value AS learnerLaunchedDate
            FROM   OPENJSON (@journeyLaunchDateFilter);
            SET @isLaunchedDateFilterAvailable = (SELECT count(1)
                                                  FROM   #tblJourneyLaunchDateFilter);
        END
    DECLARE @filteredUserId AS INT = NULL;
    IF @userName IS NOT NULL
       OR @email IS NOT NULL
        BEGIN
            SET @filteredUserId = (SELECT TOP 1 User_Id
                                   FROM   Users
                                   WHERE  User_Name = @userName
                                          OR Email = @email);
            SET @userFilterApplied = 1;
        END
    IF @filteredUserId IS NULL
       AND @searchText IS NOT NULL
        BEGIN
            SET @filteredUserId = (SELECT TOP 1 User_Id
                                   FROM   Users
                                   WHERE  User_Name = @searchText);
            SET @userFilterApplied = 1;
        END
    SET @Query = '';
    DECLARE @managerUserStatus AS INT = NULL;
    IF @managerId IS NOT NULL
       AND @managerTypeId IS NOT NULL
        BEGIN
            SET @managerUserStatus = (SELECT User_Status
                                      FROM   Users
                                      WHERE  User_Id = @managerId);
            IF ISNULL(@fetchNestedReportees, 0) = 0
                BEGIN
                    SET @Query = @Query + N'{insertQuery}
		select DISTINCT User_Id from User_Managers where Manager_Id = ' + CAST (@managerId AS VARCHAR (10)) + ' and Manager_Type_Id = ' + CAST (@managerTypeId AS VARCHAR (10)) + ' and (' + CAST (@managerUserStatus AS VARCHAR (10)) + ' <> 2 or ' + CAST (ISNULL(@includeInActiveUsers, 0) AS VARCHAR (5)) + ' = 1)';
                END
            ELSE
                BEGIN
                    SET @Query = @Query + N'
		WITH cteUserManager
		AS 
		(
			select User_Managers.User_Id from User_Managers
			INNER JOIN Users on User_Managers.User_Id = Users.User_Id
			where Manager_Id = ' + CAST (@managerId AS VARCHAR (10)) + ' and Manager_Type_Id = ' + CAST (@managerTypeId AS VARCHAR (10)) + ' and (' + CAST (@managerUserStatus AS VARCHAR (10)) + ' <> 2 or ' + CAST (ISNULL(@includeInActiveUsers, 0) AS VARCHAR (5)) + ' = 1) and (User_Status <> 2 or ' + CAST (ISNULL(@includeInActiveUsers, 0) AS VARCHAR (5)) + ' = 1)
			UNION ALL
			select User_Managers.User_Id from User_Managers
			INNER JOIN cteUserManager ON User_Managers.Manager_Id = cteUserManager.User_Id
			INNER JOIN Users on User_Managers.User_Id = Users.User_Id
			WHERE User_Managers.manager_id != ' + CAST (@managerId AS VARCHAR (10)) + ' and Manager_Type_Id = ' + CAST (@managerTypeId AS VARCHAR (10)) + '
			and (' + CAST (@managerUserStatus AS VARCHAR (10)) + ' <> 2 or ' + CAST (ISNULL(@includeInActiveUsers, 0) AS VARCHAR (5)) + ' = 1) and (User_Status <> 2 or ' + CAST (ISNULL(@includeInActiveUsers, 0) AS VARCHAR (5)) + ' = 1)
		)
		{insertQuery}
		select DISTINCT User_Id from cteUserManager';
                END
        END
    ELSE
        IF @managerId IS NOT NULL
            BEGIN
                SET @managerUserStatus = (SELECT User_Status
                                          FROM   Users
                                          WHERE  User_Id = @managerId);
                IF ISNULL(@fetchNestedReportees, 0) = 0
                    BEGIN
                        SET @Query = @Query + N'{insertQuery}
		select DISTINCT User_Id from User_Managers where  Manager_Id = ' + CAST (@managerId AS VARCHAR (10)) + ' and (' + CAST (@managerUserStatus AS VARCHAR (10)) + ' <> 2 or ' + CAST (ISNULL(@includeInActiveUsers, 0) AS VARCHAR (5)) + ' = 1)';
                    END
                ELSE
                    BEGIN
                        SET @Query = @Query + N'
		WITH cteUserManager
		AS 
		(
			select User_Managers.User_Id,User_Managers.Manager_Type_Id from User_Managers
			INNER JOIN Users on User_Managers.User_Id = Users.User_Id
			where Manager_Id = ' + CAST (@managerId AS VARCHAR (10)) + ' and (' + CAST (@managerUserStatus AS VARCHAR (10)) + ' <> 2 or ' + CAST (ISNULL(@includeInActiveUsers, 0) AS VARCHAR (5)) + ' = 1) and (User_Status <> 2 or ' + CAST (ISNULL(@includeInActiveUsers, 0) AS VARCHAR (5)) + ' = 1)
			UNION ALL
			select User_Managers.User_Id,User_Managers.Manager_Type_Id from User_Managers
			INNER JOIN cteUserManager ON User_Managers.Manager_Id = cteUserManager.User_Id  and User_Managers.Manager_Type_Id = cteUserManager.Manager_Type_Id
			INNER JOIN Users on User_Managers.User_Id = Users.User_Id
			WHERE User_Managers.manager_id != ' + CAST (@managerId AS VARCHAR (10)) + '
			and (' + CAST (@managerUserStatus AS VARCHAR (10)) + ' <> 2 or ' + CAST (ISNULL(@includeInActiveUsers, 0) AS VARCHAR (5)) + ' = 1) and (User_Status <> 2 or ' + CAST (ISNULL(@includeInActiveUsers, 0) AS VARCHAR (5)) + ' = 1)
		)
		{insertQuery}
		select DISTINCT User_Id from cteUserManager';
                    END
            END
        ELSE
            IF @managerTypeId IS NOT NULL
                BEGIN
                    SET @managerUserStatus = (SELECT User_Status
                                              FROM   Users
                                              WHERE  User_Id = @managerId);
                    IF ISNULL(@fetchNestedReportees, 0) = 0
                        BEGIN
                            SET @Query = @Query + N'{insertQuery}
		select DISTINCT User_Id from User_Managers where  Manager_Type_Id = ' + CAST (@managerTypeId AS VARCHAR (10)) + ' and (' + CAST (@managerUserStatus AS VARCHAR (10)) + ' <> 2 or ' + CAST (ISNULL(@includeInActiveUsers, 0) AS VARCHAR (5)) + ' = 1)';
                        END
                    ELSE
                        BEGIN
                            SET @Query = @Query + N'
		WITH cteUserManager
		AS 
		(
			select User_Managers.User_Id,User_Managers.Manager_Id from User_Managers
			INNER JOIN Users on User_Managers.User_Id = Users.User_Id
			where Manager_Type_Id = ' + CAST (@managerTypeId AS VARCHAR (10)) + ' and (' + CAST (@managerUserStatus AS VARCHAR (10)) + ' <> 2 or ' + CAST (ISNULL(@includeInActiveUsers, 0) AS VARCHAR (5)) + ' = 1) and (User_Status <> 2 or ' + CAST (ISNULL(@includeInActiveUsers, 0) AS VARCHAR (5)) + ' = 1)
			UNION ALL
			select User_Managers.User_Id,User_Managers.Manager_Id from User_Managers
			INNER JOIN cteUserManager ON User_Managers.Manager_Id = cteUserManager.User_Id
			INNER JOIN Users on User_Managers.User_Id = Users.User_Id
			WHERE User_Managers.manager_id != cteUserManager.Manager_Id and Manager_Type_Id = ' + CAST (@managerTypeId AS VARCHAR (10)) + '
			and (' + CAST (@managerUserStatus AS VARCHAR (10)) + ' <> 2 or ' + CAST (ISNULL(@includeInActiveUsers, 0) AS VARCHAR (5)) + ' = 1) and (User_Status <> 2 or or ' + CAST (ISNULL(@includeInActiveUsers, 0) AS VARCHAR (5)) + ' = 1)
		)
		{insertQuery}
		select DISTINCT User_Id from cteUserManager';
                        END
                END
    IF @udfFilterJson IS NOT NULL
        BEGIN
            IF @Query <> ''
                BEGIN
                    SET @Query = @Query + ' INTERSECT ';
                END
            ELSE
                BEGIN
                    SET @Query = '{insertQuery}';
                END
            SELECT @UdfFilterQuery = ISNULL(@UdfFilterQuery + ' UNION ALL ', '') + filterQuery
            FROM   (SELECT 'select 
		distinct User_Id 
		from UDF_Summary 
		where ' + CASE WHEN fieldValue IS NULL THEN 'Field_Value_' + CAST (fieldId AS VARCHAR (10)) + ' is null ' ELSE 'Field_Value_' + CAST (fieldId AS VARCHAR (10)) + ' in ( select Item from dbo.UTIL_SplitString(''' + ISNULL(fieldValue, 'null') + ''','','') ' + ')' END AS filterQuery
                    FROM   OPENJSON (@udfFilterJson) WITH (fieldId NVARCHAR (20) '$.fieldId', fieldValue NVARCHAR (300) '$.fieldValue') AS udfFilter
                           INNER JOIN
                           Organisation_Meta_Data_Definitions
                           ON udfFilter.fieldId = Organisation_Meta_Data_Definitions.Field_ID) AS filters;
            IF ISNULL(@UdfFilterQuery, '') <> ''
                BEGIN
                    DECLARE @udfFilterCount AS INT = (SELECT count(1)
                                                      FROM   OPENJSON (@udfFilterJson));
                    SET @UdfFilterQuery = 'select User_Id from
								(
								' + @UdfFilterQuery + '
								)a group by User_Id having count(1) = ' + CAST (@udfFilterCount AS VARCHAR (5));
                    SET @Query = @Query + @UdfFilterQuery;
                END
        END
    IF @userId IS NOT NULL
        BEGIN
            IF @Query <> ''
                BEGIN
                    SET @Query = @Query + ' INTERSECT ';
                END
            ELSE
                BEGIN
                    SET @Query = '{insertQuery}';
                END
            SET @Query = @Query + N'select ' + CAST (@userId AS VARCHAR (10)) + ' as User_Id';
        END
    IF @adminUserId IS NOT NULL
       AND (SELECT COUNT(User_Id)
            FROM   GetAllowedUserIdsForAdminAccess(@adminUserId)) > 0
        BEGIN
            IF @Query <> ''
                BEGIN
                    SET @Query = @Query + ' INTERSECT ';
                END
            ELSE
                BEGIN
                    SET @Query = '{insertQuery}';
                END
            SET @Query = @Query + N'SELECT User_Id from GetAllowedUserIdsForAdminAccess(' + CAST (@adminUserId AS VARCHAR (10)) + ')';
        END
    IF (@userIds <> ''
        AND @userIds IS NOT NULL)
        BEGIN
            IF @Query <> ''
                BEGIN
                    SET @Query = @Query + ' INTERSECT ';
                END
            ELSE
                BEGIN
                    SET @Query = '{insertQuery}';
                END
            SET @Query = @Query + N'SELECT value as User_Id from string_split(''' + @userIds + ''','','')';
        END
    IF @userContexts IS NOT NULL
        BEGIN
            IF @Query <> ''
                BEGIN
                    SET @Query = @Query + ' INTERSECT ';
                END
            ELSE
                BEGIN
                    SET @Query = '{insertQuery}';
                END
            SET @Query = @Query + N'SELECT User_Id from Users where ISJSON(User_Contexts) = 1 
	and  
	exists
	(
		select
		1
		from
		OPENJSON(User_Contexts,''$'') as userContext INNER JOIN OPENJSON(''' + @userContexts + ''',''$'') as filterUserContext  on userContext.value = filterUserContext.value
	)
	';
        END
    IF @userStatus IS NOT NULL
        BEGIN
            IF @Query <> ''
                BEGIN
                    SET @Query = @Query + ' INTERSECT ';
                END
            ELSE
                BEGIN
                    SET @Query = '{insertQuery}';
                END
            SET @Query = @Query + N'SELECT User_Id from Users where User_Status = ' + CAST (@userStatus AS VARCHAR (1));
        END
    IF @additionalFilterQuery IS NOT NULL
        BEGIN
            IF @Query <> ''
                BEGIN
                    SET @Query = @Query + ' INTERSECT ';
                END
            ELSE
                BEGIN
                    SET @Query = '{insertQuery}';
                END
            SET @Query = @Query + @additionalFilterQuery;
        END
    IF @Query <> ''
        BEGIN
            SET @Query = REPLACE(@Query, '{insertQuery}', 'insert into #tblFilteredUserIds ');
            EXECUTE (@Query);
        END
    ELSE
        BEGIN
            INSERT INTO #tblFilteredUserIds
            SELECT User_Id
            FROM   Users;
        END
    IF @journeyId IS NOT NULL
        BEGIN
            DELETE #tblFilteredUserIds
            FROM   #tblFilteredUserIds
                   LEFT OUTER JOIN
                   journey_users
                   ON #tblFilteredUserIds.User_Id = journey_users.User_Id
                      AND journey_id = @journeyId
                   LEFT OUTER JOIN
                   #tblJourneyLaunchDateFilter
                   ON #tblJourneyLaunchDateFilter.learnerLaunchedDate = CAST (journey_users.Launched_Date AS DATE)
                      AND journey_id = @journeyId
            WHERE  journey_users.User_Id IS NULL
                   OR (@isLaunchedDateFilterAvailable <> 0
                       AND learnerLaunchedDate IS NULL);
        END
    IF @journeyIds IS NOT NULL
        BEGIN
            DELETE #tblFilteredUserIds
            FROM   #tblFilteredUserIds
                   LEFT OUTER JOIN
                   journey_users
                   ON #tblFilteredUserIds.User_Id = journey_users.User_Id
                      AND journey_id IN (SELECT value
                                         FROM   STRING_SPLIT (@journeyIds, ','))
            WHERE  journey_users.User_Id IS NULL;
        END
    SELECT #tblFilteredUserIds.User_Id
    FROM   #tblFilteredUserIds
           INNER JOIN
           Users
           ON #tblFilteredUserIds.User_Id = Users.User_Id
    WHERE  (User_Status != 2
            OR ISNULL(@includeInActiveUsers, 0) = 1)
           AND (Users.Is_Archived IS NULL
                OR Users.Is_Archived <> 1)
           AND (@userFilterApplied IS NULL
                OR #tblFilteredUserIds.User_Id = @filteredUserId);
END

---- End of Script 29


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
	DECLARE @ColumnEncrytpionEnabled NVARCHAR(50)
	SET @ColumnEncrytpionEnabled = (SELECT JSON_VALUE(Setting_Value,'$.piiDataEncyrpted') From Application_Settings Where Setting_Id = 41)

	DECLARE @moduleId INT 
	SET @moduleId = (SELECT TOP 1 Module_Id FROM Module_Activities_Mapping
							WHERE Activity_ID = @assignmentId);
	DECLARE @moduleAuthor INT 
	SET @moduleAuthor = (SELECT TOP 1 Module_Author FROM Modules
								WHERE Module_ID = @moduleId);
	DECLARE @allowGrading BIT 
	SET @allowGrading = (SELECT CAST(JSON_VALUE(Grading_Settings,'$.allowGrading') as BIT) 
								FROM Assignments WHERE Assignment_Id  = @assignmentId 
								AND Grading_Settings IS NOT NULL AND LEN(Grading_Settings) > 0);

    --The calling function GetAssignmentAnalyticsByUser has the same temp table name which conflicts, hencee renaming
	CREATE TABLE #tblUserIdList ( UserId INT )  
	INSERT INTO #tblUserIdList  
	SELECT User_Id FROM Module_Audiences WHERE Module_ID = @moduleId
	and User_Id in (SELECT User_Id FROM dbo.GetAllowedUserIdsForAdminAccess(@adminUserId))  
  
	IF NOT EXISTS (SELECT 1 FROM #tblUserIdList)  
	BEGIN  
		INSERT INTO #tblUserIdList  
		SELECT User_Id FROM Module_Audiences  
		WHERE Module_Id = @moduleId;
	END
  
    DECLARE @EvaluatorId INT 
	SET @EvaluatorId = @moduleAuthor;
	DECLARE @EvaluatorsJson NVARCHAR(MAX) 
	SET @EvaluatorsJson = (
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
	CREATE TABLE #tblAssignmentGradingStatusDetails
	(  
		Assignment_Id INT,  
		Participant_User_Id INT,
		Participant_Status INT,
		GradedByUserId INT,
		User_Score INT NULL,
		Comment NVARCHAR(MAX) NULL
	)
	-- Inserting all graded info for module author
	INSERT INTO #tblAssignmentGradingStatusDetails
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
	INSERT INTO #tblAssignmentGradingStatusDetails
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

    -- For all user Ids in #tblUserIdList, getting their assignment participant status.  
	INSERT INTO #tblAssignmentScores    
	SELECT      @assignmentId,
				USER_IDS.UserId,
				MAX(CASE WHEN G.Participant_Status is null THEN 0 ELSE G.Participant_Status END) AS Participant_Status,
				'[' + STRING_AGG(CAST(G.GradedByUserId AS nvarchar(MAX)), ',') + ']'
	FROM        #tblUserIdList USER_IDS  
	LEFT JOIN   #tblAssignmentGradingStatusDetails G ON G.Participant_User_Id = USER_IDS.UserId
    WHERE       G.Assignment_Id = @assignmentId
	GROUP BY    USER_IDS.UserId 

	UPDATE #tblAssignmentScores
	SET    Participant_Status = (	
			CASE WHEN @allowGrading = 1
				 THEN CASE WHEN @EvaluatorId IN (SELECT value from OPENJSON(Graded_By_User_Ids)) THEN 4 ELSE 3 END
				 ELSE CASE WHEN @EvaluatorId IN (SELECT value from OPENJSON(Graded_By_User_Ids)) THEN 6 ELSE 5 END
			END)
	WHERE Participant_Status = 2
	DECLARE @Query NVARCHAR(MAX)
	SET @Query='SELECT Module_Audiences.User_Id  
	FROM       Module_Audiences   
	INNER JOIN Users on Module_Audiences.User_Id = Users.User_Id  
	INNER JOIN Module_Activities_Mapping on Module_Audiences.Module_Id = Module_Activities_Mapping.Module_Id  
	LEFT  JOIN #tblAssignmentScores on  Module_Activities_Mapping.Activity_Id = #tblAssignmentScores.Assignment_Id   
				AND Module_Audiences.User_Id = #tblAssignmentScores.User_Id  
	INNER JOIN #tblUserIdList USER_IDS ON USER_IDS.UserId = Module_Audiences.User_Id
	WHERE Module_Activities_Mapping.Activity_Id = '+cast(@assignmentId as varchar(20))
    +' AND ISNULL(Participant_Status,0) = '+cast(@participantStatus as varchar(20))  
	+' ORDER BY '+IIF('true' = @ColumnEncrytpionEnabled,' Users.UPDATED_ON',' Users.Display_Name')   
	+' OFFSET '+cast(@offset as varchar(20))+' ROWS   
	FETCH NEXT '+cast(@fetchCount as varchar(20))+' ROWS ONLY
	'
	EXEC(@Query)
END


GO
---- End of Script 30


CREATE OR ALTER   PROCEDURE [dbo].[GetAssignmentParticipantResponses]
 @assignmentId INT,  
 @adminUserId INT  
AS  
BEGIN  
  
--DROP TABLE IF EXISTS #tblUserIds  
  
DECLARE @QuestionColumnName AS NVARCHAR(MAX)  
DECLARE @UdfColumnName AS NVARCHAR(MAX)  
DECLARE @UdfSelectColumnName AS NVARCHAR(MAX)  
DECLARE @Query AS NVARCHAR(MAX)  
DECLARE @QuestionSelectColumnName AS NVARCHAR(MAX)  
DECLARE @totalGrading DECIMAL(18,2)   
DECLARE @allowGrading BIT  
DECLARE @hasMultipleEvaluators BIT  
  
SET @allowGrading =   
(  
 select cast(JSON_VALUE(Grading_Settings,'$.allowGrading') as BIT) from Assignments   
 where   
 Assignment_Id = @assignmentId and  
 Grading_Settings is not null and  
 Grading_Settings <> '' and  
 ISJSON(Grading_Settings) > 0  
)  
  
IF @allowGrading = 1  
BEGIN  
 DECLARE @evaluatorsCount INT  
 DECLARE @activityMetaInformation NVARCHAR(MAX) = (select Activity_Meta_Information from Activities where Activity_Id = @assignmentId)  
 IF @activityMetaInformation is not null and @activityMetaInformation <> '' and ISJSON(@activityMetaInformation) > 0  
 BEGIN  
  SET @evaluatorsCount =  
  (  
   select  
   COUNT(1)  
   from  
   OPENJSON(@activityMetaInformation,'$.evaluators')  
  )  
  IF @evaluatorsCount > 0  
  BEGIN  
   SET @hasMultipleEvaluators = 1  
  END  
 END  
END  
  
DECLARE @moduleId INT = (SELECT TOP 1 Module_Id FROM Module_Activities_Mapping  
      WHERE Activity_ID = @assignmentId);  
  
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
  
SELECT @QuestionColumnName= ISNULL(@QuestionColumnName + ',','')   
       + '[' + QuestionText + ']'  
FROM   
(  
select  cast(Question_Id as varchar(128))  as QuestionText from   
Question_Collection   
where Question_Context_Id = @assignmentId and Question_Context_Type = 2 and ISJSON(Question_Definition) = 1  
  
) AS columnNames  
  
SELECT @QuestionSelectColumnName= ISNULL(@QuestionSelectColumnName + ',','')   
        + QuestionText   
FROM   
(  
select    
'MAX([' + cast(Question_Id as varchar(128))  + '])'  
+ ' AS '  
+ '[' +   
case when len(cast(ROW_NUMBER() OVER(ORDER BY Question_Id ASC) as varchar(50)) + '. ' + STRING_AGG(cast(ISNULL(JSON_VALUE(value,'$.text'),'')as NVARCHAR(MAX)), ' ')) > 128  
then  
cast(cast(ROW_NUMBER() OVER(ORDER BY Question_Id ASC) as varchar(50)) + '. ' + STRING_AGG(cast(ISNULL(REPLACE(JSON_VALUE(value,'$.text'),']',']]'),'')as NVARCHAR(MAX)), ' ') as nvarchar(123))+' ...]'   
else   
cast(cast(ROW_NUMBER() OVER(ORDER BY Question_Id ASC) as varchar(50)) + '. ' + STRING_AGG(cast(ISNULL(REPLACE(JSON_VALUE(value,'$.text'),']',']]'),'')as NVARCHAR(MAX)), ' ') as nvarchar(128))  + ']'  
end  
as QuestionText from   
Question_Collection   
CROSS APPLY OPENJSON(Question_Collection.Question_Definition, '$.blocks') as Questions  
where Question_Context_Id = @assignmentId and Question_Context_Type = 2 and ISJSON(Question_Definition) = 1  
group by Question_Context_Id,Question_Id  
) AS columnNames  
  
  
SELECT @UdfSelectColumnName= ISNULL(@UdfSelectColumnName + ',','')   
       + CONCAT('MAX(',QUOTENAME(Field_Name),')',' as ',QUOTENAME(Field_Name))  
FROM (SELECT DISTINCT Field_Name FROM Organisation_Meta_Data_Definitions) AS columnNames  
  
SELECT @UdfColumnName= ISNULL(@UdfColumnName + ',','')   
       + QUOTENAME(Field_Name)  
FROM (SELECT DISTINCT Field_Name FROM Organisation_Meta_Data_Definitions) AS columnNames  
  
IF @allowGrading =  1  
BEGIN  
 SET @totalGrading =   
 (  
  select SUM(cast(maxPoint as DECIMAL(18,2))) from Assignments   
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
  ISNULL(maxPoint,'') <> '' and Assignment_Id = @assignmentId  
 )  
END  
  
SET @Query =   
N'  
select   
[User Name],  
[User Id],  
[User Status],  
[User Email],  
' + IIF(@allowGrading = 1, 'CAST(ROUND(SUM(averageGrade),2) as DECIMAL(18,2)) as [' + IIF(@hasMultipleEvaluators = 1,'Average Score','Score') + ' (out of ' + ISNULL(cast(@totalGrading as varchar(10)),'') + ')],', '') + '  
' + IIF(@allowGrading = 1 and @hasMultipleEvaluators = 1, 'CAST(ROUND(SUM(myGrade),2) as DECIMAL(18,2)) as [My Score (out of ' + ISNULL(cast(@totalGrading as varchar(10)),'') + ')],', '') + '  
' + @QuestionSelectColumnName + ',  
' + @UdfSelectColumnName + '  
from  
(  
 select   
 Question_Collection.Question_Id,  
 Users.Display_Name as [User Name],  
 Users.User_Name as [User Id],  
 case when User_Status = 1 then ''Active'' when User_Status = 2 then ''Inactive'' when User_Status = 3 then ''Locked'' else ''Active'' end as [User Status],  
 Email as [User Email],  
 cast(Question_Collection.Question_Id as varchar(128))  AS QuestionText,  
 (  
  select STRING_AGG(cast(ISNULL(JSON_VALUE(value,''$.text''),'''')as NVARCHAR(MAX)),'' '')  
  from   
  OPENJSON(User_Response, ''$.blocks'')  
 )  
 AS UserResponseText,  
 Organisation_Meta_Data_Definitions.Field_Name as fieldName,  
 case when lower(Field_Type) = ''string'' then User_Meta_Data.Field_Value else List_Item_Value end as fieldValue'  
 +  
  IIF  
  (  
   @allowGrading = 1,   
   ',(  
    case when User_Response_MetaData is not null and User_Response_MetaData <> '''' and ISJSON(User_Response_MetaData) > 0  
    then   
     cast(JSON_VALUE(User_Response_MetaData,''$.averageGrade'') as DECIMAL(18,2))  
    end  
   ) as averageGrade'  
   +  
    IIF  
    (  
     @hasMultipleEvaluators = 1,  
     '  
     ,(  
      case when  User_Response_MetaData is not null and User_Response_MetaData <> '''' and ISJSON(User_Response_MetaData) > 0  
	    AND JSON_VALUE(User_Response_MetaData,''$.gradedByUserId'') = ' + cast(@adminUserId as varchar(10)) + '   
      then  
       JSON_VALUE(User_Response_MetaData,''$.grade'')  
      else  
	  Case When  User_Response_MetaData is not null and User_Response_MetaData <> '''' and ISJSON(User_Response_MetaData) > 0  
	  then
       (  
        select  
        grade  
        from  
        OPENJSON (User_Response_MetaData,''$.additionalEvaluations'')  
        WITH  
        (  
         grade DECIMAL(18,2) ''$.grade'',  
         gradedByUserId INT ''$.gradedByUserId''  
        )  
        where gradedByUserId = ' + cast(@adminUserId as varchar(10)) + '  
       )  
	   else
	   null
      end  
	end
     ) as myGrade'  
    ,'')  
   , ''  
  )  
 +  
 '  
 from Question_Collection   
 inner join Question_User_Responses on Question_Collection.Question_Id = Question_User_Responses.Question_Id  
 inner join Users on Question_User_Responses.User_Id = Users.User_Id  
 left join User_Meta_Data on Users.User_Id = User_Meta_Data.User_Id  
 left join Organisation_Meta_Data_Definitions on User_Meta_Data.Field_Id = Organisation_Meta_Data_Definitions.Field_Id  
 left join User_Defined_Fields_List_Master on User_Meta_Data.Field_Id = User_Defined_Fields_List_Master.Field_Id and User_Meta_Data.Field_Value = cast(User_Defined_Fields_List_Master.List_Item_Id as nvarchar(300))  
 inner join #tblUserIds USER_IDS ON USER_IDS.UserId = Question_User_Responses.User_Id  
 where Question_Context_Id = ' + cast(@assignmentId as varchar(20)) + ' and Question_Context_Type = 2 and ISJSON(Question_Definition) = 1 and ISJSON(User_Response) = 1  
 and exists  
 (  
  select Participant_User_Id from Assignment_Participants  
  where Assignment_Id = ' + cast(@assignmentId as varchar(20)) + '   
  and Participant_User_Id = Question_User_Responses.User_Id  
  and Participant_Status = 2  
 )  
 ) as sourcetable  
PIVOT   
(  
 MAX(UserResponseText) FOR QuestionText in (' + @QuestionColumnName + ')  
) as PivotTable  
PIVOT   
(  
 MAX(fieldValue) FOR fieldName in (' + @UdfColumnName + ')  
) as PivotTable1  
group by  
[User Name],  
[User Id],  
[User Status],  
[User Email]  
'  
  
EXEC(@Query)  
  
END  
GO 
  
---- End of Script 31


SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER PROCEDURE GetBatchDetailListForLearner
(
    @userId INT = 0,
	@moduleId INT,
	@fetchCount INT = 10,
	@offset INT = 0,
	@filter INT  = 1, -- 1 - ALL 2 - Enrolled Modules
	@sortOrder NVARCHAR(10) = 'asc'
)
AS
BEGIN
    DECLARE @Query NVARCHAR(MAX);
	DECLARE @totalCountQuery NVARCHAR(MAX);
	DECLARE @audiencesQuery NVARCHAR(MAX);

	SET @audiencesQuery = '';

-- DROP TABLE IF EXISTS #userBatches
-- DROP TABLE IF EXISTS #batchesList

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
---- End of Script 32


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

DECLARE @ColumnEncrytpionEnabled NVARCHAR(50)
SET @ColumnEncrytpionEnabled = (SELECT JSON_VALUE(Setting_Value,'$.piiDataEncyrpted') From Application_Settings Where Setting_Id = 41)

IF(@orderBy is null OR @orderBy = '' OR ('true' = @ColumnEncrytpionEnabled AND @orderBy = 'batchAuthorName'))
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
    WHEN 'batchId'     THEN cast(batchId as nvarchar(10))
    WHEN 'batchName'   THEN batchName 
	WHEN 'batchStartDate'   THEN CONVERT(VARCHAR(20),batchStartDate,112)
	WHEN 'batchMetaData' THEN batchMetaData
    WHEN 'batchStatus' THEN cast(batchStatus as nvarchar(10))
    WHEN 'moduleId' THEN cast(moduleId as nvarchar(10))
    END
END,
CASE WHEN @orderByType = 'desc' THEN
    CASE @orderBy 
    WHEN 'batchId'     THEN cast(batchId as nvarchar(10))
    WHEN 'batchName'   THEN batchName 
	WHEN 'batchStartDate'   THEN CONVERT(VARCHAR(20),batchStartDate,112)
	WHEN 'batchMetaData' THEN batchMetaData
    WHEN 'batchStatus' THEN cast(batchStatus as nvarchar(10))
    WHEN 'moduleId' THEN cast(moduleId as nvarchar(10))
END
END DESC
OFFSET @offset ROWS FETCH NEXT @limit ROWS ONLY

select #tblFilteredBatches.*,Users.Display_Name as batchAuthorName  from #tblFilteredBatches INNER JOIN USERS ON Users.User_Id = batchAuthorId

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
---- End of Script 33


/****** Object:  StoredProcedure [dbo].[GetBatchOverlaps]    Script Date: 6/23/2020 2:13:18 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE OR ALTER PROCEDURE [dbo].[GetBatchOverlaps]
	 @userIds VARCHAR(MAX),	 
	 @startDate DATETIME,
	 @endDate DATETIME,
	 @batchId INT
AS
BEGIN
	
CREATE TABLE #tblUserIds
(
	userId INT
);

INSERT INTO #tblUserIds 
   SELECT value FROM string_split(@userIds,',');


SELECT 
u.User_Id as userId,
u.User_Name as userName, 
u.Display_Name as userFullName,
mb.Batch_Id as batchId,
mb.Batch_Name as batchName,
m.Module_Name as moduleName,
mb.Batch_Start_Date as batchStartDate,
mb.Batch_End_Date as batchEndDate
from Classroom_Module_Users cmu
JOIN Module_Batches mb on cmu.Batch_Id = mb.Batch_Id
JOIN #tblUserIds on cmu.User_Id = #tblUserIds.userId
JOIN Modules m on mb.Module_Id = m.Module_Id
JOIN Users u on cmu.User_Id = u.User_Id
WHERE 
CONVERT(date, mb.Batch_Start_Date) between CONVERT(date,@startDate) and CONVERT(date,@endDate)
OR CONVERT(date, mb.Batch_End_Date) between CONVERT(date,@startDate) and CONVERT(date,@endDate)
OR (CONVERT(date, mb.Batch_Start_Date) < CONVERT(date,@startDate) AND CONVERT(date, mb.Batch_End_Date) > CONVERT(date,@endDate))
AND cmu.Batch_Id != @batchId

END
---- End of Script 34


SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO 

CREATE OR ALTER PROCEDURE [dbo].[GetBuzzPostsDetails]	
	@buzzPostId INT
AS
BEGIN

--DROP TABLE IF EXISTS #tblBuzzPosts

CREATE TABLE #tblBuzzPosts
(
BuzzPost_Id INT,
contextId INT,
Updated_On DATETIME,
Created_By INT,
Status INT,
contextName NVARCHAR(300),
moduleName NVARCHAR(300)
)

INSERT INTO #tblBuzzPosts
	SELECT 
		BuzzPosts.BuzzPost_Id,
		BuzzPosts.Buzz_Context_Id,
		BuzzPosts.Updated_On,
		BuzzPosts.Created_By,
		BuzzPosts.Status,
		IIF(BuzzPosts.Buzz_Context_Type = 4, 
				Teams.Team_Name, 
				Skills.Skill_Name
			) as contextName,
		Module_Name as ModuleName  
	FROM BuzzPosts
	LEFT JOIN Skills ON Skills.Skill_ID = BuzzPosts.Buzz_Context_Id
	LEFT JOIN Teams ON Teams.Team_Id = BuzzPosts.Buzz_Context_Id AND BuzzPosts.Buzz_Context_Type = 4
	LEFT JOIN Modules ON Module_ID = BuzzPosts.Buzz_Context_Id
	WHERE BuzzPosts.BuzzPost_Id = @buzzPostId

SELECT 
	BuzzPosts.BuzzPost_Id as buzzPostId,
	BuzzPosts.Created_By as createdBy,
	BuzzPost_Content as buzzPostContent,
	View_Count as viewCount,
	Display_Name as authorName,
	( 
		SELECT
			User_Id,
			Field_Id,
			Field_Value
		FROM User_Meta_Data
		WHERE User_Meta_Data.User_Id = Users.User_Id
		FOR JSON PATH
	) as userMetaListJson,
	Profile_Pic as authorProfileImage,
	Video_Reply_Count as videoReplyCount,
	Audio_Reply_Count as audioReplyCount,
	Buzz_Context_Id as buzzPostContextId,
	BuzzPost_Share_Type as buzzPostShareType,
	Text_Reply_Count as textReplyCount,
	contextName,
	moduleName,
	BuzzPosts.Status as status,
	BuzzPosts.Created_On createdOn,
	BuzzPost_Type as buzzPostType,
	( 
		SELECT  
		BuzzPost_Audience.User_Id as userId 
		from BuzzPost_Audience
		where BuzzPost_Audience.BuzzPost_Id = BuzzPosts.BuzzPost_Id
		FOR JSON PATH
	) as audiencesJson,
	BuzzPost_MetaData as buzzPostMetaData,
	( 
		SELECT 
		BuzzPost_Id as buzzPostId,
		Attachment_Id as attachmentId,
		Attachment_MetaData as attachmentMetaData,
		File_Extn as fileExtension,
		Orginal_File_Url as fileUrl,
		Is_Downloadable as isDownloadable
		FROM BuzzPost_Attachments
		WHERE BuzzPost_Id = BuzzPosts.BuzzPost_Id
		FOR JSON PATH
	) as attachmentsJson
	FROM #tblBuzzPosts
INNER JOIN BuzzPosts on #tblBuzzPosts.BuzzPost_Id = BuzzPosts.BuzzPost_Id 
INNER JOIN Users on BuzzPosts.Created_By = Users.User_Id 
WHERE BuzzPosts.BuzzPost_Id = @buzzPostId

END

GO
---- End of Script 35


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
    DECLARE @inludeAllShareTypes AS BIT;
    DECLARE @Query AS NVARCHAR (MAX);
    DECLARE @OrderByQuery AS NVARCHAR (MAX);
    DECLARE @OrdeByType AS NVARCHAR (100);
    DECLARE @DateFilterQuery AS NVARCHAR (MAX);
    DECLARE @RelevanceQuery AS NVARCHAR (MAX);
    DECLARE @CommentedQuery AS NVARCHAR (MAX);
    DECLARE @searchQuery AS NVARCHAR (MAX);
    DECLARE @getAllPosts AS BIT;
    SET @inludeAllShareTypes = 0;
    SET @CommentedQuery = '';
    SET @getAllPosts = 0;
    IF (@shareType IS NULL)
        SET @inludeAllShareTypes = 1;
    IF (@relevanceFilters IS NULL
        OR LEN(@relevanceFilters) = 0)
        SET @getAllPosts = 1;
    DECLARE @tblContextIdsCount AS INT;
    SET @tblContextIdsCount = 0;
    DECLARE @tblContextIds TABLE (
        Context_Id INT);
    DECLARE @tblRelevanceIds TABLE (
        Relevance_Id INT);
    IF (@contextIds IS NOT NULL
        AND LEN(@contextIds) > 0)
        BEGIN
            INSERT INTO @tblContextIds
            SELECT Item
            FROM   UTIL_SplitString(@contextIds, ',');
            SELECT @tblContextIdsCount = COUNT(*)
            FROM   @tblContextIds;
        END
    IF (@relevanceFilters IS NOT NULL
        AND LEN(@relevanceFilters) > 0)
        BEGIN
            INSERT INTO @tblRelevanceIds
            SELECT Item
            FROM   UTIL_SplitString(@relevanceFilters, ',');
        END
    DECLARE @canIncludeMyPosts AS BIT;
    DECLARE @canIncludeOtherPosts AS BIT;
    DECLARE @canIncludeCommentedPosts AS BIT;
    SET @canIncludeMyPosts = 0;
    SET @canIncludeOtherPosts = 0;
    SET @canIncludeCommentedPosts = 0;
    IF EXISTS (SELECT TOP 1 *
               FROM   @tblRelevanceIds
               WHERE  Relevance_Id = 1)
        BEGIN
            SET @canIncludeMyPosts = 1;
        END
    IF EXISTS (SELECT TOP 1 *
               FROM   @tblRelevanceIds
               WHERE  Relevance_Id = 2)
        BEGIN
            SET @canIncludeOtherPosts = 1;
        END
    IF EXISTS (SELECT TOP 1 *
               FROM   @tblRelevanceIds
               WHERE  Relevance_Id = 3)
        BEGIN
            SET @canIncludeCommentedPosts = 1;
        END
    IF (@canIncludeMyPosts = 1
        AND @canIncludeOtherPosts = 1)
        BEGIN
            SET @getAllPosts = 1;
        END
    IF OBJECT_ID('tempdb..#tblProgramIds') IS NOT NULL
        DROP TABLE #tblProgramIds;
    IF OBJECT_ID('tempdb..#tblBuzzPosts') IS NOT NULL
        DROP TABLE #tblBuzzPosts;
    CREATE TABLE #tblProgramIds (
        Program_Id INT
    );
    CREATE TABLE #tblBuzzPosts (
        BuzzPost_Id INT           ,
        contextId   INT           ,
        Updated_On  DATETIME      ,
        Created_By  INT           ,
        Status      INT           ,
        contextName NVARCHAR (300)
    );
    CREATE TABLE #tblProgramBuzzPosts (
        BuzzPost_Id INT           ,
        contextId   INT           ,
        Updated_On  DATETIME      ,
        Created_By  INT           ,
        Status      INT           ,
        contextName NVARCHAR (300)
    );
    CREATE TABLE #tblSkillBuzzPosts (
        BuzzPost_Id INT           ,
        contextId   INT           ,
        Updated_On  DATETIME      ,
        Created_By  INT           ,
        Status      INT           ,
        contextName NVARCHAR (300)
    );
    CREATE TABLE #tblModuleBuzzPosts (
        BuzzPost_Id INT           ,
        contextId   INT           ,
        Updated_On  DATETIME      ,
        Created_By  INT           ,
        Status      INT           ,
        contextName NVARCHAR (300)
    );
    CREATE TABLE #tblDirectProgramBuzzPosts (
        BuzzPost_Id INT           ,
        contextId   INT           ,
        Updated_On  DATETIME      ,
        Created_By  INT           ,
        Status      INT           ,
        contextName NVARCHAR (300)
    );
    CREATE TABLE #tblTeamBuzzPosts (
        BuzzPost_Id INT           ,
        contextId   INT           ,
        Updated_On  DATETIME      ,
        Created_By  INT           ,
        Status      INT           ,
        contextName NVARCHAR (300)
    );
    CREATE TABLE #tblOpenBuzzPosts (
        BuzzPost_Id INT           ,
        contextId   INT           ,
        Updated_On  DATETIME      ,
        Created_By  INT           ,
        Status      INT           ,
        contextName NVARCHAR (300)
    );
    CREATE TABLE #tblDirectBuzzPosts (
        BuzzPost_Id INT           ,
        contextId   INT           ,
        Updated_On  DATETIME      ,
        Created_By  INT           ,
        Status      INT           ,
        contextName NVARCHAR (300)
    );
    CREATE TABLE #tblDraftPosts (
        BuzzPost_Id INT           ,
        contextId   INT           ,
        Updated_On  DATETIME      ,
        Created_By  INT           ,
        Status      INT           ,
        contextName NVARCHAR (300)
    );
    CREATE TABLE #tblRelevancePosts (
        BuzzPost_Id INT
    );
    CREATE TABLE #tmpBuzzPostss (
        uniqueId            INT            IDENTITY (1, 1) PRIMARY KEY,
        buzzPostId          INT            NOT NULL,
        buzzPostContent     NVARCHAR (MAX) NOT NULL,
        buzzPostContextId   INT            NOT NULL,
        buzzPostShareType   INT            NOT NULL,
        buzzPostContextType INT            NOT NULL,
        buzzPostType        INT            NOT NULL,
        buzzPostMetaData    NVARCHAR (MAX) NOT NULL,
        createdOn           DATETIME       NOT NULL,
        updatedOn           DATETIME       NOT NULL,
        createdBy           INT            NOT NULL,
        status              INT            NOT NULL,
        viewCount           INT            NOT NULL,
        audioReplyCount     INT            NOT NULL,
        videoReplyCount     INT            NOT NULL,
        textReplyCount      INT            NOT NULL,
        attachmentsJson     NVARCHAR (MAX),
        isUnRead            BIT            NOT NULL,
        authorId            INT           ,
        authorProfileImage  NVARCHAR (500),
        commentedText       NVARCHAR (MAX),
        contextName         NVARCHAR (200),
        businessRoleName    NVARCHAR (200)
    );
    CREATE TABLE #tmpUniqueBuzzPostIds (
        buzzPostId INT NOT NULL
    );
    IF @programId IS NOT NULL
        INSERT INTO #tblProgramIds
        SELECT @programId AS Program_Id;
    ELSE
        INSERT INTO #tblProgramIds
        SELECT DISTINCT Program_Id
        FROM   Skill_Users_Mapping
               INNER JOIN
               Skills
               ON Skill_Users_Mapping.Skill_Id = Skills.Skill_Id
        WHERE  User_Id = @userId;
    IF @inludeAllShareTypes = 1
       OR @shareType = 1
        BEGIN
            INSERT INTO #tblProgramBuzzPosts
            SELECT BuzzPosts.BuzzPost_Id,
                   BuzzPosts.Buzz_Context_Id,
                   BuzzPosts.Updated_On,
                   BuzzPosts.Created_By,
                   BuzzPosts.Status,
                   (SELECT TOP 1 Program_Name
                    FROM   Programs
                    WHERE  Program_Id = BuzzPosts.Buzz_Context_Id) AS contextName
            FROM   BuzzPosts
            WHERE  BuzzPost_Share_Type = 1
                   AND ((@tblContextIdsCount = 0
                         AND Buzz_Context_Id IN (SELECT Program_Id
                                                 FROM   #tblProgramIds))
                        OR Buzz_Context_Id IN (SELECT Context_Id
                                               FROM   @tblContextIds))
                   AND Status = 2
                   AND BuzzPost_Type = @buzzPostType
                   AND BuzzPosts.BuzzPost_Id > ISNULL(@latestBuzzId, 0);
        END
    IF @inludeAllShareTypes = 1
       OR @shareType = 3
        BEGIN
            INSERT INTO #tblSkillBuzzPosts
            SELECT BuzzPosts.BuzzPost_Id,
                   BuzzPosts.Buzz_Context_Id,
                   BuzzPosts.Updated_On,
                   BuzzPosts.Created_By,
                   BuzzPosts.Status,
                   Skill_Name AS contextName
            FROM   BuzzPosts
                   INNER JOIN
                   Skill_Users_Mapping
                   ON BuzzPosts.Buzz_Context_Id = Skill_Users_Mapping.Skill_ID
                      AND BuzzPost_Share_Type = 3
                   INNER JOIN
                   Skills
                   ON Skill_Users_Mapping.Skill_Id = Skills.Skill_Id
            WHERE  BuzzPost_Share_Type = 3
                   AND Skill_Users_Mapping.User_Id = @userId
                   AND ((@tblContextIdsCount = 0)
                        OR Buzz_Context_Id IN (SELECT Context_Id
                                               FROM   @tblContextIds))
                   AND Status = 2
                   AND BuzzPost_Type = @buzzPostType
                   AND BuzzPosts.BuzzPost_Id > ISNULL(@latestBuzzId, 0);
        END
    IF @inludeAllShareTypes = 1
       OR @shareType = 7
        BEGIN
            INSERT INTO #tblModuleBuzzPosts
            SELECT BuzzPosts.BuzzPost_Id,
                   BuzzPosts.Buzz_Context_Id,
                   BuzzPosts.Updated_On,
                   BuzzPosts.Created_By,
                   BuzzPosts.Status,
                   Module_Name AS contextName
            FROM   BuzzPosts
                   INNER JOIN
                   Module_Audiences
                   ON BuzzPosts.Buzz_Context_Id = Module_Audiences.Module_ID
                      AND BuzzPost_Share_Type = 7
                   INNER JOIN
                   Modules
                   ON Modules.Module_ID = Module_Audiences.Module_ID
            WHERE  BuzzPost_Share_Type = 7
                   AND Module_Audiences.User_Id = @userId
                   AND ((@tblContextIdsCount = 0)
                        OR Buzz_Context_Id IN (SELECT Context_Id
                                               FROM   @tblContextIds))
                   AND Status = 2
                   AND BuzzPost_Type = @buzzPostType
                   AND BuzzPosts.BuzzPost_Id > ISNULL(@latestBuzzId, 0);
            INSERT INTO #tblModuleBuzzPosts
            SELECT BuzzPosts.BuzzPost_Id,
                   BuzzPosts.Buzz_Context_Id,
                   BuzzPosts.Updated_On,
                   BuzzPosts.Created_By,
                   BuzzPosts.Status,
                   Module_Name AS contextName
            FROM   BuzzPosts
                   INNER JOIN
                   Modules
                   ON Modules.Module_ID = BuzzPosts.Buzz_Context_Id
                   INNER JOIN
                   Skill_Users_Mapping AS SU
                   ON SU.Skill_ID = Modules.Skill_ID
                      AND User_Context_Id = 1
                   INNER JOIN
                   Skills AS S
                   ON S.Skill_ID = SU.Skill_Id
            WHERE  BuzzPost_Share_Type = 7
                   AND SU.User_Id = @userId
                   AND ((@tblContextIdsCount = 0)
                        OR Buzz_Context_Id IN (SELECT Context_Id
                                               FROM   @tblContextIds))
                   AND Status = 2
                   AND BuzzPost_Type = 1
                   AND BuzzPosts.BuzzPost_Id > ISNULL(0, 0);
        END
    IF @inludeAllShareTypes = 1
       OR @shareType = 2
       OR @shareType = 1
        BEGIN
            INSERT INTO #tblDirectProgramBuzzPosts
            SELECT BuzzPosts.BuzzPost_Id,
                   BuzzPosts.Buzz_Context_Id,
                   BuzzPosts.Updated_On,
                   BuzzPosts.Created_By,
                   BuzzPosts.Status,
                   NULL AS contextName
            FROM   BuzzPosts
                   INNER JOIN
                   BuzzPost_Audience
                   ON BuzzPosts.BuzzPost_Id = BuzzPost_Audience.BuzzPost_Id
            WHERE  BuzzPost_Share_Type = 2
                   AND (BuzzPost_Audience.User_Id = @userId
                        OR BuzzPosts.Created_By = @userId)
                   AND (BuzzPost_Type != 1
                        OR Buzz_Context_Id IN (SELECT Program_Id
                                               FROM   #tblProgramIds))
                   AND Status = 2
                   AND BuzzPost_Type = @buzzPostType
                   AND BuzzPosts.BuzzPost_Id > ISNULL(@latestBuzzId, 0);
        END
    IF @inludeAllShareTypes = 1
       OR @shareType = 4
        BEGIN
            INSERT INTO #tblTeamBuzzPosts
            SELECT BuzzPosts.BuzzPost_Id,
                   BuzzPosts.Buzz_Context_Id,
                   BuzzPosts.Updated_On,
                   BuzzPosts.Created_By,
                   BuzzPosts.Status,
                   Team_Name AS contextName
            FROM   BuzzPosts
                   INNER JOIN
                   Team_Members
                   ON BuzzPosts.Buzz_Context_Id = Team_Members.Team_Id
                      AND BuzzPost_Share_Type = 4
                   INNER JOIN
                   Teams
                   ON Team_Members.Team_Id = Teams.Team_Id
            WHERE  BuzzPost_Share_Type = 4
                   AND (@tblContextIdsCount = 0
                        OR Teams.Team_Id IN (SELECT Context_Id
                                             FROM   @tblContextIds))
                   AND Member_Id = @userId
                   AND Member_Status = 2
                   AND Status = 2
                   AND BuzzPost_Type = @buzzPostType
                   AND BuzzPosts.BuzzPost_Id > ISNULL(@latestBuzzId, 0);
        END
    IF @inludeAllShareTypes = 1
       OR @shareType = 5
        BEGIN
            INSERT INTO #tblSkillBuzzPosts
            SELECT BuzzPosts.BuzzPost_Id,
                   BuzzPosts.Buzz_Context_Id,
                   BuzzPosts.Updated_On,
                   BuzzPosts.Created_By,
                   BuzzPosts.Status,
                   NULL AS contextName
            FROM   BuzzPosts
            WHERE  BuzzPost_Share_Type = 5
                   AND Status = 2
                   AND BuzzPost_Type = @buzzPostType
                   AND BuzzPosts.BuzzPost_Id > ISNULL(@latestBuzzId, 0);
        END
    IF @inludeAllShareTypes = 1
       OR @shareType = 6
        BEGIN
            INSERT INTO #tblSkillBuzzPosts
            SELECT BuzzPosts.BuzzPost_Id,
                   BuzzPosts.Buzz_Context_Id,
                   BuzzPosts.Updated_On,
                   BuzzPosts.Created_By,
                   BuzzPosts.Status,
                   NULL AS contextName
            FROM   BuzzPosts
                   INNER JOIN
                   BuzzPost_Audience
                   ON BuzzPosts.BuzzPost_Id = BuzzPost_Audience.BuzzPost_Id
            WHERE  BuzzPost_Share_Type = 6
                   AND (BuzzPost_Audience.User_Id = @userId
                        OR (BuzzPosts.Created_By = @userId
                            AND BuzzPost_MetaData NOT LIKE '%journey%'))
                   AND Status = 2
                   AND BuzzPost_Type = @buzzPostType
                   AND BuzzPosts.BuzzPost_Id > ISNULL(@latestBuzzId, 0);
        END
    IF @isDraftIncluded = 1
        BEGIN
            INSERT INTO #tblDraftPosts
            SELECT BuzzPosts.BuzzPost_Id,
                   BuzzPosts.Buzz_Context_Id,
                   BuzzPosts.Updated_On,
                   BuzzPosts.Created_By,
                   BuzzPosts.Status,
                   NULL AS contextName
            FROM   BuzzPosts
            WHERE  (@inludeAllShareTypes = 1
                    OR BuzzPosts.BuzzPost_Share_Type = @shareType)
                   AND (@tblContextIdsCount = 0
                        OR (BuzzPosts.Buzz_Context_Id IN (SELECT Context_Id
                                                          FROM   @tblContextIds)))
                   AND BuzzPosts.Created_By = @userId
                   AND Status = 1
                   AND BuzzPosts.BuzzPost_Id > ISNULL(@latestBuzzId, 0);
        END
    BEGIN
        INSERT INTO #tblBuzzPosts
        SELECT *
        FROM   #tblProgramBuzzPosts
        UNION
        SELECT *
        FROM   #tblSkillBuzzPosts
        UNION
        SELECT *
        FROM   #tblDirectBuzzPosts
        UNION
        SELECT *
        FROM   #tblDirectProgramBuzzPosts
        UNION
        SELECT *
        FROM   #tblTeamBuzzPosts
        UNION
        SELECT *
        FROM   #tblOpenBuzzPosts
        UNION
        SELECT *
        FROM   #tblDraftPosts
        UNION
        SELECT *
        FROM   #tblModuleBuzzPosts;
    END
    SET @totalBuzzCount = (SELECT COUNT(1)
                           FROM   #tblBuzzPosts);
    SET @OrdeByType = CASE WHEN @sortType % 2 = 0 THEN 'asc' ELSE 'desc' END;
    SET @OrderByQuery = (CASE WHEN @sortType < 2 THEN 'order by BuzzPosts.Status,isUnRead desc,BuzzPosts.Updated_On desc' WHEN @sortType < 4 THEN 'order by BuzzPosts.Updated_On ' + @OrdeByType WHEN @sortType < 6 THEN 'order by BuzzPosts.Created_On ' + @OrdeByType WHEN @sortType < 8 THEN 'order by BuzzPosts.View_Count ' + @OrdeByType WHEN @sortType < 10 THEN 'order by BuzzPosts.Text_Reply_Count ' + @OrdeByType ELSE '' END);
    SET @DateFilterQuery = (CASE WHEN @dateFilterType = 2 THEN 'where DATEDIFF(DAY,BuzzPosts.created_On,CURRENT_TIMESTAMP)= 0' WHEN @dateFilterType = 1 THEN 'where DATEDIFF(DAY,BuzzPosts.created_On,CURRENT_TIMESTAMP)=1' WHEN @dateFilterType = 4 THEN 'where DATEDIFF(DAY,BuzzPosts.created_On,CURRENT_TIMESTAMP)<=7' WHEN @dateFilterType = 5 THEN 'where DATEDIFF(DAY,BuzzPosts.created_On,CURRENT_TIMESTAMP)<=30' WHEN @dateFilterType = 6 THEN 'where DATEDIFF(DAY,BuzzPosts.created_On,CURRENT_TIMESTAMP)<=90' WHEN @dateFilterType = 7 THEN 'where DATEDIFF(DAY,BuzzPosts.created_On,CURRENT_TIMESTAMP)<=180' WHEN @dateFilterType = 8 THEN 'where DATEDIFF(DAY,BuzzPosts.created_On,CURRENT_TIMESTAMP)<=365' WHEN @dateFilterType = 9 THEN 'where DATEDIFF(DAY,BuzzPosts.created_On,CURRENT_TIMESTAMP)>365' ELSE '' END);
    IF (@canIncludeCommentedPosts = 1
        AND @getAllPosts != 1)
        BEGIN
            INSERT INTO #tblRelevancePosts
            SELECT DISTINCT BuzzPost_Comments.BuzzPost_Id
            FROM   BuzzPost_Comments
                   INNER JOIN
                   BuzzPost_Views
                   ON BuzzPost_Comments.View_Id = BuzzPost_Views.View_Id
            WHERE  BuzzPost_Views.User_Id = @userId;
        END
    IF (@canIncludeMyPosts = 1
        AND @getAllPosts != 1)
        BEGIN
            INSERT INTO #tblRelevancePosts
            SELECT BuzzPost_Id
            FROM   #tblBuzzPosts
            WHERE  Created_By = @userId
                   AND Status = 2;
        END
    IF (@canIncludeOtherPosts = 1
        AND @getAllPosts != 1)
        BEGIN
            INSERT INTO #tblRelevancePosts
            SELECT BuzzPost_Id
            FROM   #tblBuzzPosts
            WHERE  Created_By != @userId;
        END
    IF ((@searchText IS NULL
         OR @searchText = ''))
        SET @searchQuery = '';
    ELSE
        IF ((@DateFilterQuery IS NOT NULL
             AND @DateFilterQuery != ''))
            SET @searchQuery = ' and BuzzPosts.BuzzPost_Content LIKE ''%' + @searchText + '%'' ';
        ELSE
            SET @searchQuery = ' where BuzzPosts.BuzzPost_Content LIKE ''%' + @searchText + '%'' ';
    IF (@getAllPosts != 1)
        BEGIN
            SET @CommentedQuery = ' INNER JOIN #tblRelevancePosts ON BuzzPosts.BuzzPost_Id = #tblRelevancePosts.BuzzPost_Id ';
        END
    SET @Query = '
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

	 case when BuzzPosts.Created_By = ' + CAST (@userId AS VARCHAR (20)) + ' 
	 AND 
	(
		(
			not exists
			(
				select View_Id from BuzzPost_Views where BuzzPost_Id = BuzzPosts.BuzzPost_Id and User_Id = ' + CAST (@userId AS VARCHAR (20)) + ' 
			) 
			and
			exists
			(
				select Comment_Id from BuzzPost_Comments where BuzzPost_Id = BuzzPosts.BuzzPost_Id 
			)
		) 
		OR 
		(
			(select top 1 Viewed_On from BuzzPost_Views where BuzzPost_Id = BuzzPosts.BuzzPost_Id  and User_Id = ' + CAST (@userId AS VARCHAR (20)) + '  order by Viewed_On desc)
			<
			-- Latest comment posted by other users
			(select top 1 buzzcomment.Commented_On from BuzzPost_Comments buzzcomment JOIN BuzzPost_Views buzzView on 
			buzzcomment.View_Id = buzzView.View_Id  where buzzcomment.BuzzPost_Id = BuzzPosts.BuzzPost_Id AND
			buzzView.User_Id != ' + CAST (@userId AS VARCHAR (20)) + '  order by buzzcomment.Commented_On desc)
		)
	)
	then 1
	
	
	when Buzzposts.Created_By != ' + CAST (@userId AS VARCHAR (20)) + ' 
	AND 

	not exists
	(
		select View_Id from BuzzPost_Views where BuzzPost_Id = BuzzPosts.BuzzPost_Id and User_Id = ' + CAST (@userId AS VARCHAR (20)) + ' 
	)	
	then 1

	else 0

	end
) as bit) as isUnRead,
User_Id as authorId,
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
' + @CommentedQuery + ' ' + @DateFilterQuery + @searchQuery + ' ' + @OrderByQuery + ' OFFSET ' + CAST (@offset AS VARCHAR (20)) + ' ROWS FETCH NEXT ' + CAST (@rowCount AS VARCHAR (20)) + ' ROWS ONLY';
    IF (@returnData = 1)
        BEGIN
            EXECUTE (@Query);
        END
    INSERT INTO #tmpUniqueBuzzPostIds
    SELECT DISTINCT buzzPostId
    FROM   #tmpBuzzPostss;

    --SET @Query = '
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
(Select Display_Name from Users where User_Id = authorId) as authorName,
authorProfileImage,
(case when isUnRead = 1
then 
(select top(1)  us.Display_Name as fullName

	from   BuzzPost_Comments as bc

	left join BuzzPost_Views as bv on bv.View_Id = bc.View_Id

	left join users as us on bv.User_Id = us.User_Id 

	where bc.BuzzPost_Id =  #tmpBuzzPostss.buzzPostId

	order by bc.Commented_On desc
	
 )
else null end ) as commentedName,
(case when isUnRead = 1
then 
(select top(1)  

			(	
				case when bc.Reply_To_Comment_Id != 0

				then 0 

				else 1 

				end

			) as commentType

	from   BuzzPost_Comments as bc

	left join BuzzPost_Views as bv on bv.View_Id = bc.View_Id

	left join users as us on bv.User_Id = us.User_Id 

	where bc.BuzzPost_Id =  #tmpBuzzPostss.buzzPostId

	order by bc.Commented_On desc
	
 )
else null end ) as commentedType,
(case when isUnRead = 1
then 
(select top(1)  

			bc.Commented_On as commentedOn

	from   BuzzPost_Comments as bc

	left join BuzzPost_Views as bv on bv.View_Id = bc.View_Id

	left join users as us on bv.User_Id = us.User_Id 

	where bc.BuzzPost_Id =  #tmpBuzzPostss.buzzPostId

	order by bc.Commented_On desc
	
)
else null end ) as commentedOn,
contextName,
businessRoleName	
from #tmpBuzzPostss
INNER JOIN #tmpUniqueBuzzPostIds on #tmpBuzzPostss.buzzPostId = #tmpUniqueBuzzPostIds.buzzPostId
order by uniqueId
END
GO
---- End of Script 36


/****** Object:  StoredProcedure [dbo].[GetBuzzPostsForK12]    Script Date: 1/30/2020 2:42:45 PM ******/
DROP PROCEDURE [dbo].[GetBuzzPostsForK12]
GO
/****** Object:  StoredProcedure [dbo].[GetBuzzPostsForK12]    Script Date: 1/30/2020 2:42:45 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER OFF
GO

------------------

CREATE PROCEDURE [dbo].[GetBuzzPostsForK12]
	@programId INT,
	@userId INT,
	@courseId INT,
	@latestBuzzId INT
AS
BEGIN

with cteCourseIds
as
(
	select Courses.Course_Id from Courses
	where Program_Id = @programId and @courseId is null
	union 
	select @courseId 
	union
	select Course_Id from Course_User_Mapping where User_Id = @userId and (@programId is null or @programId = 0) and @courseId is null
	union
	select Course_Id from Batches_User_Mapping where User_Id = @userId and (@programId is null or @programId = 0) and @courseId is null
)
select 
buzzPostId,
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
HasCurrentUserAssigned,
contextName,
batchName,
Attachments as attachmentsJson,
cast(isUnRead as bit) as isUnRead,
Display_Name  as authorName,
Profile_Pic as authorProfileImage 
from
(
		select 
		BuzzPost_Id as buzzPostId,
		BuzzPost_Content as buzzPostContent,
		Buzz_Context_Id as buzzPostContextId,
		BuzzPost_Share_Type as buzzPostShareType,
		Buzz_Context_Type as buzzPostContextType,
		BuzzPost_Type as buzzPostType,
		BuzzPost_MetaData as buzzPostMetaData,
		Created_On createdOn,
		Updated_On as updatedOn,
		Created_By as createdBy,
		Status as status,
		View_Count as viewCount,
		Audio_Reply_Count as audioReplyCount,
		Video_Reply_Count as videoReplyCount,
		Text_Reply_Count as textReplyCount,
		case when exists(
							select User_Id from Course_User_Mapping 
							where User_Id = @userId and Course_Id in
							(
								select Course_Id from cteCourseIds where Course_Id is not null
							)
						) then 1
			 when exists(
							select User_Id from Batches 
							inner join Batches_User_Mapping on Batches.Batch_Id = Batches_User_Mapping.Batch_Id
							where Batches.Course_Id in 
							(
								select Course_Id from cteCourseIds  where Course_Id is not null
							) and User_Id = @userId 
						) then 1
			 else 0
		end as HasCurrentUserAssigned,
		null as contextName,
		null as batchName,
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
		) as Attachments,
		(
			case when not exists
			(
				select View_Id from BuzzPost_Views where BuzzPost_Id = BuzzPosts.BuzzPost_Id
			) then 0
			when not exists
			(
				select Comment_Id from BuzzPost_Comments where BuzzPost_Id = BuzzPosts.BuzzPost_Id
			) then 0
			when not exists
			(
				select View_Id from BuzzPost_Views where BuzzPost_Id = BuzzPosts.BuzzPost_Id and User_Id = @userId
			) and
			exists
			(
				select Comment_Id from BuzzPost_Comments where BuzzPost_Id = BuzzPosts.BuzzPost_Id 
			)
			then 1
			when
			(select top 1 Viewed_On from BuzzPost_Views where BuzzPost_Id = BuzzPosts.BuzzPost_Id  and User_Id = @userId order by Viewed_On desc)
			<
			(select top 1 Commented_On from BuzzPost_Comments where BuzzPost_Id = BuzzPosts.BuzzPost_Id  order by Commented_On desc)
			then 1
			else 0
			end

		) as isUnRead
		from BuzzPosts
		where 
		BuzzPosts.Buzz_Context_Id = @programId  and @courseId is null and BuzzPost_Share_Type =1 and BuzzPosts.BuzzPost_Id > ISNULL(@latestBuzzId,0)

		union

		select 
		BuzzPost_Id as buzzPostId,
		BuzzPost_Content as buzzPostContent,
		Buzz_Context_Id as buzzPostContextId,
		BuzzPost_Share_Type as buzzPostShareType,
		Buzz_Context_Type as buzzPostContextType,
		BuzzPost_Type as buzzPostType,
		BuzzPost_MetaData as buzzPostMetaData,
		Created_On createdOn,
		Updated_On as updatedOn,
		Created_By as createdBy,
		Status as status,
		View_Count as viewCount,
		Audio_Reply_Count as audioReplyCount,
		Video_Reply_Count as videoReplyCount,
		Text_Reply_Count as textReplyCount,
		case when exists(
							select User_Id from Course_User_Mapping 
							where User_Id = @userId and Course_Id = BuzzPosts.Buzz_Context_Id
						) then 1
			 when exists(
							select User_Id from Batches 
							inner join Batches_User_Mapping on Batches.Batch_Id = Batches_User_Mapping.Batch_Id
							where User_Id = @userId and Batches.Course_Id = BuzzPosts.Buzz_Context_Id
						) then 1
			 else 0
		end as HasCurrentUserAssigned,
		(select Course_Name from Courses where Course_Id = BuzzPosts.Buzz_Context_Id) as contextName,
		null as batchName,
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
		) as Attachments,
		(
			case when not exists
			(
				select View_Id from BuzzPost_Views where BuzzPost_Id = BuzzPosts.BuzzPost_Id
			) then 0
			when not exists
			(
				select Comment_Id from BuzzPost_Comments where BuzzPost_Id = BuzzPosts.BuzzPost_Id
			) then 0
			when not exists
			(
				select View_Id from BuzzPost_Views where BuzzPost_Id = BuzzPosts.BuzzPost_Id and User_Id = @userId
			) and
			exists
			(
				select Comment_Id from BuzzPost_Comments where BuzzPost_Id = BuzzPosts.BuzzPost_Id 
			)
			then 1
			when
			(select top 1 Viewed_On from BuzzPost_Views where BuzzPost_Id = BuzzPosts.BuzzPost_Id  and User_Id = @userId order by Viewed_On desc)
			<
			(select top 1 Commented_On from BuzzPost_Comments where BuzzPost_Id = BuzzPosts.BuzzPost_Id  order by Commented_On desc)
			then 1
			else 0
			end

		) as isUnRead
		from BuzzPosts
		where 
		BuzzPosts.Buzz_Context_Id in
		(
			select Course_Id from cteCourseIds where Course_Id is not null
		) and BuzzPost_Share_Type = 3 and Buzz_Context_Type != 3 and BuzzPosts.BuzzPost_Id > ISNULL(@latestBuzzId,0)

		union 

		select 
		BuzzPost_Id as buzzPostId,
		BuzzPost_Content as buzzPostContent,
		Buzz_Context_Id as buzzPostContextId,
		BuzzPost_Share_Type as buzzPostShareType,
		Buzz_Context_Type as buzzPostContextType,
		BuzzPost_Type as buzzPostType,
		BuzzPost_MetaData as buzzPostMetaData,
		Created_On createdOn,
		Updated_On as updatedOn,
		Created_By as createdBy,
		Status as status,
		View_Count as viewCount,
		Audio_Reply_Count as audioReplyCount,
		Video_Reply_Count as videoReplyCount,
		Text_Reply_Count as textReplyCount,
		case when exists(
							select User_Id from BuzzPost_Batches 
							inner join Batches_User_Mapping on BuzzPost_Batches.Batch_Id = Batches_User_Mapping.Batch_Id and Batches_User_Mapping.User_Id = @userId
							where BuzzPost_Batches.BuzzPost_Id = BuzzPosts.BuzzPost_Id and BuzzPost_Batches.Course_Id = BuzzPosts.Buzz_Context_Id 
						) then 1
			 else 0
		end as HasCurrentUserAssigned,
		(select Course_Name from Courses where Course_Id = BuzzPosts.Buzz_Context_Id) as contextName,
		(
			select Batch_Name from Batches where Batch_Id in
			(
				(
					select top 1 BuzzPost_Batches.Batch_Id from BuzzPost_Batches 
					inner join Batches_User_Mapping on BuzzPost_Batches.Batch_Id = Batches_User_Mapping.Batch_Id and Batches_User_Mapping.User_Id = @userId
					where BuzzPost_Batches.BuzzPost_Id = BuzzPosts.BuzzPost_Id and BuzzPost_Batches.Course_Id = BuzzPosts.Buzz_Context_Id 
				)
			)
		) as batchName,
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
		) as Attachments,
		(
			case when not exists
			(
				select View_Id from BuzzPost_Views where BuzzPost_Id = BuzzPosts.BuzzPost_Id
			) then 0
			when not exists
			(
				select Comment_Id from BuzzPost_Comments where BuzzPost_Id = BuzzPosts.BuzzPost_Id
			) then 0
			when not exists
			(
				select View_Id from BuzzPost_Views where BuzzPost_Id = BuzzPosts.BuzzPost_Id and User_Id = @userId
			) and
			exists
			(
				select Comment_Id from BuzzPost_Comments where BuzzPost_Id = BuzzPosts.BuzzPost_Id 
			)
			then 1
			when
			(select top 1 Viewed_On from BuzzPost_Views where BuzzPost_Id = BuzzPosts.BuzzPost_Id  and User_Id = @userId order by Viewed_On desc)
			<
			(select top 1 Commented_On from BuzzPost_Comments where BuzzPost_Id = BuzzPosts.BuzzPost_Id  order by Commented_On desc)
			then 1
			else 0
			end

		) as isUnRead
		from BuzzPosts
		where 
		BuzzPosts.Buzz_Context_Id in
		(
			select Course_Id from cteCourseIds where Course_Id is not null
		) and BuzzPost_Share_Type = 3 and Buzz_Context_Type = 3 and BuzzPosts.BuzzPost_Id > ISNULL(@latestBuzzId,0)

		union 

		select 
		BuzzPosts.BuzzPost_Id as buzzPostId,
		BuzzPost_Content as buzzPostContent,
		Buzz_Context_Id as buzzPostContextId,
		BuzzPost_Share_Type as buzzPostShareType,
		Buzz_Context_Type as buzzPostContextType,
		BuzzPost_Type as buzzPostType,
		BuzzPost_MetaData as buzzPostMetaData,
		Created_On createdOn,
		BuzzPosts.Updated_On as updatedOn,
		Created_By as createdBy,
		Status as status,
		View_Count as viewCount,
		Audio_Reply_Count as audioReplyCount,
		Video_Reply_Count as videoReplyCount,
		Text_Reply_Count as textReplyCount,
		1 as HasCurrentUserAssigned,
		null as contextName,
		null as batchName,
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
		) as Attachments,
		(
			case when not exists
			(
				select View_Id from BuzzPost_Views where BuzzPost_Id = BuzzPosts.BuzzPost_Id
			) then 0
			when not exists
			(
				select Comment_Id from BuzzPost_Comments where BuzzPost_Id = BuzzPosts.BuzzPost_Id
			) then 0
			when not exists
			(
				select View_Id from BuzzPost_Views where BuzzPost_Id = BuzzPosts.BuzzPost_Id and User_Id = @userId
			) and
			exists
			(
				select Comment_Id from BuzzPost_Comments where BuzzPost_Id = BuzzPosts.BuzzPost_Id 
			)
			then 1
			when
			(select top 1 Viewed_On from BuzzPost_Views where BuzzPost_Id = BuzzPosts.BuzzPost_Id  and User_Id = @userId order by Viewed_On desc)
			<
			(select top 1 Commented_On from BuzzPost_Comments where BuzzPost_Id = BuzzPosts.BuzzPost_Id  order by Commented_On desc)
			then 1
			else 0
			end

		) as isUnRead
		from BuzzPosts inner join
		BuzzPost_Audience on BuzzPosts.BuzzPost_Id = BuzzPost_Audience.BuzzPost_Id
		where User_Id = @userId and @courseId is null and BuzzPosts.BuzzPost_Id > ISNULL(@latestBuzzId,0)

		union

		select 
		BuzzPost_Id as buzzPostId,
		BuzzPost_Content as buzzPostContent,
		Buzz_Context_Id as buzzPostContextId,
		BuzzPost_Share_Type as buzzPostShareType,
		Buzz_Context_Type as buzzPostContextType,
		BuzzPost_Type as buzzPostType,
		BuzzPost_MetaData as buzzPostMetaData,
		Created_On createdOn,
		Updated_On as updatedOn,
		Created_By as createdBy,
		Status as status,
		View_Count as viewCount,
		Audio_Reply_Count as audioReplyCount,
		Video_Reply_Count as videoReplyCount,
		Text_Reply_Count as textReplyCount,
		case when exists(
							select User_Id from Course_User_Mapping 
							where User_Id = @userId and Course_Id in
							(
								select Course_Id from cteCourseIds where Course_Id is not null
							)
						) then 1
			 when exists(
							select User_Id from Batches 
							inner join Batches_User_Mapping on Batches.Batch_Id = Batches_User_Mapping.Batch_Id
							where Batches.Course_Id in 
							(
								select Course_Id from cteCourseIds  where Course_Id is not null
							) and User_Id = @userId 
						) then 1
			 else 0
		end as HasCurrentUserAssigned,
		null as contextName,
		null as batchName,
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
		) as Attachments,
		(
			case when not exists
			(
				select View_Id from BuzzPost_Views where BuzzPost_Id = BuzzPosts.BuzzPost_Id
			) then 0
			when not exists
			(
				select Comment_Id from BuzzPost_Comments where BuzzPost_Id = BuzzPosts.BuzzPost_Id
			) then 0
			when not exists
			(
				select View_Id from BuzzPost_Views where BuzzPost_Id = BuzzPosts.BuzzPost_Id and User_Id = @userId
			) and
			exists
			(
				select Comment_Id from BuzzPost_Comments where BuzzPost_Id = BuzzPosts.BuzzPost_Id 
			)
			then 1
			when
			(select top 1 Viewed_On from BuzzPost_Views where BuzzPost_Id = BuzzPosts.BuzzPost_Id  and User_Id = @userId order by Viewed_On desc)
			<
			(select top 1 Commented_On from BuzzPost_Comments where BuzzPost_Id = BuzzPosts.BuzzPost_Id  order by Commented_On desc)
			then 1
			else 0
			end

		) as isUnRead
		from BuzzPosts
		where 
		(@programId is null or @programId = 0) and @courseId is null and BuzzPost_Share_Type = 1 and BuzzPosts.BuzzPost_Id > ISNULL(@latestBuzzId,0) and
		BuzzPosts.Buzz_Context_Id in
		(
			select Programs.Program_Id from Course_User_Mapping
			inner join Courses on Course_User_Mapping.Course_Id = Courses.Course_Id
			inner join Programs on Courses.Program_Id = Programs.Program_Id
			where User_Id = @userId

			union

			select Programs.Program_Id from Batches_User_Mapping
			inner join Courses on Batches_User_Mapping.Course_Id = Courses.Course_Id
			inner join Programs on Courses.Program_Id = Programs.Program_Id
			where User_Id = @userId
		)
)a 
inner join Users on a.createdBy = Users.User_Id
where HasCurrentUserAssigned = 1 and Status != 1 
order by createdOn desc

END

GO
---- End of Script 37


/****** Object:  StoredProcedure [dbo].[GetCompletionDataForUDFField]    Script Date: 1/30/2020 2:42:45 PM ******/
DROP PROCEDURE [dbo].[GetCompletionDataForUDFField]
GO
/****** Object:  StoredProcedure [dbo].[GetCompletionDataForUDFField]    Script Date: 1/30/2020 2:42:45 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO



----

CREATE     PROCEDURE [dbo].[GetCompletionDataForUDFField]
	@fieldId INT,
	@userId INT,
	@fieldValue NVARCHAR(300),
	@offset INT,
	@fetchCount INT,
	@orderBy NVARCHAR(300),
	@orderByType NVARCHAR(300),
	@getTotalCount BIT, 
	@totalCount INT OUTPUT
AS
BEGIN

DECLARE @Query AS NVARCHAR(MAX)
DECLARE @totalCountQuery AS NVARCHAR(MAX)
DECLARE @ColumnName AS NVARCHAR(MAX)
DECLARE @fieldType NVARCHAR(100)

DECLARE @allowedUserIdsForAdminAccessCount INT 

SET @allowedUserIdsForAdminAccessCount = (SELECT COUNT(User_Id) from GetAllowedUserIdsForAdminAccess(@userId));

SELECT @ColumnName= ISNULL(@ColumnName + ',','') 
       + columnName
FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' + Field_Name + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames

--DROP TABLE IF EXISTS #tblModuleUserDetails 
--DROP TABLE IF EXISTS #tblTotalCount 

CREATE TABLE #tblModuleUserDetails
(
User_Id INT,
Module_Id INT,
Completion_Percentage INT,
IS_Complete NVARCHAR(300)
)
CREATE TABLE #tblTotalCount
(
	TotalCount INT
)

SET @fieldType = (select Field_Type from Organisation_Meta_Data_Definitions where Field_Id = @fieldId);

SET @Query =
N'
insert into #tblModuleUserDetails
select
		Module_Audiences.User_Id,
		Module_Audiences.Module_Id,
		Completion_Percentage,
		Is_Complete
		from Module_Audiences
		inner join Modules on Module_Audiences.Module_Id = Modules.Module_Id
		inner join Users on Module_Audiences.User_Id = Users.User_Id
		inner join UDF_Summary on Module_Audiences.User_Id = UDF_Summary.User_Id
		where Users.User_Status != 2 ' + case when @fieldValue is not null then ' and Field_Value_' + cast(@fieldId as varchar(10)) + ' ' + ISNULL(' = ''' + NULLIF(@fieldValue,'') + '''','is null') else '' end + '
		and (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1)) and 
		(
			' + cast(@allowedUserIdsForAdminAccessCount as varchar(20)) + ' = 0
			OR
			Module_Audiences.User_Id IN (SELECT User_Id from dbo.GetAllowedUserIdsForAdminAccess(' + cast(@userId as varchar(20)) + '))
		)'



Exec(@Query)


SET @Query = 
N'  select 
	Display_Name as [User Name],
	User_Name as [User Id],
	Email,
	(
		select COUNT(distinct Module_Id) from #tblModuleUserDetails where User_Id = Users.User_Id
	)as Modules,
	(
		select AVG(Completion_Percentage) from #tblModuleUserDetails where User_Id = Users.User_Id
	)as [Completion Level],
	(
	select AVG(Completion_Percentage) from
	(
		select case when Is_Complete = 1 then Completion_Percentage else 0 end as Completion_Percentage from #tblModuleUserDetails where User_Id = Users.User_Id
	)a
	)as [Completion Ratio],
	' + @ColumnName + '
	from Users
	inner join UDF_Summary on Users.User_Id = UDF_Summary.User_Id
	where Users.User_Id in (select distinct user_id from #tblModuleUserDetails)
	order by [' + ISNULL(@orderBy,'User Name') + '] ' + ISNULL(@orderByType,'Asc') + '
	OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS 
	FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY'
 
EXEC(@Query)

IF @getTotalCount =1 
BEGIN

SET @totalCountQuery  =  N' select Count(distinct user_id) from #tblModuleUserDetails' 

insert into #tblTotalCount
	EXEC(@TotalCountQuery)

	SET @totalCount = (select TotalCount from #tblTotalCount)

END


END



GO
---- End of Script 38


CREATE OR ALTER PROCEDURE [dbo].[GetCompletionRatioByModuleTypes]
@adminUserId INT,
@udfFilterJson NVARCHAR(MAX) = null,
@managerId INT = null,
@managerTypeId INT = null,
@fetchNestedReportees BIT = null,
@userId INT = null, 
@programId INT = null,
@skillId INT = null,
@moduleId INT = null,
@moduleIds VARCHAR(MAX) = null,
@moduleType INT = null,
@partnerId INT = null,
@firstName NVARCHAR(100) = null, 
@lastName NVARCHAR(100) = null,
@userName NVARCHAR(150) = null,
@email NVARCHAR(150) = null,
@userContexts NVARCHAR(50) = null,
@userStatus INT = null,
@isComplete INT = null,
@inProgress INT = null,
@notStarted INT = null,
@moduleFromDate DATETIME = null,
@moduleToDate DATETIME = null,
@fromTimePeriod DATETIME = null,
@toTimePeriod DATETIME = null,
@journeyId INT = null,
@includeInActiveUsers BIT,
@searchText NVARCHAR(150) = null,
@journeyIds VARCHAR(MAX) = null,
@datePeriodType INT = null
AS

BEGIN

--DROP TABLE IF EXISTS #tblModuleTypes
--DROP TABLE IF EXISTS #tblModuleCounts
--DROP TABLE IF EXISTS #tblFilteredUserIds
--DROP TABLE IF EXISTS #tblFilteredModuleIds

DECLARE @Query NVARCHAR(MAX)
DECLARE @applyDateFilterOn NVARCHAR(MAX) 
SET @applyDateFilterOn  = ''

CREATE TABLE #tblModuleTypes
(
Module_Id INT,
Module_Type_Name NVARCHAR(300),
Module_Type INT,
Partner_Id INT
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

CREATE TABLE #tblModuleCounts
(
Module_Id INT,
NotStartedCount INT,
InProgressCount INT,
CompletedCount INT,
InProgressWeightedAverage DECIMAL(38,17),
CompletedWeightedAverage DECIMAL(38,17)
)

DECLARE @isUserFilterRequired BIT
SET @isUserFilterRequired = 0;

IF
(
	@udfFilterJson IS NOT NULL 
	OR @managerId IS NOT NULL 
	OR @managerTypeId IS NOT NULL 
	OR @fetchNestedReportees IS NOT NULL 
	OR @userId IS NOT NULL 
	OR @firstName IS NOT NULL 
	OR @lastName IS NOT NULL 
	OR @userName IS NOT NULL 
	OR @email IS NOT NULL 
	OR @userContexts IS NOT NULL 
	OR @userStatus IS NOT NULL 
	OR @journeyId IS NOT NULL 
	OR @includeInActiveUsers IS NOT NULL 
	OR @searchText IS NOT NULL 
	OR @journeyIds IS NOT NULL
	OR EXISTS
	(
		SELECT User_Id from GetAllowedUserIdsForAdminAccess(@adminUserId)
	)
)
BEGIN
	SET @isUserFilterRequired = 1;
	insert into #tblFilteredUserIds
	exec FilterUserIds @udfFilterJson,@managerId,@managerTypeId,@fetchNestedReportees,@userId,@adminUserId,@firstName,@lastName,@userName,@email,@userContexts,@userStatus,@journeyId,@includeInActiveUsers,@searchText,@journeyIds
END

insert into #tblModuleTypes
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
as Module_Type_Name,
Module_Type,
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
as [Partner_Id]
from Modules
inner join Constants_Module_Types on Modules.Module_Type = Constants_Module_Types.Type_Id
left join MOOC_PARTNERS on Module_Type = 1 and IIF(Module_Metadata = '',0,cast(JSON_VALUE(Module_Metadata,'$.moduleCourseType') as int)) = Partner_Id
where
(Module_State in (2,4)  or (Module_Type = 4 and Module_State in (2,3)) or (Module_Type =  2 and Module_State = 1))

IF ISNULL(@datePeriodType, 0) = 1
BEGIN
	SET @applyDateFilterOn = 'Completed_On'
END
ELSE IF ISNULL(@datePeriodType, 0) = 2
BEGIN
	SET @applyDateFilterOn = 'Last_Accessed_On'
END
ELSE IF ISNULL(@datePeriodType, 0) = 3
BEGIN
	SET @applyDateFilterOn = 'Published_On'
END

SET @Query = N'
insert into #tblModuleCounts
select
Module_Audiences_Copy.Module_Id,
SUM
(
	case when (Is_Complete = 0 and Completion_Percentage <= 0) then 1 else 0 end
) as NotStarted,
SUM
(
	case when (Is_Complete = 0 and Completion_Percentage > 0 and  Completion_Percentage < 100) then 1 else 0 end
) as InProgress,
SUM
(
	case when (Is_Complete = 1 and Completion_Percentage > 0) then 1 else 0 end
) as Completed,
AVG
(
	case when (Is_Complete = 0 and Completion_Percentage > 0 and  Completion_Percentage < 100) then Completion_Percentage else null end
) 
*
SUM
(
	case when (Is_Complete = 0 and Completion_Percentage > 0 and  Completion_Percentage < 100) then 1 else 0 end
)
as InProgressWeightedAverage,
AVG
(
	case when (Is_Complete = 1 and Completion_Percentage > 0) then Completion_Percentage else null end
) 
*
SUM
(
	case when (Is_Complete = 1 and Completion_Percentage > 0) then 1 else 0 end
)
as CompletedWeightedAverage
from
Module_Audiences_Copy 
'
+
 case when @isUserFilterRequired = 1 then
 '
 inner join #tblFilteredUserIds on Module_Audiences_Copy.User_Id = #tblFilteredUserIds.User_Id
 '
 Else
 '' END
+
+ 
case when @fromTimePeriod is not null or @toTimePeriod is not null then
'
left join Module_AccessDetails_View on Module_Audiences_Copy.Module_Id = Module_AccessDetails_View.Module_Id and Module_Audiences_Copy.User_Id = Module_AccessDetails_View.User_Id
'
else
''
end
+
	case when @isComplete is not null or @inProgress is not null or @notStarted is not null or @moduleFromDate is not null or @moduleToDate is not null or @fromTimePeriod is not null or @toTimePeriod is not null then
	TRIM
	('and ' FROM
		' where '
		+ IIF(@isComplete is not null, '(Is_Complete = 1 and Completion_Percentage > 0) and','') 
		+ IIF(@inProgress is not null, '(Is_Complete = 0 and Completion_Percentage > 0 and  Completion_Percentage < 100) and','') 
		+ IIF(@notStarted is not null, '(Is_Complete = 0 and Completion_Percentage = 0) and','')
		+ IIF(@moduleFromDate is not null, 'Published_On >= ''' + cast(@moduleFromDate as varchar(100)) + ''' and ','')
		+ IIF(@moduleToDate is not null, 'Published_On <= ''' + cast(@moduleToDate as varchar(100)) + ''' and ','')
		+ IIF(@fromTimePeriod is not null and @toTimePeriod is not null and isnull(@datePeriodType, 0) = 0, '
		(
			(Published_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' and Published_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
			or 
			(Completed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' and Completed_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
			or 
			(Latest_Activity_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' and Latest_Activity_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
		) 
		and ','')
		+ IIF(@fromTimePeriod is not null and @toTimePeriod is null and isnull(@datePeriodType, 0) = 0, '
		(
			Published_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
			or 
			Completed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' 
			or 
			Latest_Activity_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
		) 
		and ','')
		+ IIF(@toTimePeriod is not null and @fromTimePeriod is null and isnull(@datePeriodType, 0) = 0, '
		(
			Published_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
			or 
			Completed_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
			or 
			Latest_Activity_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
		) and ','')
		+ IIF(@fromTimePeriod is not null and @toTimePeriod is not null and isnull(@datePeriodType, 0) != 0, '
		(
			( ' + @applyDateFilterOn + ' >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' and ' + @applyDateFilterOn + ' <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
		) 
		and ','')
		+ IIF(@fromTimePeriod is not null and @toTimePeriod is null and isnull(@datePeriodType, 0) != 0, '
		(
			' + @applyDateFilterOn + ' >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
		) 
		and ','')
		+ IIF(@toTimePeriod is not null and @fromTimePeriod is null and isnull(@datePeriodType, 0) != 0, '
		(
			' + @applyDateFilterOn + ' <= ''' + cast(@toTimePeriod as varchar(100)) + '''
		) and ','')
	)
	else
	''
	end
+

'
group by Module_Audiences_Copy.Module_Id
'

EXEC(@Query)

select 
Module_Type as ModuleType,
Partner_Id as MoocPartnerId,
case when Partner_Id is not null then Module_Type_Name else null end as MoocCourseProviderName,
COUNT(DISTINCT #tblModuleTypes.Module_Id) as ModuleCount,
COUNT(DISTINCT #tblModuleCounts.Module_Id) as EnrolledModuleCount,
SUM
(
	NotStartedCount
) as NotStartedUserCount,
SUM
(
	InProgressCount
) as InProgressUserCount,
SUM
(
	CompletedCount
) as CompletedUserCount,
0 as NotStartedWeightedAverage,
SUM
(
InProgressWeightedAverage
)
/ISNULL(NULLIF(SUM(InProgressCount),0),1) as InProgressWeightedAverage,
SUM
(
CompletedWeightedAverage
)
/ISNULL(NULLIF(SUM(CompletedCount),0),1) as CompletedWeightedAverage
from #tblModuleTypes
left join #tblModuleCounts on #tblModuleTypes.Module_Id = #tblModuleCounts.Module_Id
group by Module_Type,Module_Type_Name,Partner_Id
order by Module_Type,Partner_Id

END

GO
---- End of Script 39


CREATE OR ALTER         PROCEDURE [dbo].[GetDetailedQuizAnalyticsByUser]
	@quizIds NVARCHAR(MAX),
	@isPaginated bit = 0,
	@offSet INT = 0,
	@rowCount INT = 0,
	@fetchParticipantAnswers bit,
	@adminUserId int,
	@isUDFFilterToBeApplied bit = 0,
	@udfFilterJson NVARCHAR(MAX) = null,
	@searchText NVARCHAR(MAX) = null,
	@totalUserCount INT = 0 OUTPUT,
	@identityResultType INT = 0,
    @assessmentResultType INT = 0,
	@searchStringForEncryption NVARCHAR (150)=NULL
AS
BEGIN

--DROP TABLE IF EXISTS #tblUserDetails
--DROP TABLE IF EXISTS #tblQuizIds
--DROP TABLE IF EXISTS #tblAllowedUserIds
--DROP TABLE IF EXISTS #tblFilterQuizUserIds
--DROP TABLE IF EXISTS #tblIltBatchDetails
 DECLARE @ColumnEncrytpionEnabled AS BIT;
    SET @ColumnEncrytpionEnabled = (SELECT JSON_VALUE(Setting_Value, '$.piiDataEncyrpted')
                                    FROM   Application_Settings
                                    WHERE  Setting_Id = 41);
    CREATE TABLE #tblQuizIds (
        quizId INT
    );
    IF (@quizIds IS NOT NULL
        AND LEN(@quizIds) > 0)
        BEGIN
            INSERT INTO #tblQuizIds
            SELECT value
            FROM   string_split (@quizIds, ',');
        END
    DECLARE @Query AS NVARCHAR (MAX);
    DECLARE @FilterQuery AS NVARCHAR (MAX);
    SET @FilterQuery = '';
    DECLARE @ColumnName AS NVARCHAR (MAX);
    DECLARE @TableColumns AS NVARCHAR (MAX);
    DECLARE @isIltQuizActivity AS INT;
    SELECT @ColumnName = ISNULL(@ColumnName + ',', '') + columnName
    FROM   (SELECT Field_Id,
                   CASE WHEN Field_Type = 'String' THEN 'Field_Value_' + CAST (Field_ID AS VARCHAR (10)) ELSE 'List_Item_Value_' + CAST (Field_ID AS VARCHAR (10)) END + ' as [' + Field_Name + ']' AS columnName
            FROM   Organisation_Meta_Data_Definitions) AS columnNames;
    CREATE TABLE #tblUserDetails (
        User_Id     INT,
        User_Status INT
    );
    CREATE TABLE #tblAllowedUserIds (
        userId INT
    );
    CREATE TABLE #tblFilterQuizUserIds (
        quizId INT,
        userId INT
    );
    CREATE TABLE #tblIltBatchDetails (
        UserId         INT            ,
        batchName      NVARCHAR (1000),
        instructorName NVARCHAR (MAX) 
    );
    IF EXISTS (SELECT Mapping_Type
               FROM   #tblQuizIds AS qid
                      INNER JOIN
                      Module_Activities_Mapping AS mam
                      ON mam.Activity_ID = qid.quizId
                         AND Mapping_Type IN (1, 2, 3))
        BEGIN
            SET @isIltQuizActivity = 1;
            IF @ColumnEncrytpionEnabled = 1
                SET @Query = 'INSERT INTO #tblIltBatchDetails
            SELECT   cmu.User_Id,
                     Batch_Name,
                     NULL AS instructorName
            FROM     #tblQuizIds AS qid
                     INNER JOIN
                     Module_Activities_Mapping AS mam
                     ON mam.Activity_ID = qid.quizId
                     INNER JOIN
                     Module_Batches AS mb
                     ON mb.Module_Id = mam.Module_ID
                     INNER JOIN
                     Classroom_Module_Users AS cmu
                     ON cmu.Batch_Id = mb.Batch_Id
                     LEFT OUTER JOIN
                     Module_Batch_Instructors AS mbi
                     ON mbi.Module_Id = mb.Module_Id
                        AND mbi.Batch_Id = mb.Batch_Id
                     LEFT OUTER JOIN
                     Users AS u
                     ON u.User_Id = mbi.Instructor_User_Id
            GROUP BY cmu.User_Id, mb.Batch_Id, Batch_Name;';
            ELSE
                SET @Query = 'INSERT INTO #tblIltBatchDetails
            SELECT   cmu.User_Id,
                     Batch_Name,
                     STRING_AGG(u.Display_Name, '', '') AS instructorName
            FROM     #tblQuizIds AS qid
                     INNER JOIN
                     Module_Activities_Mapping AS mam
                     ON mam.Activity_ID = qid.quizId
                     INNER JOIN
                     Module_Batches AS mb
                     ON mb.Module_Id = mam.Module_ID
                     INNER JOIN
                     Classroom_Module_Users AS cmu
                     ON cmu.Batch_Id = mb.Batch_Id
                     LEFT OUTER JOIN
                     Module_Batch_Instructors AS mbi
                     ON mbi.Module_Id = mb.Module_Id
                        AND mbi.Batch_Id = mb.Batch_Id
                     LEFT OUTER JOIN
                     Users AS u
                     ON u.User_Id = mbi.Instructor_User_Id
            GROUP BY cmu.User_Id, mb.Batch_Id, Batch_Name;';
            EXECUTE (@Query);
        END
    INSERT INTO #tblAllowedUserIds
    SELECT User_Id
    FROM   dbo.GetAllowedUserIdsForAdminAccess(@adminUserId);
    DECLARE @allowedUserCount AS INT;
    SET @allowedUserCount = (SELECT COUNT(userId)
                             FROM   #tblAllowedUserIds);
    IF (@allowedUserCount = 0)
        BEGIN
            INSERT INTO #tblAllowedUserIds
            SELECT DISTINCT Participant_User_Id
            FROM   Quiz_Participants
                   INNER JOIN
                   #tblQuizIds
                   ON Quiz_participants.Quiz_ID = #tblQuizIds.quizId;
        END
    IF @isUDFFilterToBeApplied = 1
       AND (@udfFilterJson IS NOT NULL
            OR @searchText IS NOT NULL
            OR @searchStringForEncryption IS NOT NULL)
        BEGIN
            CREATE TABLE #tblFilteredUserIds (
                User_Id INT
            );
            IF ISNULL(@columnEncrytpionEnabled, 0) = 1
                BEGIN
                    INSERT INTO #tblFilteredUserIds
                    EXECUTE FilterUserIdsForEncryptedDB @udfFilterJson, NULL, NULL, NULL, NULL, @adminUserId, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, @searchStringForEncryption, NULL, NULL, NULL;
                END
            ELSE
                BEGIN
                    INSERT INTO #tblFilteredUserIds
                    EXECUTE FilterUserIds @udfFilterJson, NULL, NULL, NULL, NULL, @adminUserId, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, @searchText, NULL, NULL, NULL;
                END
            SET @FilterQuery = ' and Users.User_Id in
(
select User_Id from #tblFilteredUserIds
)';
            SET @totalUserCount = (SELECT COUNT(Participant_User_Id)
                                   FROM   Quiz_Participants
                                          INNER JOIN
                                          #tblQuizIds
                                          ON Quiz_participants.Quiz_ID = #tblQuizIds.quizId
                                          INNER JOIN
                                          #tblFilteredUserIds
                                          ON Quiz_Participants.Participant_User_Id = #tblFilteredUserIds.User_Id
                                          INNER JOIN
                                          #tblAllowedUserIds
                                          ON Quiz_Participants.Participant_User_Id = #tblAllowedUserIds.userId
                                   WHERE  Participant_Status = 2);
        END
    ELSE
        BEGIN
            SET @totalUserCount = (SELECT COUNT(DISTINCT Participant_User_Id)
                                   FROM   Quiz_Participants
                                          INNER JOIN
                                          #tblQuizIds
                                          ON Quiz_participants.Quiz_ID = #tblQuizIds.quizId
                                          INNER JOIN
                                          #tblAllowedUserIds
                                          ON Quiz_Participants.Participant_User_Id = #tblAllowedUserIds.userId
                                   WHERE  Participant_Status = 2);
        END
    DECLARE @IdentityResultRange AS NVARCHAR (MAX);
    DECLARE @AssessmentResultRange AS NVARCHAR (MAX);
    SET @IdentityResultRange = '';
    SET @AssessmentResultRange = '';
    IF (@identityResultType = 1)
        BEGIN
            SET @IdentityResultRange = ' WHERE qp.Identity_Result_Score >= 0.7 ';
        END
    ELSE
        IF (@identityResultType = 2)
            BEGIN
                SET @IdentityResultRange = ' WHERE qp.Identity_Result_Score >= 0.5 AND qp.Identity_Result_Score < 0.7 ';
            END
        ELSE
            IF (@identityResultType = 3)
                BEGIN
                    SET @IdentityResultRange = ' WHERE qp.Identity_Result_Score < 0.5 ';
                END
    IF (@assessmentResultType = 1)
        BEGIN
            SET @AssessmentResultRange = ' AND (lac.Activity_Score >= 0 AND lac.Activity_Score <= 30) ';
        END
    ELSE
        IF (@assessmentResultType = 2)
            BEGIN
                SET @AssessmentResultRange = ' AND (lac.Activity_Score > 30 AND lac.Activity_Score <= 70) ';
            END
        ELSE
            IF (@assessmentResultType = 3)
                BEGIN
                    SET @AssessmentResultRange = ' AND (lac.Activity_Score > 70 AND lac.Activity_Score <= 100) ';
                END
    IF (@identityResultType != 0
        AND @assessmentResultType != 0)
        BEGIN
            SET @Query = 'insert into #tblFilterQuizUserIds
		select Quiz_ID, Participant_User_Id from Quiz_Participants as qp
		join #tblQuizIds on #tblQuizIds.quizId = qp.Quiz_id
		join Learner_Activity_Completion as lac on lac.Activity_id = qp.Quiz_id and lac.User_id = qp.Participant_User_Id' + @IdentityResultRange + @AssessmentResultRange;
            EXECUTE (@Query);
        END
    SET @Query = N'
        insert into #tblUserDetails
        select 
        Users.User_Id,
        User_Status
        from Users
        where Users.User_Id in
        (
        select Participant_User_Id from Quiz_Participants 
        JOIN #tblQuizIds on Quiz_Participants.Quiz_ID = #tblQuizIds.quizId
        JOIN #tblAllowedUserIds on Quiz_Participants.Participant_User_Id = #tblAllowedUserIds.userId
        )' + @FilterQuery + '
        ' + CASE WHEN @isPaginated = 1 THEN ' ORDER BY ' + IIF (1 = @ColumnEncrytpionEnabled, ' Users.Updated_On', ' Display_Name') + ' OFFSET ' + CAST (@offSet AS VARCHAR (20)) + ' ROWS 
        FETCH NEXT ' + CAST (@rowCount AS VARCHAR (20)) + ' ROWS ONLY
        ' ELSE '' END + '';
            EXECUTE (@Query);
            SET @Query = N'
        select 
        us.user_id as userId,
        tblUsers.Display_Name as fullName,
        tblUsers.First_Name as firstName ,
        tblUsers.Last_Name as lastName ,
        tblUsers.user_name as userName,
        us.User_Status as userStatus,
        tblUsers.Email,
        qp.Updated_On as completionDate,
        qp.Timespent as timeSpent,
        qp.Identity_Result_Score as identityResultScore,
        qp.Identity_Result as identityResult,
        u.Display_Name as identityFullName,
        qp.Identity_Updated_On as identityUpdatedOn,
        qp.Modified_Result as modifiedResult,
        qsv.CorrectCount as correctQuestionCount,
        qsv.UserScore as score,
        qsv.UserScorePercentage as scorePercentage,
        qsv.QuestionTotalScore as totalScore,
        qsv.Result as status,
        qsv.QuestionCount as totalQuestionCount,
        JSON_VALUE(mam.Mapping_Meta_Data,''$.contentLanguage'') as contentLanguage,
		(select count(1)+1 from Quiz_Participants_Past_Attempts
		JOIN #tblQuizIds on Quiz_Participants_Past_Attempts.Quiz_ID = #tblQuizIds.quizId
		JOIN #tblAllowedUserIds on Quiz_Participants_Past_Attempts.Participant_User_Id = #tblAllowedUserIds.userId
		where Participant_User_Id = us.user_id
		) as attemptCount,
		(select count(1) from Module_Audiences_Archive mau
		join Module_Activities_Mapping mam on mau.Module_ID=Mam.Module_ID
		where User_id=us.user_id and Archival_Type in (1,3)
		and Activity_Id=qsv.ActivityId)
		as resetCount,'
+
CASE WHEN @fetchParticipantAnswers = 1 THEN '(
        select
        Question_No as questionNo,
        is_Correct as isCorrect, 
        JSON_QUERY(Participant_Answer_Data,''$.answers'') as participantAnswerData
        from
        Quiz_Participant_Answers where Quiz_Id = qsv.ActivityId and Participant_User_Id = qp.Participant_User_Id
        FOR JSON PATH
        ) as quizAnswerDetails,' ELSE '' END + IIF (ISNULL(@isIltQuizActivity, 0) = 0, '', 'instructorName, batchName,') + @ColumnName + '
        from #tblQuizIds
        INNER JOIN QuizScore_Attempts_View as qsv on #tblQuizIds.quizId = qsv.ActivityId
        INNER JOIN Module_Activities_Mapping as mam on qsv.ActivityId = mam.Activity_ID
        left join 
        (
	        select Participant_User_Id,Quiz_ID,Updated_On,Timespent,Participant_Status,0 as Attempt_Number,Identity_Result_Score,Identity_Result,Identity_Updated_By,Identity_Updated_On,Modified_Result from Quiz_Participants
	        ' + IIF (@identityResultType != 0
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                AND @assessmentResultType != 0, ' join #tblFilterQuizUserIds on #tblFilterQuizUserIds.quizId = Quiz_Participants.Quiz_Id and #tblFilterQuizUserIds.userId = Quiz_Participants.Participant_User_Id', '') + '
	        UNION
	        select Participant_User_Id,Quiz_ID,Updated_On,Timespent,Participant_Status,Attempt_Number,Identity_Result_Score,Identity_Result,Identity_Updated_By,Identity_Updated_On,Modified_Result from Quiz_Participants_Past_Attempts
	        ' + IIF (@identityResultType != 0
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                              AND @assessmentResultType != 0, ' join #tblFilterQuizUserIds on #tblFilterQuizUserIds.quizId = Quiz_Participants_Past_Attempts.Quiz_Id and #tblFilterQuizUserIds.userId = Quiz_Participants_Past_Attempts.Participant_User_Id', '') + '
        ) as qp on qsv.UserId = qp.Participant_User_Id and qsv.ActivityId = qp.Quiz_ID and qsv.AttemptNumber = qp.Attempt_Number
        inner join #tblUserDetails as us on qsv.UserId = us.User_Id
        INNER JOIN Users tblUsers ON tblUsers.User_Id = us.User_Id
        JOIN #tblAllowedUserIds on qsv.UserId = #tblAllowedUserIds.userId
        ' + IIF (ISNULL(@isIltQuizActivity, 0) = 0, '', 'join #tblIltBatchDetails ilt on ilt.UserId = qsv.UserId') + '
        left join UDF_Summary on us.User_Id = UDF_Summary.User_Id
        left join Users as u on qp.Identity_Updated_By = u.User_Id and qp.Identity_Updated_By IS NOT NULL
        where qp.Participant_Status = 2 

        order by ' + IIF (1 = @ColumnEncrytpionEnabled, ' completionDate', ' tblUsers.user_name') + ',attemptCount
        ';
    EXECUTE (@Query);
END

GO
---- End of Script 40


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
		authorProfileImage nvarchar(500),
		commentedText nvarchar(max),
		contextName nvarchar(200),
		businessRoleName nvarchar(200)	
	);

	--Get All Buzz Posts with Count

	INSERT INTO #tmpBuzzPosts
	EXEC GetBuzzPostsForCorp @userId,null,null,1,0,100,0,1,null,null,null,0,0,0,null,0;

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
---- End of Script 41


CREATE OR ALTER  PROCEDURE [dbo].[GetDocumentAnalyticsByUser]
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
  userStatus INT,
  viewedPageCount INT,
  endDate DATETIME,
  completedOn DATETIME,
  mappingMetaData NVARCHAR(MAX),
  activityId INT
);

DECLARE @ColumnEncrytpionEnabled NVARCHAR(50)
SET @ColumnEncrytpionEnabled = (SELECT JSON_VALUE(Setting_Value,'$.piiDataEncyrpted') From Application_Settings Where Setting_Id = 41)

INSERT INTO #tblActivityIds
   SELECT VALUE from string_split(@activityIds,',');

CREATE TABLE #tblAllowedUserIds
(
  userId INT
);

INSERT INTO #tblAllowedUserIds
   SELECT User_Id FROM dbo.GetAllowedUserIdsForAdminAccess(@adminUserId)

DECLARE @allowedUserCount INT 
SET @allowedUserCount = (SELECT COUNT(userId) FROM #tblAllowedUserIds);

IF(@allowedUserCount = 0)
BEGIN
INSERT INTO #tblAllowedUserIds
  Select Distinct User_ID from Learner_Activity_Analytics
	JOIN #tblActivityIds on Learner_Activity_Analytics.Activity_Id = #tblActivityIds.Activity_ID
END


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
u.User_Status as userStatus,
(
	select COUNT(distinct [key]) from
	(
		select [key]
		from Learner_Activity_Analytics 
		inner join #tblActivityIds
		on #tblActivityIds.Activity_ID = Learner_Activity_Analytics.Activity_Id
		JOIN #tblUserDetails u on u.User_Id = Learner_Activity_Analytics.User_Id
		CROSS APPLY 
		(
			select
			[key]
			from
			OPENJSON(Meta_data)
			where value > 0
		)
		as pageViews
		where Learner_Activity_Analytics.Activity_Id = actUsers.Activity_Id and Learner_Activity_Analytics.User_Id = u.User_Id and Meta_data is not null and Meta_data <> '' and ISJSON(Meta_data) > 0
	)a
) as viewedPageCount,
(
	select max(End_Time)
	from Learner_Activity_Analytics 
	where Activity_Id = actUsers.Activity_Id and User_Id = u.User_Id 
) as endDate,
lac.Completed_On as completedOn,
mam.Mapping_Meta_Data as mappingMetaData,
actUsers.Activity_Id as activityId
from #tblActivityUsers actUsers
JOIN Module_Activities_Mapping mam on actUsers.Activity_Id = mam.Activity_ID
LEFT JOIN Learner_Activity_Completion lac on actUsers.Activity_Id = lac.Activity_Id AND actUsers.User_Id = lac.User_Id
JOIN #tblUserDetails u on actUsers.User_Id = u.User_Id
JOIN #tblActivityIds on actUsers.Activity_Id = #tblActivityIds.Activity_ID		
group by u.User_Id,u.User_Status,mam.Mapping_Meta_Data,actUsers.Activity_Id,lac.Completed_On



SET @totalUserCount = (Select count(*) from #analyticDetails)

IF(@rowCount > 0)
BEGIN
SET @Query =
N'
Select 
userId,
users.User_Name as userName,
users.First_Name as firstName,
users.Display_Name as userFullName,
users.Last_Name as lastName,
userStatus,
viewedPageCount,
endDate,
completedOn,
mappingMetaData,
activityId,
'+ @ColumnName + '
from #analyticDetails ad
join #tblUserDetails u on ad.userId = u.User_Id
inner join users on u.user_Id = users.User_Id
'+
IIF('true' = @ColumnEncrytpionEnabled,' ORDER BY users.UPDATED_ON',' ORDER BY Display_Name')
+'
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
users.User_Name as userName,
users.First_Name as firstName,
users.Display_Name as userFullName,
users.Last_Name as lastName,
userStatus,
viewedPageCount,
endDate,
completedOn,
mappingMetaData,
activityId,
'+ @ColumnName + '
from #analyticDetails ad
join #tblUserDetails u on ad.userId = u.User_Id
inner join users on u.user_Id = users.User_Id'

EXEC(@Query)
END
END
GO
---- End of Script 42


/****** Object:  StoredProcedure [dbo].[GetFlashCardAnalyticsByUserCard]    Script Date: 1/30/2020 2:42:45 PM ******/
DROP PROCEDURE IF EXISTS [dbo].[GetFlashCardAnalyticsByUserCard]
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

	@totalCount INT = 0 OUTPUT,
	@searchStringForEncryption NVARCHAR (150)=NULL

AS
BEGIN
    DECLARE @udfSummaryColumnWithAlias AS NVARCHAR (MAX) = NULL;
    DECLARE @Query AS NVARCHAR (MAX) = NULL;
    DECLARE @searchQuery AS NVARCHAR (MAX) = NULL;
    DECLARE @OffSetQuery AS NVARCHAR (MAX) = NULL;
    DECLARE @ColumnEncrytpionEnabled AS BIT = NULL;
    SET @ColumnEncrytpionEnabled = (SELECT JSON_VALUE(Setting_Value, '$.piiDataEncyrpted')
                                    FROM   Application_Settings
                                    WHERE  Setting_Id = 41);
    DECLARE @searchFilterApplied AS BIT = NULL;
    CREATE TABLE #tblFilteredUserIds (
        User_Id INT
    );
    CREATE TABLE #tblActivityIds (
        Activity_Id INT
    );
    INSERT INTO #tblActivityIds
    SELECT Value
    FROM   string_split (@activityIds, ',');
    SELECT @udfSummaryColumnWithAlias = ISNULL(@udfSummaryColumnWithAlias + ',', '') + columnName
    FROM   (SELECT Field_Id,
                   CASE WHEN Field_Type = 'String' THEN 'Field_Value_' + CAST (Field_ID AS VARCHAR (10)) ELSE 'List_Item_Value_' + CAST (Field_ID AS VARCHAR (10)) END + ' as [' + Field_Name + ']' AS columnName
            FROM   Organisation_Meta_Data_Definitions) AS columnNames;
    CREATE TABLE #tmpFlashcardAnalyticsByUserCard (
        Card_Number INT          ,
        Time_Spent  DECIMAL      ,
        User_Id     INT          ,
        Activity_Id INT          ,
        Score       NVARCHAR (5) ,
        Attempts    INT          ,
        Card_Type   NVARCHAR (50)
    );
    INSERT INTO #tmpFlashcardAnalyticsByUserCard
    SELECT fauc.Card_Number,
           fauc.Time_Spent,
           fauc.User_Id,
           fauc.Activity_Id,
           fauc.Score,
           fauc.Attempts,
           fauc.Card_Type
    FROM   FlashCard_Analytics_By_User_Card_View AS fauc
           INNER JOIN
           #tblActivityIds
           ON #tblActivityIds.Activity_Id = fauc.Activity_Id;
    CREATE TABLE #tblUserIds (
        UserId INT
    );
    INSERT INTO #tblUserIds
    SELECT User_Id
    FROM   Module_Audiences
    WHERE  User_Id IN (SELECT User_Id
                       FROM   dbo.GetAllowedUserIdsForAdminAccess(@adminUserId));
    IF NOT EXISTS (SELECT 1
                   FROM   #tblUserIds)
        BEGIN
            INSERT INTO #tblUserIds
            SELECT DISTINCT User_Id
            FROM   #tmpFlashcardAnalyticsByUserCard
                   INNER JOIN
                   #tblActivityIds
                   ON #tmpFlashcardAnalyticsByUserCard.Activity_Id = #tblActivityIds.Activity_Id;
        END
    CREATE TABLE #tmpUserCardAnalytics (
        User_Id   INT           ,
        analytics NVARCHAR (MAX)
    );
    INSERT INTO #tmpUserCardAnalytics
    SELECT fabuc.USER_ID,
           (SELECT   fabucc.Card_Number AS cardNumber,
                     fabucc.Time_Spent AS timeSpent,
                     fabucc.Score AS score,
                     fabucc.Attempts AS attempts,
                     fabucc.Card_Type AS cardType,
                     JSON_VALUE(mam.Mapping_Meta_Data, '$.contentLanguage') AS language
            FROM     #tmpFlashcardAnalyticsByUserCard AS fabucc
            WHERE    fabucc.User_Id = fabuc.USER_ID
                     AND fabucc.Activity_Id = fabuc.Activity_Id
            ORDER BY fabucc.Card_Number
            FOR      JSON PATH) AS analytics
    FROM   (SELECT DISTINCT USER_ID,
                            Activity_Id
            FROM   #tmpFlashcardAnalyticsByUserCard) AS fabuc
           INNER JOIN
           Module_Activities_Mapping AS mam
           ON fabuc.Activity_Id = mam.Activity_ID
           INNER JOIN
           #tblActivityIds
           ON fabuc.Activity_Id = #tblActivityIds.Activity_Id
           INNER JOIN
           #tblUserIds AS tu
           ON tu.UserId = fabuc.User_Id;
    IF @searchStringForEncryption IS NOT NULL
       AND (ISNULL(@columnEncrytpionEnabled, 0) = 1)
        BEGIN
            INSERT INTO #tblFilteredUserIds
            EXECUTE FilterUserIdsForEncryptedDB NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, @searchStringForEncryption, NULL, NULL, NULL;
            SET @searchFilterApplied = 1;
        END
    ELSE
        IF @searchString IS NOT NULL
           AND (ISNULL(@columnEncrytpionEnabled, 0) = 0)
            BEGIN
                INSERT INTO #tblFilteredUserIds
                EXECUTE FilterUserIds NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, @searchString, NULL, NULL, NULL;
                SET @searchFilterApplied = 1;
            END
    SET @Query = N'SET @totalCount  = 
	(
		select  COUNT(DISTINCT tua.User_Id) from  #tmpUserCardAnalytics as tua 
		join #tblUserIds as tu  on tua.User_Id = tu.UserId
		' + IIF (@searchFilterApplied = 1, 'join #tblFilteredUserIds fu on tu.UserId = fu.User_Id', '') + '
	) ';
    EXECUTE sp_executesql @Query, N'@totalCount int out', @totalCount OUTPUT;
    IF @limit != -1
        SET @OffSetQuery = ' OFFSET ' + CAST (@offset AS VARCHAR (20)) + ' ROWS FETCH NEXT ' + CAST (@limit AS VARCHAR (20)) + ' ROWS ONLY';
    ELSE
        SET @OffSetQuery = '';
    SET @Query = N'
		select 
		tu.userId as userId,
		u.Display_Name as userFullName,
		u.User_Name as userName,
		u.Email as userEmail,
		case when u.User_Status = 1 then ''Active'' when u.User_Status = 2 then ''Inactive'' when u.User_Status = 3 then ''Locked'' else ''Active'' end as userStatus,
		tua.analytics as analytics,
		' + @udfSummaryColumnWithAlias + '
		from 
		#tmpUserCardAnalytics as tua
		join #tblUserIds as tu  on tua.User_Id = tu.UserId
		INNER JOIN Users u ON u.User_Id = tu.UserId 
		LEFT JOIN UDF_Summary on tua.User_Id = UDF_Summary.User_Id ' + IIF (@searchFilterApplied = 1, 'join #tblFilteredUserIds fu on u.User_Id = fu.User_Id', '') + '
		ORDER BY ' + IIF (@columnEncrytpionEnabled = 1, ' u.Updated_On', ' u.Display_Name') + @OffSetQuery;
    EXECUTE (@Query);
END
GO
---- End of Script 43


/****** Object:  StoredProcedure [dbo].[GetFlashCardAnalyticsByUsers]    Script Date: 1/30/2020 2:42:45 PM ******/
DROP PROCEDURE IF EXISTS [dbo].[GetFlashCardAnalyticsByUsers]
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

	@totalCount INT = 0 OUTPUT,
	@searchStringForEncryption NVARCHAR (150)=NULL

AS
BEGIN

DECLARE @udfSummaryColumnWithAlias AS NVARCHAR (MAX) = NULL;
DECLARE @Query AS NVARCHAR(MAX) 
DECLARE @searchQuery  AS NVARCHAR(MAX) 
DECLARE @OffSetQuery  AS NVARCHAR(MAX) 
DECLARE @ColumnEncrytpionEnabled BIT
SET @ColumnEncrytpionEnabled = (SELECT JSON_VALUE(Setting_Value,'$.piiDataEncyrpted') From Application_Settings Where Setting_Id = 41)
DECLARE @searchFilterApplied AS BIT = NULL;

 CREATE TABLE #tblActivityIds (
        Activity_Id INT
    );
    INSERT INTO #tblActivityIds
    SELECT Value
    FROM   string_split (@activityIds, ',');
    SELECT @udfSummaryColumnWithAlias = ISNULL(@udfSummaryColumnWithAlias + ',', '') + columnName
    FROM   (SELECT Field_Id,
                   CASE WHEN Field_Type = 'String' THEN 'Field_Value_' + CAST (Field_ID AS VARCHAR (10)) ELSE 'List_Item_Value_' + CAST (Field_ID AS VARCHAR (10)) END + ' as [' + Field_Name + ']' AS columnName
            FROM   Organisation_Meta_Data_Definitions) AS columnNames;
    CREATE TABLE #tblUserIds (
        User_Id INT
    );
    CREATE TABLE #tblFilteredUserIds (
        User_Id INT
    );
    INSERT INTO #tblUserIds
    SELECT User_Id
    FROM   Module_Audiences
    WHERE  User_Id IN (SELECT User_Id
                       FROM   dbo.GetAllowedUserIdsForAdminAccess(@adminUserId));
    IF NOT EXISTS (SELECT 1
                   FROM   #tblUserIds)
        BEGIN
            INSERT INTO #tblUserIds
            SELECT User_Id
            FROM   FlashCard_Analytics_By_User_View
                   INNER JOIN
                   #tblActivityIds
                   ON FlashCard_Analytics_By_User_View.Activity_Id = #tblActivityIds.Activity_Id;
        END
    CREATE TABLE #tmpUserAnalytics (
        Started_On       DATETIME,
        Completed_On     DATETIME,
        Total_Time_Spent BIGINT  ,
        Score            BIGINT  ,
        Activity_Id      INT     ,
        User_Id          INT     
    );
    IF @limit != -1
        SET @OffSetQuery = ' OFFSET ' + CAST (@offset AS VARCHAR (20)) + ' ROWS FETCH NEXT ' + CAST (@limit AS VARCHAR (20)) + ' ROWS ONLY';
    ELSE
        SET @OffSetQuery = '';
    IF @searchStringForEncryption IS NOT NULL
       AND (ISNULL(@columnEncrytpionEnabled, 0) = 1)
        BEGIN
            INSERT INTO #tblFilteredUserIds
            EXECUTE FilterUserIdsForEncryptedDB NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, @searchStringForEncryption, NULL, NULL, NULL;
            SET @searchFilterApplied = 1;
        END
    ELSE
        IF @searchString IS NOT NULL
           AND (ISNULL(@columnEncrytpionEnabled, 0) = 0)
            BEGIN
                INSERT INTO #tblFilteredUserIds
                EXECUTE FilterUserIds NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, @searchString, NULL, NULL, NULL;
                SET @searchFilterApplied = 1;
            END
    SET @Query = N'SET @totalCount  = 
	(
		select  
		COUNT(DISTINCT tu.User_Id) from  #tblUserIds as tu 
		' + IIF (@searchFilterApplied = 1, 'join #tblFilteredUserIds fu on tu.User_Id = fu.User_Id', '') + '
		join FlashCard_Analytics_By_User_View as u  
		on tu.User_Id = u.User_Id 
	)';
    EXECUTE sp_executesql @Query, N'@totalCount int out', @totalCount = @totalCount OUTPUT;
    SET @Query = N'
		insert into #tmpUserAnalytics
		Select Started_On,Completed_On,Total_Time_Spent,Score,FlashCard_Analytics_By_User_View.Activity_Id,u.User_Id
		from FlashCard_Analytics_By_User_View 
		JOIN #tblActivityIds on FlashCard_Analytics_By_User_View.Activity_Id = #tblActivityIds.Activity_Id
		JOIN #tblUserIds u on FlashCard_Analytics_By_User_View.User_Id = u.User_Id 
		' + IIF (@searchFilterApplied = 1, 'join #tblFilteredUserIds fu on u.User_Id = fu.User_Id', '') + '
		 order by Completed_On' + @OffSetQuery;
	EXEC (@Query)
    SET @Query = N'
		select 
		u.User_Name as userName,
		u.Display_Name as userFullName,
		u.Email as userEmail,
		u.Mobile_Number as [Mobile Number],
		tua.Started_On as startedOn,
		tua.Completed_On as completedOn,
		tua.Total_Time_Spent as timeSpent,
		tua.Score as score,
		tua.Activity_Id,
		JSON_VALUE(mam.Mapping_Meta_Data,''$.contentLanguage'') as language,
		case when u.User_Status = 1 then ''Active'' when u.User_Status = 2 then ''Inactive'' when u.User_Status = 3 then ''Locked'' else ''Active'' end as Status,
		' + @udfSummaryColumnWithAlias + '
		from
		#tmpUserAnalytics tua
		join Users u on u.User_Id = tua.User_Id
		' + IIF (@searchFilterApplied = 1, 'join #tblFilteredUserIds fu on u.User_Id = fu.User_Id', '') + '
		INNER JOIN Module_Activities_Mapping mam on tua.Activity_Id = mam.Activity_Id
		left join UDF_Summary on tua.User_Id = UDF_Summary.User_Id' + IIF (ISNULL(@columnEncrytpionEnabled, 0) = 1, ' order by tua.Completed_On', ' order by u.Display_Name') + '';
	EXEC(@Query)

END
GO
---- End of Script 44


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
+' order by '+IIF(ISNULL(@ColumnEncrytpionEnabled,0) = 1,'[Completed Learning Hrs (by '+@journeyTerminology+')]','[User Name]')
END

EXEC(@Query)

END 
GO
---- End of Script 45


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
ORDER BY '+IIF(ISNULL(@ColumnEncrytpionEnabled,0) = 1,'['+@skillTerminology_1+' Score(Current)]','[User Name]')
EXEC(@query)
END 
GO
---- End of Script 46


/****** Object:  StoredProcedure [dbo].[GetJourneyReportByUser]    Script Date: 1/30/2020 2:42:45 PM ******/
DROP PROCEDURE [dbo].[GetJourneyReportByUser]
GO
/****** Object:  StoredProcedure [dbo].[GetJourneyReportByUser]    Script Date: 1/30/2020 2:42:45 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER OFF
GO


CREATE  OR ALTER     PROCEDURE [dbo].[GetJourneyReportByUser]
	@journeyId INT,
	@takeCount INT = 0,
	@skipCount INT = 0,
	@totalUserCount INT OUTPUT  
AS
BEGIN

--set statistics time on
--set statistics io on

--IF OBJECT_ID('tempdb..#tblUserIds') IS NOT NULL DROP TABLE #tblUserIds
--IF OBJECT_ID('tempdb..#tblJourneyModuleIds') IS NOT NULL DROP TABLE #tblJourneyModuleIds
--IF OBJECT_ID('tempdb..#tblActivityScoresView') IS NOT NULL DROP TABLE #tblActivityScoresView
--IF OBJECT_ID('tempdb..#tblUdfDetails') IS NOT NULL DROP TABLE #tblUdfDetails
--DECLARE @journeyId INT = 21

--IF OBJECT_ID('tempdb..#tblUserIds') IS NOT NULL
--    DROP TABLE #tblUserIds

--IF OBJECT_ID('tempdb..#tblUdfDetails') IS NOT NULL
--    DROP TABLE #tblUdfDetails

--IF OBJECT_ID('tempdb..#tblActivityScoresView') IS NOT NULL
--    DROP TABLE #tblActivityScoresView

CREATE TABLE #tblUserDetail
(
User_Id INT
)

CREATE TABLE #tblJourneyModuleIds
(
 module_id INT
)

CREATE TABLE #tblActivityScoresView
(
ActivityId INT,
UserId INT,
UserScorePercentage DECIMAL,
Result NVARCHAR(10)
)

CREATE TABLE #tblTempResults
(
UserId INT,
journeyModuleCount INT,
SkillCount INT,
ModuleCount INT,
ParticipationCount INT,
CompletionCount INT,
AssesmentCount INT,
AssesmentUserCount INT,
PassCount INT,
AverageScore INT
)

IF @takeCount > 0
BEGIN
INSERT INTO #tblUserDetail
	SELECT Users.User_Id from Journey_Users 
	JOIN Users on Journey_Users.User_Id = Users.User_Id
	where Journey_Id = @journeyId
	order by Users.User_Id
OFFSET @skipCount ROWS FETCH NEXT @takeCount ROWS ONLY
END
ELSE
BEGIN
INSERT INTO #tblUserDetail
	SELECT Users.User_Id  from Journey_Users 
	JOIN Users on Journey_Users.User_Id = Users.User_Id
	where Journey_Id = @journeyId
	order by Users.User_Id
END


INSERT INTO #tblJourneyModuleIds
   Select distinct Module_Id from Journey_Modules jm
   where jm.Journey_Id = @journeyId and Order_No != 0 and Order_No is not null 

SET @totalUserCount = (Select count(User_id) from Journey_Users 
						where Journey_Id = @journeyId);

insert into #tblActivityScoresView
select * from ActivityScores_View
where UserId in
(
	select User_Id from #tblUserDetail
)

INSERT INTO #tblTempResults
select #tblUserDetail.User_Id as UserId,
 (select count(*) from #tblJourneyModuleIds) as journeyModuleCount,
(
	select count(distinct Skill_Id) from Skill_Users_Mapping 
	where 
	User_Id = User_Id AND 
	EXISTS
	(
		SELECT M.Module_ID from Modules M 
		WHERE M.Module_ID IN (select * from #tblJourneyModuleIds) AND
		M.Skill_Id = Skill_Users_Mapping.Skill_Id and 
		(M.Module_State in (2,4)  or (M.Module_Type = 4 and M.Module_State in (2,3)) 
		or (M.Module_Type =  2 and M.Module_State = 1)) 
	)
) as SkillCount,
(
	select count(distinct Module_Audiences.Module_ID) from Module_Audiences 
	INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
	where Module_Audiences.Module_ID IN (select * from #tblJourneyModuleIds)
	AND User_Id = #tblUserDetail.User_Id AND (Modules.Module_State in (2,4)  
	or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or
	(Modules.Module_Type =  2 and Modules.Module_State = 1)) 
) as ModuleCount,
(
	select COUNT(Module_ID) from
	(
		SELECT distinct Module_Audiences.Module_ID FROM Module_Audiences
		INNER JOIN Modules On Module_Audiences.Module_ID = Modules.Module_ID
		INNER JOIN Module_Activities_Mapping ON Module_Audiences.Module_ID = Module_Activities_Mapping.Module_ID
		INNER JOIN Learner_Activity_Analytics  ON Module_Activities_Mapping.Activity_ID = Learner_Activity_Analytics.Activity_ID AND Module_Audiences.User_ID = Learner_Activity_Analytics.User_ID
		WHERE Module_Audiences.Module_ID IN (select * from #tblJourneyModuleIds) AND
		(Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1))
		AND Modules.Module_Type = 1 and Module_Audiences.User_Id =  #tblUserDetail.User_Id 
			
		UNION

		SELECT distinct Module_Audiences.Module_ID FROM Module_Audiences
		INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
		WHERE Module_Audiences.Module_ID IN (select * from #tblJourneyModuleIds) AND
		(Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1))
		AND Modules.Module_Type IN (2,3)
		AND Module_Audiences.Completion_Percentage > 0
		AND User_Id =  #tblUserDetail.User_Id 

		UNION

		SELECT distinct Module_Audiences.Module_ID FROM Module_Audiences
		INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
		WHERE Module_Audiences.Module_ID IN (select * from #tblJourneyModuleIds) AND 
		(Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1))
		AND Modules.Module_Type = 4
		AND Module_Audiences.Is_Complete = 1
		AND User_Id =  #tblUserDetail.User_Id 
	)a
) as ParticipationCount,
(
	SELECT COUNT(distinct Module_Audiences.Module_ID) FROM Module_Audiences
	INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID and Is_Complete = 1
	WHERE Module_Audiences.Module_ID IN (select * from #tblJourneyModuleIds) AND 
	(Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1)) AND User_Id =  #tblUserDetail.User_Id 
) as CompletionCount,
(
	SELECT COUNT(DISTINCT Activities.Activity_ID) FROM Activities 
	INNER JOIN Module_Activities_Mapping on Activities.Activity_Id = Module_Activities_Mapping.Activity_Id
	INNER JOIN Module_Audiences on Module_Activities_Mapping.Module_ID = Module_Audiences.Module_ID
	INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID AND Module_Audiences.User_Id =  #tblUserDetail.User_Id 
	where User_Id =  #tblUserDetail.User_Id 
	and Module_Audiences.Module_ID IN (select * from #tblJourneyModuleIds) AND 
	((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like '%thetrainingarcade.com%'))
) as AssesmentCount,
1 as AssesmentUserCount,
ISNULL
(
(
	SELECT COUNT(distinct Module_Activities_Mapping.Activity_Id) FROM Module_Audiences
	INNER JOIN Modules On Module_Audiences.Module_ID = Modules.Module_ID
	INNER JOIN Module_Activities_Mapping ON Module_Audiences.Module_ID = Module_Activities_Mapping.Module_ID
	INNER JOIN #tblActivityScoresView  ON Module_Activities_Mapping.Activity_ID = #tblActivityScoresView.activityId AND Module_Audiences.User_ID = #tblActivityScoresView.UserId
	WHERE Module_Audiences.Module_ID IN (select * from #tblJourneyModuleIds) AND
	(Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1)) and #tblActivityScoresView.Result = 'Pass'
	AND Module_Audiences.User_Id =  #tblUserDetail.User_Id 
),0) as PassCount,
ISNULL
(
(
	SELECT AVG(UserScorePercentage) FROM Module_Audiences
	INNER JOIN Modules On Module_Audiences.Module_ID = Modules.Module_ID
	INNER JOIN Module_Activities_Mapping ON Module_Audiences.Module_ID = Module_Activities_Mapping.Module_ID
	INNER JOIN #tblActivityScoresView  ON Module_Activities_Mapping.Activity_ID = #tblActivityScoresView.activityId AND Module_Audiences.User_ID = #tblActivityScoresView.UserId
	WHERE Module_Audiences.Module_ID IN (select * from #tblJourneyModuleIds) AND
	(Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1)) 
	AND Module_Audiences.User_Id =  #tblUserDetail.User_Id 
),0) as AverageScore
from #tblUserDetail
order by #tblUserDetail.User_Id


Select UserId,
Users.User_Name userName,
Users.Display_Name userFullName,
journeyModuleCount,
SkillCount,
ModuleCount,
CASE WHEN 
ModuleCount > 0 THEN CAST(((CAST(ParticipationCount AS FLOAT)/ CAST(ModuleCount AS FLOAT)) * 100) AS DECIMAL(18,2))
ELSE 0 END as ParticipationCount,
CASE WHEN 
ModuleCount > 0 THEN CAST(((CAST(CompletionCount AS FLOAT)/ CAST(ModuleCount AS FLOAT)) * 100) AS DECIMAL(18,2))
ELSE 0 END as CompletionCount,
AssesmentCount,
AssesmentUserCount  ,
case WHEN
AssesmentCount > 0 THEN CAST((CAST(PassCount AS FLOAT) / CAST(AssesmentCount AS FLOAT)) * 100 AS DECIMAL(18,2))
ELSE 0 END as PassCount,
AverageScore   from #tblTempResults
INNER JOIN Users ON Users.User_Id = #tblTempResults.UserId
END

GO
---- End of Script 47


/****** Object:  StoredProcedure [dbo].[GetJourneyUserModuleReport]    Script Date: 1/30/2020 2:42:45 PM ******/
DROP PROCEDURE [dbo].[GetJourneyUserModuleReport]
GO
/****** Object:  StoredProcedure [dbo].[GetJourneyUserModuleReport]    Script Date: 1/30/2020 2:42:45 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE or ALTER   PROCEDURE [dbo].[GetJourneyUserModuleReport]
(
    @journeyId INT,
	@offSet INT = 0,
	@rowCount INT,
	@totalUserCount INT OUTPUT
)
AS
BEGIN

CREATE TABLE #journeyUserModules
(
  user_Id INT,
  module_Id INT
)

CREATE TABLE #tblFilteredUserModules
(
  user_Id INT,
  module_Id INT
)

INSERT INTO #journeyUserModules
   Select ju.User_Id, ma.Module_ID
   from Journey_Users ju
   JOIN Journey_Modules jm on ju.Journey_Id = jm.Journey_Id
   JOIN Module_Audiences ma on jm.Module_Id = ma.Module_ID AND
   ju.User_Id = ma.User_Id
   where ju.Journey_Id = @journeyId and jm.Order_No != 0 and jm.Order_No is not null 
   group by ju.User_Id, ma.Module_ID

SET @totalUserCount = (Select count(user_id) from #journeyUserModules);

IF @rowCount > 0
INSERT INTO #tblFilteredUserModules
  Select * from #journeyUserModules 
  group by user_id,module_id 
  order by user_id,module_id 
  OFFSET @offset ROWS FETCH NEXT @rowCount ROWS ONLY 
ELSE
 INSERT INTO #tblFilteredUserModules
  Select * from #journeyUserModules 
   group by user_id,module_id 
  order by user_id,module_id 

   Select 
   jum.user_Id as userId,
   u.User_Name as userName,
   u.Display_Name as userFullName,
   m.Module_Name as moduleName,
   jum.module_Id as moduleId,
   ma.Published_On as enrolledOn,
   ma.Completed_On as completedOn,
   ma.Completion_Percentage as completionLevel,
   s.Skill_Name as skillName,
   m.Module_Type as moduleType,
   m.Module_Metadata as metaInformation,
   m.Module_LessonId as lessonId,
   m.Module_State as state
   from #tblFilteredUserModules jum
   JOIN Module_Audiences ma on jum.module_Id = ma.Module_ID AND jum.user_Id = ma.User_Id
   JOIN Modules m on jum.module_Id = m.Module_ID
   JOIN Skills s on m.Skill_ID = s.Skill_ID
   JOIN Users u on jum.user_Id = u.User_Id  

END

GO
---- End of Script 48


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

CREATE TABLE #tblLeaderboardDetails (
        userId    INT            ,
        userRank  INT            ,
        userScore DECIMAL (18, 2)
    );
    CREATE TABLE #tblFilterUserIds (
        User_Id INT
    );
    CREATE TABLE #tblSkillIds (
        Skill_Id INT
    );
    IF @skillIds IS NOT NULL
        BEGIN
            INSERT INTO #tblSkillIds
            SELECT [value]
            FROM   OPENJSON (@skillIds);
        END
    IF @filterDataCriteria IS NOT NULL
        BEGIN
            INSERT INTO #tblFilterUserIds
            EXECUTE FilterUserIds @filterDataCriteria, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL;
        END
    IF @fromYear IS NULL
       AND @skillIds IS NULL
        BEGIN
            INSERT INTO #tblLeaderboardDetails
            SELECT   Leaderboard.User_Id AS userId,
                     DENSE_RANK() OVER (ORDER BY MAX(Score) DESC) AS userRank,
                     MAX(Score) AS userScore
            FROM     Leaderboard
                     INNER JOIN
                     Users
                     ON Leaderboard.User_Id = Users.User_Id
            WHERE    Is_Opted_Out = 0
                     AND User_Status <> 2
                     AND User_Status <> 4
                     AND (@filterDataCriteria IS NULL
                          OR Leaderboard.User_Id IN (SELECT User_Id
                                                     FROM   #tblFilterUserIds))
            GROUP BY Leaderboard.User_Id;
        END
    ELSE
        IF @skillIds IS NULL
            BEGIN
                INSERT INTO #tblLeaderboardDetails
                SELECT   Leaderboard_Monthly_Summary.User_Id AS userId,
                         DENSE_RANK() OVER (ORDER BY SUM(Points_Earned) DESC) AS userRank,
                         SUM(Points_Earned) AS userScore
                FROM     Leaderboard_Monthly_Summary
                         INNER JOIN
                         Leaderboard
                         ON Leaderboard_Monthly_Summary.User_Id = Leaderboard.User_Id
                         INNER JOIN
                         Users
                         ON Leaderboard_Monthly_Summary.User_Id = Users.User_Id
                WHERE    Is_Opted_Out = 0
                         AND User_Status <> 2
                         AND User_Status <> 4
                         AND (@filterDataCriteria IS NULL
                              OR Leaderboard_Monthly_Summary.User_Id IN (SELECT User_Id
                                                                         FROM   #tblFilterUserIds))
                         AND (@fromYear IS NULL
                              OR (CAST (Leaderboard_Monthly_Summary.Year AS VARCHAR (5)) + CASE WHEN LEN(Month) = 1 THEN '0' + CAST (Month AS VARCHAR (5)) ELSE CAST (Month AS VARCHAR (5)) END >= CAST (@fromYear AS VARCHAR (5)) + CASE WHEN LEN(@fromMonth) = 1 THEN '0' + CAST (@fromMonth AS VARCHAR (5)) ELSE CAST (@fromMonth AS VARCHAR (5)) END
                                  AND CAST (Leaderboard_Monthly_Summary.Year AS VARCHAR (5)) + CASE WHEN LEN(Month) = 1 THEN '0' + CAST (Month AS VARCHAR (5)) ELSE CAST (Month AS VARCHAR (5)) END <= CAST (@toYear AS VARCHAR (5)) + CASE WHEN LEN(@toMonth) = 1 THEN '0' + CAST (@toMonth AS VARCHAR (5)) ELSE CAST (@toMonth AS VARCHAR (5)) END))
                GROUP BY Leaderboard_Monthly_Summary.User_Id;
            END
        ELSE
            BEGIN
                INSERT INTO #tblLeaderboardDetails
                SELECT   Leaderboard_Monthly_Summary.User_Id AS userId,
                         DENSE_RANK() OVER (ORDER BY SUM(pointsEarned) DESC) AS userRank,
                         SUM(pointsEarned) AS userScore
                FROM     Leaderboard_Monthly_Summary
                         INNER JOIN
                         Leaderboard
                         ON Leaderboard_Monthly_Summary.User_Id = Leaderboard.User_Id
                         INNER JOIN
                         Users
                         ON Leaderboard_Monthly_Summary.User_Id = Users.User_Id CROSS APPLY (SELECT SUM(pointsEarned) AS pointsEarned
                                                                                             FROM   OPENJSON (Skill_Aggregates) WITH (skillId INT '$.skillId', pointsEarned DECIMAL (18, 2) '$.pointsEarned') AS skillAggregates
                                                                                                    INNER JOIN
                                                                                                    #tblSkillIds
                                                                                                    ON skillAggregates.skillId = #tblSkillIds.Skill_Id) AS skillPoints
                WHERE    Is_Opted_Out = 0
                         AND User_Status <> 2
                         AND User_Status <> 4
                         AND (@filterDataCriteria IS NULL
                              OR Leaderboard_Monthly_Summary.User_Id IN (SELECT User_Id
                                                                         FROM   #tblFilterUserIds))
                         AND (@fromYear IS NULL
                              OR (CAST (Leaderboard_Monthly_Summary.Year AS VARCHAR (5)) + CASE WHEN LEN(Month) = 1 THEN '0' + CAST (Month AS VARCHAR (5)) ELSE CAST (Month AS VARCHAR (5)) END >= CAST (@fromYear AS VARCHAR (5)) + CASE WHEN LEN(@fromMonth) = 1 THEN '0' + CAST (@fromMonth AS VARCHAR (5)) ELSE CAST (@fromMonth AS VARCHAR (5)) END
                                  AND CAST (Leaderboard_Monthly_Summary.Year AS VARCHAR (5)) + CASE WHEN LEN(Month) = 1 THEN '0' + CAST (Month AS VARCHAR (5)) ELSE CAST (Month AS VARCHAR (5)) END <= CAST (@toYear AS VARCHAR (5)) + CASE WHEN LEN(@toMonth) = 1 THEN '0' + CAST (@toMonth AS VARCHAR (5)) ELSE CAST (@toMonth AS VARCHAR (5)) END))
                         AND (@skillIds IS NULL
                              OR EXISTS (SELECT skillId
                                         FROM   OPENJSON (Skill_Aggregates) WITH (skillId INT '$.skillId', pointsEarned DECIMAL (18, 2) '$.pointsEarned') AS skillAggregates
                                                INNER JOIN
                                                #tblSkillIds
                                                ON skillAggregates.skillId = #tblSkillIds.Skill_Id))
                GROUP BY Leaderboard_Monthly_Summary.User_Id;
            END
    SELECT   TOP 1 @minYear = Year,
                   @minMonth = Month
    FROM     Leaderboard_Monthly_Summary
    ORDER BY Year, Month ASC;
    SELECT   userRank,
             userId,
             userScore,
             Display_Name AS userFullName,
             Profile_Pic AS userImage
    FROM     #tblLeaderboardDetails
             INNER JOIN
             Users
             ON #tblLeaderboardDetails.userId = Users.User_Id
    ORDER BY userRank;

END

GO
---- End of Script 49


CREATE OR ALTER PROCEDURE [dbo].[GetLeaderBoardDetails1]
	@filterDataCriteria NVARCHAR(MAX) ,
	@fromYear INT,
	@fromMonth INT,
	@toYear INT,
	@toMonth INT,
	@skillIds NVARCHAR(MAX),
	@isAdmin BIT,
	@isReport BIT,
	@offSet INT,
	@fetchCount INT,
	@userStatus INT,
	@fromDate DATETIME,
	@toDate DATETIME,
	@firstName NVARCHAR(100),
	@lastName NVARCHAR(100),
	@userName NVARCHAR(150),
	@email NVARCHAR(150),
	@userContexts NVARCHAR(50),
	@searchText NVARCHAR(150),
	@orderBy VARCHAR(1000),
	@orderByType VARCHAR(1000),
	@adminUserId INT,
	@retriveAllRecords BIT,
	@userNameEncrypted NVARCHAR(150) NULL,
	@emailEncrypted NVARCHAR(150) NULL,
	@searchTextEncrypted NVARCHAR(150) NULL
AS

BEGIN

--DROP TABLE IF EXISTS #tblFilterUserIds
--DROP TABLE IF EXISTS #tblSkillIds
--DROP TABLE IF EXISTS #tblLeaderboardDetails
--DROP TABLE IF EXISTS #tblSearchUserIds
DECLARE @userId AS INT = NULL;
    SET @userId = @adminUserId;
    DECLARE @columnEncryptionEnabled AS BIT = NULL;
    SET @columnEncryptionEnabled = (SELECT CAST (JSON_VALUE(Setting_Value, '$.piiDataEncyrpted') AS BIT)
                                    FROM   Application_Settings
                                    WHERE  Setting_Id = 41);
    CREATE TABLE #tblLeaderboardDetails (
        userId    INT            ,
        userRank  INT            ,
        userScore DECIMAL (18, 2)
    );
    CREATE TABLE #tblFilterUserIds (
        User_Id INT
    );
    CREATE TABLE #tblSkillIds (
        Skill_Id INT
    );
    CREATE TABLE #tblSearchUserIds (
        User_Id INT
    );
    DECLARE @filterApplied AS BIT = NULL;
    DECLARE @QUERY AS VARCHAR (MAX) = NULL;
    DECLARE @UDFColumnName AS VARCHAR (MAX) = NULL;
    IF @skillIds IS NOT NULL
        BEGIN
            INSERT INTO #tblSkillIds
            SELECT [value]
            FROM   OPENJSON (@skillIds);
        END
    IF @filterDataCriteria IS NOT NULL
       OR (@isAdmin = 1
           AND (SELECT COUNT(User_Id)
                FROM   GetAllowedUserIdsForAdminAccess(@adminUserId)) > 0)
        BEGIN
            SET @adminUserId = (CASE WHEN ISNULL(@isAdmin, 0) = 1 THEN @adminUserId ELSE NULL END);
            INSERT INTO #tblFilterUserIds
            EXECUTE FilterUserIds @filterDataCriteria, NULL, NULL, NULL, NULL, @adminUserId, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL;
            SET @filterApplied = 1;
        END
    DECLARE @searchCriteriaAvailable AS BIT = NULL;
    IF @isAdmin = 1
       AND (@firstName IS NOT NULL
            OR @lastName IS NOT NULL
            OR @userName IS NOT NULL
            OR @email IS NOT NULL
            OR @userContexts IS NOT NULL
            OR @searchText IS NOT NULL
            OR @userStatus IS NOT NULL)
        BEGIN
            SET @searchCriteriaAvailable = 1;
            IF @columnEncryptionEnabled = 1
                BEGIN
                    INSERT INTO #tblSearchUserIds
                    EXECUTE FilterUserIdsForEncryptedDB NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, @userNameEncrypted, @emailEncrypted, @userContexts, @userStatus, NULL, NULL, @searchTextEncrypted, NULL;
                END
            ELSE
                BEGIN
                    INSERT INTO #tblSearchUserIds
                    EXECUTE FilterUserIds NULL, NULL, NULL, NULL, NULL, NULL, @firstName, @lastName, @userName, @email, @userContexts, @userStatus, NULL, NULL, @searchText, NULL;
                END
        END
    IF @fromYear IS NULL
       AND @skillIds IS NULL
       AND @fromDate IS NULL
        BEGIN
            INSERT INTO #tblLeaderboardDetails
            SELECT   Leaderboard.User_Id AS userId,
                     DENSE_RANK() OVER (ORDER BY MAX(Score) DESC) AS userRank,
                     MAX(Score) AS userScore
            FROM     Leaderboard
                     INNER JOIN
                     Users
                     ON Leaderboard.User_Id = Users.User_Id
            WHERE    Is_Opted_Out = 0
                     AND User_Status <> 2
                     AND User_Status <> 4
                     AND (@filterApplied IS NULL
                          OR Leaderboard.User_Id IN (SELECT User_Id
                                                     FROM   #tblFilterUserIds))
            GROUP BY Leaderboard.User_Id;
        END
    ELSE
        IF @fromDate IS NOT NULL
           AND @skillIds IS NULL
            BEGIN
                INSERT INTO #tblLeaderboardDetails
                SELECT   Leaderboard_Log.User_Id AS userId,
                         DENSE_RANK() OVER (ORDER BY SUM(Points_Earned) DESC) AS userRank,
                         SUM(Points_Earned) AS userScore
                FROM     Leaderboard_Log
                         INNER JOIN
                         Leaderboard
                         ON Leaderboard_Log.User_Id = Leaderboard.User_Id
                         INNER JOIN
                         Users
                         ON Leaderboard_Log.User_Id = Users.User_Id
                WHERE    Is_Opted_Out = 0
                         AND User_Status <> 2
                         AND User_Status <> 4
                         AND Event_Date >= @fromDate
                         AND Event_Date <= @toDate
                         AND (@filterApplied IS NULL
                              OR Leaderboard_Log.User_Id IN (SELECT User_Id
                                                             FROM   #tblFilterUserIds))
                GROUP BY Leaderboard_Log.User_Id;
            END
        ELSE
            IF @fromDate IS NOT NULL
               AND @skillIds IS NOT NULL
                BEGIN
                    INSERT INTO #tblLeaderboardDetails
                    SELECT   Leaderboard_Log.User_Id AS userId,
                             DENSE_RANK() OVER (ORDER BY SUM(Points_Earned) DESC) AS userRank,
                             SUM(Points_Earned) AS userScore
                    FROM     Leaderboard_Log
                             INNER JOIN
                             Leaderboard
                             ON Leaderboard_Log.User_Id = Leaderboard.User_Id
                             INNER JOIN
                             Users
                             ON Leaderboard_Log.User_Id = Users.User_Id
                             INNER JOIN
                             #tblSkillIds
                             ON Leaderboard_Log.Skill_Id = #tblSkillIds.Skill_Id
                    WHERE    Is_Opted_Out = 0
                             AND User_Status <> 2
                             AND User_Status <> 4
                             AND Event_Date >= @fromDate
                             AND Event_Date <= @toDate
                             AND (@filterApplied IS NULL
                                  OR Leaderboard_Log.User_Id IN (SELECT User_Id
                                                                 FROM   #tblFilterUserIds))
                    GROUP BY Leaderboard_Log.User_Id;
                END
            ELSE
                IF @skillIds IS NULL
                    BEGIN
                        INSERT INTO #tblLeaderboardDetails
                        SELECT   Leaderboard_Monthly_Summary.User_Id AS userId,
                                 DENSE_RANK() OVER (ORDER BY SUM(Points_Earned) DESC) AS userRank,
                                 SUM(Points_Earned) AS userScore
                        FROM     Leaderboard_Monthly_Summary
                                 INNER JOIN
                                 Leaderboard
                                 ON Leaderboard_Monthly_Summary.User_Id = Leaderboard.User_Id
                                 INNER JOIN
                                 Users
                                 ON Leaderboard_Monthly_Summary.User_Id = Users.User_Id
                        WHERE    Is_Opted_Out = 0
                                 AND User_Status <> 2
                                 AND User_Status <> 4
                                 AND (@filterApplied IS NULL
                                      OR Leaderboard_Monthly_Summary.User_Id IN (SELECT User_Id
                                                                                 FROM   #tblFilterUserIds))
                                 AND (@fromYear IS NULL
                                      OR (CAST (Leaderboard_Monthly_Summary.Year AS VARCHAR (5)) + CASE WHEN LEN(Month) = 1 THEN '0' + CAST (Month AS VARCHAR (5)) ELSE CAST (Month AS VARCHAR (5)) END >= CAST (@fromYear AS VARCHAR (5)) + CASE WHEN LEN(@fromMonth) = 1 THEN '0' + CAST (@fromMonth AS VARCHAR (5)) ELSE CAST (@fromMonth AS VARCHAR (5)) END
                                          AND CAST (Leaderboard_Monthly_Summary.Year AS VARCHAR (5)) + CASE WHEN LEN(Month) = 1 THEN '0' + CAST (Month AS VARCHAR (5)) ELSE CAST (Month AS VARCHAR (5)) END <= CAST (@toYear AS VARCHAR (5)) + CASE WHEN LEN(@toMonth) = 1 THEN '0' + CAST (@toMonth AS VARCHAR (5)) ELSE CAST (@toMonth AS VARCHAR (5)) END))
                        GROUP BY Leaderboard_Monthly_Summary.User_Id;
                    END
                ELSE
                    BEGIN
                        INSERT INTO #tblLeaderboardDetails
                        SELECT   Leaderboard_Monthly_Summary.User_Id AS userId,
                                 DENSE_RANK() OVER (ORDER BY SUM(pointsEarned) DESC) AS userRank,
                                 SUM(pointsEarned) AS userScore
                        FROM     Leaderboard_Monthly_Summary
                                 INNER JOIN
                                 Leaderboard
                                 ON Leaderboard_Monthly_Summary.User_Id = Leaderboard.User_Id
                                 INNER JOIN
                                 Users
                                 ON Leaderboard_Monthly_Summary.User_Id = Users.User_Id CROSS APPLY (SELECT SUM(pointsEarned) AS pointsEarned
                                                                                                     FROM   OPENJSON (Skill_Aggregates) WITH (skillId INT '$.skillId', pointsEarned DECIMAL (18, 2) '$.pointsEarned') AS skillAggregates
                                                                                                            INNER JOIN
                                                                                                            #tblSkillIds
                                                                                                            ON skillAggregates.skillId = #tblSkillIds.Skill_Id) AS skillPoints
                        WHERE    Is_Opted_Out = 0
                                 AND User_Status <> 2
                                 AND User_Status <> 4
                                 AND (@filterApplied IS NULL
                                      OR Leaderboard_Monthly_Summary.User_Id IN (SELECT User_Id
                                                                                 FROM   #tblFilterUserIds))
                                 AND (@fromYear IS NULL
                                      OR (CAST (Leaderboard_Monthly_Summary.Year AS VARCHAR (5)) + CASE WHEN LEN(Month) = 1 THEN '0' + CAST (Month AS VARCHAR (5)) ELSE CAST (Month AS VARCHAR (5)) END >= CAST (@fromYear AS VARCHAR (5)) + CASE WHEN LEN(@fromMonth) = 1 THEN '0' + CAST (@fromMonth AS VARCHAR (5)) ELSE CAST (@fromMonth AS VARCHAR (5)) END
                                          AND CAST (Leaderboard_Monthly_Summary.Year AS VARCHAR (5)) + CASE WHEN LEN(Month) = 1 THEN '0' + CAST (Month AS VARCHAR (5)) ELSE CAST (Month AS VARCHAR (5)) END <= CAST (@toYear AS VARCHAR (5)) + CASE WHEN LEN(@toMonth) = 1 THEN '0' + CAST (@toMonth AS VARCHAR (5)) ELSE CAST (@toMonth AS VARCHAR (5)) END))
                                 AND (@skillIds IS NULL
                                      OR EXISTS (SELECT skillId
                                                 FROM   OPENJSON (Skill_Aggregates) WITH (skillId INT '$.skillId', pointsEarned DECIMAL (18, 2) '$.pointsEarned') AS skillAggregates
                                                        INNER JOIN
                                                        #tblSkillIds
                                                        ON skillAggregates.skillId = #tblSkillIds.Skill_Id))
                        GROUP BY Leaderboard_Monthly_Summary.User_Id;
                    END
    SELECT   TOP 1 Year AS minYear,
                   Month AS minMonth
    FROM     Leaderboard_Monthly_Summary
    ORDER BY Year, Month ASC;
    SELECT COUNT(1) AS totalCount
    FROM   #tblLeaderboardDetails;
    DECLARE @QRY AS VARCHAR (MAX) = NULL;
    IF (ISNULL(@retriveAllRecords, 0) = 1)
        BEGIN
            SELECT   userRank,
                     userId,
                     userScore,
                     Display_Name AS userFullName,
                     Profile_Pic AS userImage
            FROM     #tblLeaderboardDetails
                     INNER JOIN
                     Users
                     ON #tblLeaderboardDetails.userId = Users.User_Id
            ORDER BY userRank;
        END
    ELSE
        BEGIN
            SET @QRY = N'select 
			userRank,
			userId,
			userScore,
			Display_Name as userFullName,
			Profile_Pic as userImage
		from
		#tblLeaderboardDetails
		inner join Users on #tblLeaderboardDetails.userId = Users.User_Id
		WHERE Users.User_Id =' + CAST (ISNULL(@userId, 0) AS NVARCHAR (MAX));
            EXECUTE (@QRY);
            SET @QRY = N'
		select
		TOP ' + CAST (ISNULL(@fetchCount, 20) AS NVARCHAR (20)) + '  
		userRank,
		userId,
		userScore,
		Display_Name as userFullName,
		Profile_Pic as userImage
	from
	#tblLeaderboardDetails
	inner join Users on #tblLeaderboardDetails.userId = Users.User_Id
	order by userRank
	';
            EXECUTE (@QRY);
        END
    IF ISNULL(@isAdmin, 0) = 1
        BEGIN
            SELECT @UDFColumnName = ISNULL(@UDFColumnName + ',', '') + columnName
            FROM   (SELECT Field_Id,
                           CASE WHEN Field_Type = 'String' THEN 'Field_Value_' + CAST (Field_ID AS VARCHAR (10)) ELSE 'List_Item_Value_' + CAST (Field_ID AS VARCHAR (10)) END + ' as [' + IIF (ISNULL(@isReport, 0) = 0, REPLACE(Field_Name, ' ', '_'), Field_Name) + ']' AS columnName
                    FROM   Organisation_Meta_Data_Definitions) AS columnNames;
            DECLARE @aliasUserName AS VARCHAR (30) = IIF (ISNULL(@isReport, 0) = 0, 'UserName', '[User Id]');
            DECLARE @aliasUserDisplayName AS VARCHAR (30) = IIF (ISNULL(@isReport, 0) = 0, 'UserFullName', '[User Name]');
            DECLARE @aliasUserStatus AS VARCHAR (30) = IIF (ISNULL(@isReport, 0) = 0, 'UserStatus', '[User Status]');
            DECLARE @aliasUserRank AS VARCHAR (30) = IIF (ISNULL(@isReport, 0) = 0, 'UserRank', '[User Rank]');
            DECLARE @aliasUserScore AS VARCHAR (30) = IIF (ISNULL(@isReport, 0) = 0, 'UserScore', '[User Score]');
            SET @Query = N'
				select 
				' + IIF (ISNULL(@isReport, 0) = 0, 'UserId,', '') + '
				User_Name as ' + @aliasUserName + ',
				Display_Name as ' + @aliasUserDisplayName + ',
				Email,
				UserRank ' + @aliasUserRank + ',			
				UserScore ' + @aliasUserScore + ',
				case when User_Status = 1 then ''Active'' when User_Status = 2 then ''Inactive'' when User_Status = 3 then ''Locked'' when User_Status = 4 then ''Guest'' else ''Active'' end as ' + @aliasUserStatus + ',				
				' + @UDFColumnName + '
				from
				#tblLeaderboardDetails
				inner join Users on #tblLeaderboardDetails.userId = Users.User_Id
				' + IIF (@searchCriteriaAvailable = 1, 'inner join #tblSearchUserIds on Users.User_Id = #tblSearchUserIds.User_Id', ' ') + '
				left join UDF_Summary on Users.User_Id = UDF_Summary.User_Id
				order by ' + ISNULL(@orderBy, 'userRank') + ' ' + ISNULL(@orderByType, 'asc') + '
				OFFSET ' + ISNULL(CAST (@offset AS VARCHAR (20)), '0') + ' ROWS 
				FETCH NEXT ' + ISNULL(CAST (@fetchCount AS VARCHAR (20)), '2000000000') + ' ROWS ONLY
				';
            EXECUTE (@QUERY);
            SET @Query = N'
				select 
				COUNT(1) as searchCount
				from
				#tblLeaderboardDetails
				inner join Users on #tblLeaderboardDetails.userId = Users.User_Id
				' + IIF (@searchCriteriaAvailable = 1, 'inner join #tblSearchUserIds on Users.User_Id = #tblSearchUserIds.User_Id', ' ') + '
				left join UDF_Summary on Users.User_Id = UDF_Summary.User_Id
				';
            EXECUTE (@QUERY);
        END

END

GO


---- End of Script 50


CREATE OR ALTER PROCEDURE [dbo].[GetLearnerAnalytics]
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
	@adminUserId INT,
	@fetchTotalUserCount BIT,
	@moduleType INT,
	@partnerId INT,
	@timezoneOffsetInMins INT,
	@firstName NVARCHAR(100),
	@lastName NVARCHAR(100),
	@userName NVARCHAR(150),
	@email NVARCHAR(150),
	@userContexts NVARCHAR(50),
	@userStatus INT,
	@isComplete INT,
	@inProgress INT,
	@notStarted INT,
	@fetchCompletionDetails BIT,
	@fetchSkillCount BIT,
	@orderBy NVARCHAR(50),
	@orderByType NVARCHAR(50),
	@fetchAssesmentResult BIT,
	@fetchParticipationDetails BIT,
	@isReport BIT,
	@fromTimePeriod DATETIME,
	@toTimePeriod DATETIME,
	@journeyId INT = null,
	@includeInActiveUsers BIT,
	@searchText NVARCHAR(150),
	@journeyIds VARCHAR(MAX) = null,
    @includeJourneyNotStartedUsers bit = 0,
	@includeStartAndEndDateForJourney bit = 0,
	@details BIT,
	@userIds NVARCHAR(MAX) = null,
	@datePeriodType INT = null,
	@searchStringForEncryption NVARCHAR (150)=null,
	@userNameForEncryption NVARCHAR (150)=null,
	@emailForEncryption NVARCHAR (150)=null
AS

BEGIN

-- DROP TABLE IF EXISTS #tblUserSkillDetails
-- DROP TABLE IF EXISTS #tblUserManagerDetails
-- DROP TABLE IF EXISTS #tblEligibleUserIds
-- DROP TABLE IF EXISTS #tblFilteredUserIds
-- DROP TABLE IF EXISTS #tblFilteredModuleIds
-- DROP TABLE IF EXISTS #tblActivityScoresView
-- DROP TABLE IF EXISTS #tblModuleAudienceDetailsByUserId
-- DROP TABLE IF EXISTS #tblModuleParticipationCount
-- DROP TABLE IF EXISTS #tblModuleAssesmentCount
-- DROP TABLE IF EXISTS #tblModuleAssesmentDetail
-- DROP TABLE IF EXISTS #tblModuleAssesmentResult
-- DROP TABLE IF EXISTS #tblUserAssesmentCount
-- DROP TABLE IF EXISTS #tblPaginatedUserIds

DECLARE @Query AS NVARCHAR(MAX)
DECLARE @ModuleAudienceDetailsByUserIdQuery NVARCHAR(MAX)
DECLARE @UserSkillDetailsQuery NVARCHAR(MAX)
DECLARE @ModuleParticipationCountQuery NVARCHAR(MAX)
DECLARE @ModuleUserAssesmentCountQuery NVARCHAR(MAX)
DECLARE @ModuleAssesmentDetailQuery NVARCHAR(MAX)
DECLARE @ModuleAssesmentResultQuery NVARCHAR(MAX)
DECLARE @offSetQuery NVARCHAR(MAX)

DECLARE @UdfSummaryColumnName AS NVARCHAR(MAX)

DECLARE @ManagerHeaderColumnName AS NVARCHAR(MAX)
DECLARE @ManagerHeaderColumnUserName AS NVARCHAR(MAX)
DECLARE @ManagerColumnName AS NVARCHAR(MAX)
DECLARE @ManagerColumnUserName AS NVARCHAR(MAX)
DECLARE @ManagerTableColumns AS NVARCHAR(MAX)

DECLARE @ModuleAttributeNames NVARCHAR(MAX)
DECLARE @ModuleAttributeAggregateColumns NVARCHAR(MAX)
DECLARE @ModuleAttributeSubQueries NVARCHAR(MAX)
DECLARE @ModuleAttributTableColumns NVARCHAR(MAX)

declare @moduleAudienceFilter NVARCHAR(MAX)
DECLARE @journeyTypeQuery NVARCHAR(MAX)
DECLARE @journeyFilter NVARCHAR(MAX)
DECLARE @applyDateFilterOn NVARCHAR(MAX) 
SET @applyDateFilterOn = ''

SET @timezoneOffsetInMins = @timezoneOffsetInMins * -1
DECLARE @ColumnEncrytpionEnabled BIT
SET @ColumnEncrytpionEnabled = (SELECT JSON_VALUE(Setting_Value,'$.piiDataEncyrpted') From Application_Settings Where Setting_Id = 41)

IF @fetchUdfDetails = 1
BEGIN
	SELECT @UdfSummaryColumnName = ISNULL(@UdfSummaryColumnName + ',','') 
		   + columnName
	FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' + IIF(ISNULL(@isReport,0) = 0, REPLACE(Field_Name,' ','_'),Field_Name) + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames

END

IF @fetchManagerDetails = 1
BEGIN
	SELECT @ManagerHeaderColumnName = ISNULL(@ManagerHeaderColumnName + ',', '') + managerHeaderColumnName
            FROM   (SELECT '(select Display_Name from Users where User_Id = #tblUserManagerDetails.[' + Manager_Type_Name + ' User Id]) as [' + Manager_Type_Name + ']' AS managerHeaderColumnName
                    FROM   Manager_Type_Definitions) AS columnNames;

    SELECT @ManagerHeaderColumnUserName = ISNULL(@ManagerHeaderColumnUserName + ',', '') + managerColumnUserName
            FROM   (SELECT '(select User_Name from Users where User_Id = #tblUserManagerDetails.[' + Manager_Type_Name + ' User Id]) as [' + Manager_Type_Name + ' User Id]' AS managerColumnUserName
                    FROM   Manager_Type_Definitions) AS columnNames;

	SELECT @ManagerColumnName= ISNULL(@ManagerColumnName + ',','') 
		   + QUOTENAME(Manager_Type_Name)
	FROM (SELECT 
	DISTINCT Manager_Type_Name as Manager_Type_Name,Manager_Type_Id FROM Manager_Type_Definitions) AS columnNames;

	SELECT @ManagerColumnUserName= ISNULL(@ManagerColumnUserName + ',','') 
		   + QUOTENAME(Manager_Type_Name)
	FROM (SELECT 
	DISTINCT CONCAT(Manager_Type_Name,' ','User Id') as Manager_Type_Name,Manager_Type_Id FROM Manager_Type_Definitions) AS columnUserIds;

	SELECT @ManagerTableColumns= ISNULL(@ManagerTableColumns + ',','') 
		   + columnName 
	FROM (SELECT DISTINCT QUOTENAME(Manager_Type_Name) + ' VARCHAR(1000)' as columnName,
	Manager_Type_Id FROM Manager_Type_Definitions)
	AS columnNames

	SELECT @ManagerTableColumns= ISNULL(@ManagerTableColumns + ',','') 
		   + columnUserId 
	FROM (SELECT QUOTENAME(Manager_Type_Name + ' User Id') + ' VARCHAR(1000)' as columnUserId
	FROM Manager_Type_Definitions)
	AS columnUserIds
END

IF @isReport = 1
BEGIN

	SELECT @ModuleAttributeNames= ISNULL(@ModuleAttributeNames + ',','') 
			   + QUOTENAME(Attribute_Name)
	FROM 
	(
		SELECT DISTINCT Attribute_Name,Attribute_Id FROM Module_Attribute_Definitions 
		WHERE 
		Attribute_MetaData is not null 
		and Attribute_MetaData <> '' 
		and ISJSON(Attribute_MetaData) > 0
		and cast(JSON_VALUE(Attribute_MetaData,'$.includeInAnalytics') as BIT) = 1
	) AS columnNames;


	SELECT @ModuleAttributeAggregateColumns= ISNULL(@ModuleAttributeAggregateColumns + ',','') 
			   + colName
	FROM 
	(
		SELECT DISTINCT CONCAT('SUM(attributeValue',Attribute_Id,')') as colName,Attribute_Id FROM Module_Attribute_Definitions 
		WHERE 
		Attribute_MetaData is not null 
		and Attribute_MetaData <> '' 
		and ISJSON(Attribute_MetaData) > 0
		and cast(JSON_VALUE(Attribute_MetaData,'$.includeInAnalytics') as BIT) = 1
	) AS columnNames;

	SELECT @ModuleAttributeSubQueries= ISNULL(@ModuleAttributeSubQueries + ',','') 
			   + colName
	FROM 
	(
		SELECT DISTINCT
		'
			(
				select TOP 1 TRY_PARSE(Attribute_Value as DECIMAL(18,2)) from Module_Attribute_Values where 
				Module_Id = Module_Audiences_Copy.Module_ID
				and Attribute_Id = ' + cast(Attribute_Id as varchar(10)) + '
			) as attributeValue' + cast(Attribute_Id as varchar(10))
		as colName,Attribute_Id FROM Module_Attribute_Definitions 
		WHERE 
		Attribute_MetaData is not null 
		and Attribute_MetaData <> '' 
		and ISJSON(Attribute_MetaData) > 0
		and cast(JSON_VALUE(Attribute_MetaData,'$.includeInAnalytics') as BIT) = 1
	) AS columnNames;

	SELECT @ModuleAttributTableColumns= ISNULL(@ModuleAttributTableColumns + ',','') 
			+ columnName 
	FROM 
	(
		SELECT DISTINCT QUOTENAME(Attribute_Name) + ' DECIMAL(18,2)' as columnName,Attribute_Id FROM Module_Attribute_Definitions
		WHERE 
		Attribute_MetaData is not null 
		and Attribute_MetaData <> '' 
		and ISJSON(Attribute_MetaData) > 0
		and cast(JSON_VALUE(Attribute_MetaData,'$.includeInAnalytics') as BIT) = 1
	)
	AS columnNames;

END

CREATE TABLE #tblUserSkillDetails
(
User_Id INT,
TotalCount INT,
SkillCount INT
)


CREATE TABLE #tblUserManagerDetails
(
User_Id INT
)

CREATE TABLE #tblEligibleUserIds
(
User_Id INT
)
CREATE CLUSTERED INDEX clIndx_tblEligibleUserIds ON #tblEligibleUserIds (User_Id);

CREATE TABLE #tblFilteredUserIds
(
User_Id INT
)
CREATE CLUSTERED INDEX clIndx_tblFilteredUserIds ON #tblFilteredUserIds (User_Id);


CREATE TABLE #tblFilteredModuleIds
(
Module_Id INT
)

CREATE TABLE #tblActivityScoresView
(
ActivityId INT,
UserId INT,
UserScorePercentage DECIMAL(5,2),
Result NVARCHAR(10)
)

CREATE CLUSTERED INDEX clIndx_#tblActivityScoresView ON #tblActivityScoresView (ActivityId,UserId)

CREATE TABLE #tblModuleAudienceDetailsByUserId
(
User_Id INT,
TotalCount INT,
ModuleCount INT,
CompletionCount INT,
AvgCompletionPercentage DECIMAL(18,2),
CompletionRatio  DECIMAL(18,2),
)

CREATE TABLE #tblModuleAssesmentCount
(
Module_Id INT,
AssesmentCount INT
)

CREATE TABLE #tblUserAssesmentCount
(
User_Id INT,
TotalCount INT,
AssesmentCount INT
)

CREATE TABLE #tblModuleParticipationCount
(
User_Id INT,
TotalCount INT,
ParticipationCount INT
)

CREATE TABLE #tblModuleAssesmentDetail
(
User_Id INT,
TotalCount INT,
PassCount INT,
AverageScore DECIMAL(18,2)
)

CREATE TABLE #tblModuleAssesmentResult
(
User_Id INT,
TotalCount INT,
AssesmentResult NVARCHAR(MAX)
)

CREATE TABLE #tblPaginatedUserIds
(
	User_Id INT,
	TotalCount INT
)

CREATE TABLE #tblModuleAttributes
(
User_Id INT
)


IF(ISNULL(@ColumnEncrytpionEnabled,0) = 1)
BEGIN
	insert into #tblFilteredUserIds
	exec FilterUserIdsForEncryptedDB @udfFilterJson,@managerId,@managerTypeId,@fetchNestedReportees,@userId,@adminUserId,@firstName,@lastName,@userNameForEncryption,@emailForEncryption,@userContexts,@userStatus,@journeyId,@includeInActiveUsers,@searchStringForEncryption,@journeyIds,null,@userIds
END
ELSE
BEGIN
	insert into #tblFilteredUserIds
	exec FilterUserIds @udfFilterJson,@managerId,@managerTypeId,@fetchNestedReportees,@userId,@adminUserId,@firstName,@lastName,@userName,@email,@userContexts,@userStatus,@journeyId,@includeInActiveUsers,@searchText,@journeyIds,null,@userIds
END

IF @details = 0 and @journeyId is not null
BEGIN
	SET @journeyFilter = 
	case when @isComplete is not null then ' Where Is_Complete = 1'
		 when @inProgress is not null then ' Where Learning_Items_Completed != 0 and Learning_Items_Count > Learning_Items_Completed'
		 when @notStarted is not null then ' Where Learning_Items_Completed = 0'
	else ''
		END

	SET @Query = N'select #tblFilteredUserIds.User_Id as userId from #tblFilteredUserIds 
	inner join Journey_User_Summary on #tblFilteredUserIds.User_Id = Journey_User_Summary.User_Id and Journey_User_Summary.Journey_Id = ' + cast(@journeyId as nvarchar(30))
	+ @journeyFilter
	EXEC(@Query)
END
ELSE
BEGIN

insert into #tblFilteredModuleIds
exec FilterModuleIds @programId,@skillId,@moduleId,@moduleType,@partnerId,@moduleIds,@journeyId,@journeyIds


IF @ManagerColumnName IS NOT NULL
BEGIN

	SET @Query = 'ALTER TABLE #tblUserManagerDetails ADD ' + @ManagerTableColumns
	EXEC(@Query)

	SET @Query =
		N'
			 insert into #tblUserManagerDetails
			Select p1.User_Id, ' + @managerColumnName + ',' + @managerColumnUserName + ' from
			(select * from
			(
				select 
				Users.User_Id,
				Manager_Type_Name as Manager_Type_Name,     
				User_Managers.Manager_Id as Manager_Id
				from Users
				left join User_Managers on Users.User_Id = User_Managers.User_Id
				left join Manager_Type_Definitions on User_Managers.Manager_Type_Id = Manager_Type_Definitions.Manager_Type_Id
			) as sourcetable
			PIVOT 
			(
				MAX(Manager_Id) FOR Manager_Type_Name in (' + @managerColumnName + ')
			) as PivotTable) as p1
			JOIN
			(select * from
			(
				select 
				Users.User_Id,
				case when Manager_Type_Name is not null then CONCAT(Manager_Type_Name,'' '',''User Id'')  else null end as Manager_Type_User_Id,
				User_Managers.Manager_Id as Manager_User_Id
				from Users
				left join User_Managers on Users.User_Id = User_Managers.User_Id
				left join Manager_Type_Definitions on User_Managers.Manager_Type_Id = Manager_Type_Definitions.Manager_Type_Id
			) as sourcetable
			PIVOT 
			(
				MAX(Manager_User_Id) FOR Manager_Type_User_Id in (' + @managerColumnUserName + ')
			) as PivotTable) as p2
			ON p1.User_Id = p2.User_Id
		'
	EXEC(@Query)
END

IF ISNULL(@datePeriodType, 0) = 1
BEGIN
	SET @applyDateFilterOn = 'Completed_On'
END
ELSE IF ISNULL(@datePeriodType, 0) = 2
BEGIN
	SET @applyDateFilterOn = 'Last_Accessed_On'
END
ELSE IF ISNULL(@datePeriodType, 0) = 3
BEGIN
	SET @applyDateFilterOn = 'Published_On'
END

SET @moduleAudienceFilter =
case when ((@isComplete is not null or @inProgress is not null or @notStarted is not null) and @journeyId is null) or @moduleFromDate is not null or @moduleToDate is not null or @fromTimePeriod is not null or @toTimePeriod is not null then
TRIM
('and ' FROM
	' where '
	+ IIF(@isComplete is not null and @journeyId is null, '(Is_Complete = 1 and Completion_Percentage > 0) and','') 
	+ IIF(@inProgress is not null and @journeyId is null, '(Is_Complete = 0 and Completion_Percentage > 0 and  Completion_Percentage < 100) and','') 
	+ IIF(@notStarted is not null and @journeyId is null, '(Is_Complete = 0 and Completion_Percentage = 0) and','')
	+ IIF(@moduleFromDate is not null, 'Published_On >= ''' + cast(@moduleFromDate as varchar(100)) + ''' and ','')
	+ IIF(@moduleToDate is not null, 'Published_On <= ''' + cast(@moduleToDate as varchar(100)) + ''' and ','')
	+ IIF(@fromTimePeriod is not null and @toTimePeriod is not null and isnull(@datePeriodType, 0) = 0, '
	(
		(Published_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' and Published_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
		or 
		(Completed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' and Completed_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
		or 
		(Latest_Activity_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' and Latest_Activity_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
	) 
	and ','')
	+ IIF(@fromTimePeriod is not null and @toTimePeriod is null and isnull(@datePeriodType, 0) = 0, '
	(
		Published_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
		or 
		Completed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' 
		or 
		Latest_Activity_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
	) 
	and ','')
	+ IIF(@toTimePeriod is not null and @fromTimePeriod is null and isnull(@datePeriodType, 0) = 0, '
	(
		Published_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
		or 
		Completed_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
		or 
		Latest_Activity_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
	) and ','')
	+ IIF(@fromTimePeriod is not null and @toTimePeriod is not null and isnull(@datePeriodType, 0) != 0, '
	(
		( ' + @applyDateFilterOn + ' >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' and ' + @applyDateFilterOn + ' <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
	) 
	and ','')
	+ IIF(@fromTimePeriod is not null and @toTimePeriod is null and isnull(@datePeriodType, 0) != 0, '
	(
		' + @applyDateFilterOn + ' >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
	) 
	and ','')
	+ IIF(@toTimePeriod is not null and @fromTimePeriod is null and isnull(@datePeriodType, 0) != 0, '
	(
		' + @applyDateFilterOn + ' <= ''' + cast(@toTimePeriod as varchar(100)) + '''
	) and ','')
)
else
''
end

SET @ModuleAudienceDetailsByUserIdQuery = N'
select
Module_Audiences_Copy.User_Id,'
+ IIF(@fetchTotalUserCount = 1 , 'COUNT(1) OVER() as TotalCount,','null as TotalCount,') + '
COUNT(DISTINCT Module_Audiences_Copy.Module_Id) as ModuleCount'
+
case when @fetchCompletionDetails = 1 then
',
COUNT
(
	DISTINCT
	(
		case when Is_Complete = 1 then Module_Audiences_Copy.Module_Id else null end
	)
) as CompletionCount,
AVG(Completion_Percentage) as AvgCompletionPercentage,
AVG(case when Is_Complete = 1 then Completion_Percentage else 0 end) as CompletionRatio
'
else
',null,null,null'
end
+
' from
Module_Audiences_Copy
inner join #tblPaginatedUserIds on Module_Audiences_Copy.User_Id = #tblPaginatedUserIds.User_Id
inner join #tblFilteredModuleIds on  Module_Audiences_Copy.Module_Id = #tblFilteredModuleIds.Module_Id 
' 
+ 
case when @fromTimePeriod is not null or @toTimePeriod is not null then
'OUTER APPLY
(
	select
	MAX(Start_Time) as Latest_Activity_On
	from Module_Activities_Mapping
	INNER JOIN Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id and Module_Audiences_Copy.User_Id = Learner_Activity_Analytics.User_ID
	where Module_Id = Module_Audiences_Copy.Module_Id
) learnerActivityAnalytics 
'
else
''
end

+ @moduleAudienceFilter 
+ ' 
group by Module_Audiences_Copy.User_Id
'

SET @UserSkillDetailsQuery = N'
select 
Module_Audiences_Copy.User_Id,'
+ IIF(@fetchTotalUserCount = 1 , 'COUNT(1) OVER() as TotalCount,','null as TotalCount,') + '
COUNT(DISTINCT Skill_Users_Mapping.Skill_Id) as SkillCount 
from 
Module_Audiences_Copy
inner join #tblPaginatedUserIds on Module_Audiences_Copy.User_Id = #tblPaginatedUserIds.User_Id
inner join #tblFilteredModuleIds on  Module_Audiences_Copy.Module_Id = #tblFilteredModuleIds.Module_Id 
inner join Modules on Module_Audiences_Copy.Module_Id = Modules.Module_Id
left join Skill_Users_Mapping  on Modules.Skill_Id = Skill_Users_Mapping.Skill_Id and Module_Audiences_Copy.User_Id = Skill_Users_Mapping .User_Id 
' 
+ 
case when @fromTimePeriod is not null or @toTimePeriod is not null then
'OUTER APPLY
(
	select
	MAX(Start_Time) as Latest_Activity_On
	from Module_Activities_Mapping
	INNER JOIN Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id and Module_Audiences_Copy.User_Id = Learner_Activity_Analytics.User_ID
	where Module_Id = Module_Audiences_Copy.Module_Id
) learnerActivityAnalytics 
'
else
''
end

+ @moduleAudienceFilter 
+ '
group by Module_Audiences_Copy.User_Id
'

SET @ModuleParticipationCountQuery  = N'
select 
Module_Audiences_Copy.User_Id,'
+ IIF(@fetchTotalUserCount = 1 , 'COUNT(1) OVER() as TotalCount,','null as TotalCount,') + '
COUNT
(
	DISTINCT
	(
		case 
			when Module_Type = 1 and isParticipated = 1 then Module_Audiences_Copy.Module_Id
			when  Modules.Module_Type IN (2,3) and Module_Audiences_Copy.Completion_Percentage > 0 then Module_Audiences_Copy.Module_Id
			when Modules.Module_Type = 4 and Module_Audiences_Copy.Is_Complete = 1 then Module_Audiences_Copy.Module_Id
			else null
		end
	)
) as ParticipationCount
from Module_Audiences_Copy
INNER JOIN #tblPaginatedUserIds on Module_Audiences_Copy.User_Id = #tblPaginatedUserIds.User_Id
INNER JOIN #tblFilteredModuleIds on  Module_Audiences_Copy.Module_Id = #tblFilteredModuleIds.Module_Id
INNER JOIN Modules on Module_Audiences_Copy.Module_Id = Modules.Module_Id
LEFT JOIN Module_Activities_Mapping on Module_Audiences_Copy.Module_Id = Module_Activities_Mapping.Module_Id
OUTER APPLY ( select TOP 1 cast(1 as bit) as isParticipated from Learner_Activity_Analytics where Activity_ID = Module_Activities_Mapping.Activity_ID and User_Id = Module_Audiences_Copy.User_ID) la 
' 
+ 
case when @fromTimePeriod is not null or @toTimePeriod is not null then
'OUTER APPLY
(
	select
	MAX(Start_Time) as Latest_Activity_On
	from Module_Activities_Mapping
	INNER JOIN Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id and Module_Audiences_Copy.User_Id = Learner_Activity_Analytics.User_ID
	where Module_Id = Module_Audiences_Copy.Module_Id
) learnerActivityAnalytics 
'
else
''
end

+ @moduleAudienceFilter 
+ '
group by Module_Audiences_Copy.User_Id
'

SET @ModuleUserAssesmentCountQuery  = N'
select 
Module_Audiences_Copy.User_Id,'
+ IIF(@fetchTotalUserCount = 1 , 'COUNT(1) OVER() as TotalCount,','null as TotalCount,') + '
SUM(AssesmentCount) as AssesmentCount
from Module_Audiences_Copy
INNER JOIN #tblPaginatedUserIds on Module_Audiences_Copy.User_Id = #tblPaginatedUserIds.User_Id
INNER JOIN #tblFilteredModuleIds on  Module_Audiences_Copy.Module_Id = #tblFilteredModuleIds.Module_Id
INNER JOIN Modules on Module_Audiences_Copy.Module_Id = Modules.Module_Id
LEFT JOIN #tblModuleAssesmentCount on  Module_Audiences_Copy.Module_Id = #tblModuleAssesmentCount.Module_Id
' 
+ 
case when @fromTimePeriod is not null or @toTimePeriod is not null then
'OUTER APPLY
(
	select
	MAX(Start_Time) as Latest_Activity_On
	from Module_Activities_Mapping
	INNER JOIN Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id and Module_Audiences_Copy.User_Id = Learner_Activity_Analytics.User_ID
	where Module_Id = Module_Audiences_Copy.Module_Id
) learnerActivityAnalytics 
'
else
''
end

+ @moduleAudienceFilter 
+ '
group by Module_Audiences_Copy.User_Id
'


SET @ModuleAssesmentDetailQuery  = N'
select 
Module_Audiences_Copy.User_Id,'
+ IIF(@fetchTotalUserCount = 1 , 'COUNT(1) OVER() as TotalCount,','null as TotalCount,') + '
COUNT
(
	DISTINCT
	(
		case when #tblActivityScoresView.Result = ''Pass'' then Module_Activities_Mapping.Activity_Id else null end
	)
) as PassCount,
AVG(UserScorePercentage) as AverageScore
from  Module_Audiences_Copy
INNER JOIN #tblPaginatedUserIds on Module_Audiences_Copy.User_Id = #tblPaginatedUserIds.User_Id
INNER JOIN #tblFilteredModuleIds on  Module_Audiences_Copy.Module_Id = #tblFilteredModuleIds.Module_Id
LEFT JOIN Module_Activities_Mapping on Module_Audiences_Copy.Module_Id = Module_Activities_Mapping.Module_Id 
left join Activities on Module_Activities_Mapping.Activity_Id = Activities.Activity_Id
left join #tblActivityScoresView on Module_Activities_Mapping.Activity_Id = #tblActivityScoresView.ActivityId and Module_Audiences_Copy.User_Id = #tblActivityScoresView.UserId
' 
+ 
case when @fromTimePeriod is not null or @toTimePeriod is not null then
'OUTER APPLY
(
	select
	MAX(Start_Time) as Latest_Activity_On
	from Module_Activities_Mapping
	INNER JOIN Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id and Module_Audiences_Copy.User_Id = Learner_Activity_Analytics.User_ID
	where Module_Id = Module_Audiences_Copy.Module_Id
) learnerActivityAnalytics 
'
else
''
end

+ @moduleAudienceFilter 
+ '
group by Module_Audiences_Copy.User_Id
'

SET @ModuleAssesmentResultQuery  = N'
select 
Module_Audiences_Copy.User_Id,'
+ IIF(@fetchTotalUserCount = 1 , 'COUNT(1) OVER() as TotalCount,','null as TotalCount,') + '
case when COUNT(case when ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or  Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%'')) then Module_Activities_Mapping.Activity_Id else null end)  < 2 then
	MAX(Result)
else
	cast(COUNT(case when Result = ''Pass'' then 1 else null end) as varchar(5)) + '' Pass and '' + cast(COUNT(case when Result = ''Fail'' then 1 else null end) as varchar(5)) + '' Fail''
end as AssesmentResult
from Module_Audiences_Copy
INNER JOIN #tblPaginatedUserIds on Module_Audiences_Copy.User_Id = #tblPaginatedUserIds.User_Id
INNER JOIN #tblFilteredModuleIds on  Module_Audiences_Copy.Module_Id = #tblFilteredModuleIds.Module_Id
INNER JOIN Modules on Module_Audiences_Copy.Module_Id = Modules.Module_Id
LEFT JOIN Module_Activities_Mapping on Module_Audiences_Copy.Module_Id = Module_Activities_Mapping.Module_Id
left join Activities on Module_Activities_Mapping.Activity_Id = Activities.Activity_Id
left join #tblActivityScoresView on Module_Activities_Mapping.Activity_Id = #tblActivityScoresView.ActivityId and Module_Audiences_Copy.User_Id = #tblActivityScoresView.UserId 
' 
+ 
case when @fromTimePeriod is not null or @toTimePeriod is not null then
'OUTER APPLY
(
	select
	MAX(Start_Time) as Latest_Activity_On
	from Module_Activities_Mapping
	INNER JOIN Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id and Module_Audiences_Copy.User_Id = Learner_Activity_Analytics.User_ID
	where Module_Id = Module_Audiences_Copy.Module_Id
) learnerActivityAnalytics 
'
else
''
end

+ @moduleAudienceFilter 
+ '
group by Module_Audiences_Copy.User_Id
'

IF @fetchAssesmentDetail = 1 
BEGIN
	insert into #tblModuleAssesmentCount
	select 
	Modules.Module_Id,
	COUNT
	(
		DISTINCT
		(
			case when ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like '%thetrainingarcade.com%')) then Module_Activities_Mapping.Activity_Id else null end
		)
	) as AssesmentCount
	FROM Modules 
	INNER JOIN Module_Activities_Mapping ON Modules.Module_ID = Module_Activities_Mapping.Module_ID 
	INNER JOIN #tblFilteredModuleIds on  Modules.Module_Id = #tblFilteredModuleIds.Module_Id
	INNER JOIN Activities on Module_Activities_Mapping.Activity_Id = Activities.Activity_Id
	group by Modules.Module_Id
END

IF (@fetchAssesmentDetail = 1 or @fetchAssesmentResult = 1) and (@orderBy in ('AssesmentCount','PassCount','AverageScore','AssesmentResult'))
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



SET  @orderBy = ISNULL(@orderBy,'UserName') 

IF @orderBy = 'UserName' or @orderBy = 'UserId' or @orderBy = 'Email' or @UdfSummaryColumnName like '%' + @orderBy + '%' or @ManagerColumnName like '%' + @orderBy + '%' or @ManagerColumnUserName like '%' + @orderBy + '%'
BEGIN
		IF(ISNULL(@ColumnEncrytpionEnabled,0) = 1)
		BEGIN
			SET @orderBy = 'Users.Updated_On'
		END

		IF @orderBy = 'UserName'
		BEGIN
			SET @orderBy = 'Display_Name'
		END
		ELSE IF @orderBy = 'UserId'
		BEGIN
			SET @orderBy = 'User_Name'
		END
		ELSE IF @UdfSummaryColumnName like '%' + @orderBy + '%'
		BEGIN
			SET @orderBy = 
			(
				SELECT case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end FROM Organisation_Meta_Data_Definitions
				where  REPLACE(Field_Name,' ','_') = @orderBy
			)
		END

		SET @journeyFilter = 
		case when @journeyId is not null and @isComplete is not null then '(Journey_User_Summary.Is_Complete = 1)'
			 when @journeyId is not null and @inProgress is not null then '(Journey_User_Summary.Learning_Items_Completed != 0 and Journey_User_Summary.Learning_Items_Count > Journey_User_Summary.Learning_Items_Completed)'
			 when @journeyId is not null and @notStarted is not null then '(Journey_User_Summary.Learning_Items_Completed = 0)'
		else ''
		END

		SET @Query = N'
			INSERT INTO #tblPaginatedUserIds
			select 
			Users.User_Id '
			+ IIF(@fetchTotalUserCount = 1 , ',COUNT(1) OVER() as TotalCount',',null') + '
			from
			Users 
			' + IIF(@UdfSummaryColumnName like '%' + QUOTENAME(@orderBy) + '%', 'LEFT JOIN UDF_Summary on Users.User_Id = UDF_Summary.User_Id','') + '
			' + IIF(@ManagerColumnName like '%' + QUOTENAME(@orderBy) + '%' or @ManagerColumnUserName like '%' + QUOTENAME(@orderBy) + '%', 'LEFT JOIN #tblUserManagerDetails on Users.User_Id = #tblUserManagerDetails.User_Id','') + '
			where Users.User_Id in
			(
				select
				#tblFilteredUserIds.User_Id
				from #tblFilteredUserIds
				'+CASE WHEN @includeJourneyNotStartedUsers = 1 THEN
				'left outer join Module_Audiences_Copy on Module_Audiences_Copy.User_Id = #tblFilteredUserIds.User_Id
				left outer join #tblFilteredModuleIds on  Module_Audiences_Copy.Module_Id = #tblFilteredModuleIds.Module_Id'
				ELSE 'inner join Module_Audiences_Copy on Module_Audiences_Copy.User_Id = #tblFilteredUserIds.User_Id
				inner join #tblFilteredModuleIds on  Module_Audiences_Copy.Module_Id = #tblFilteredModuleIds.Module_Id' END 
				+ 
				IIF(@journeyId is not null and(@isComplete is not null or @inProgress is not null or @notStarted is not null),' join Journey_User_Summary on Journey_User_Summary.User_Id = #tblFilteredUserIds.User_Id and Journey_User_Summary.Journey_Id = ' + cast(@journeyId as nvarchar(30))+ ' ','')
				+ 
				case when @fromTimePeriod is not null or @toTimePeriod is not null then
				'
				OUTER APPLY
				(
					select
					MAX(Start_Time) as Latest_Activity_On
					from Module_Activities_Mapping
					INNER JOIN Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id and Module_Audiences_Copy.User_Id = Learner_Activity_Analytics.User_ID
					where Module_Id = Module_Audiences_Copy.Module_Id
				) learnerActivityAnalytics 
				'
				else
				''
				end

				+ ' ' + IIF(@journeyFilter = '', @moduleAudienceFilter, IIF(@moduleAudienceFilter='','where '+ @journeyFilter, @moduleAudienceFilter + ' and ' + @journeyFilter))
				+ '
			)
			order by ' + @orderBy + ' ' + ISNULL(@orderByType,'asc ') + '
			OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS 
			FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY
			'

			EXEC(@Query)
END

SET @offSetQuery = N'
order by ' + @orderBy + ' ' + ISNULL(@orderByType,'asc ') + '
OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS 
FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY
'

IF @ModuleAttributeNames is not null
BEGIN
	SET @Query = 'ALTER TABLE #tblModuleAttributes ADD ' + @ModuleAttributTableColumns
	EXEC(@Query)

	SET @Query = 
	'
	insert into #tblModuleAttributes
	select 
	User_Id,
	' + @ModuleAttributeAggregateColumns + '
	from
	(
		select
		Module_Audiences_Copy.User_Id,
		' + @ModuleAttributeSubQueries + '
		from
		Module_Audiences_Copy
		inner join #tblPaginatedUserIds on Module_Audiences_Copy.User_Id = #tblPaginatedUserIds.User_Id
		inner join #tblFilteredModuleIds on  Module_Audiences_Copy.Module_Id = #tblFilteredModuleIds.Module_Id 
	) a
	group by User_Id
	'

	EXEC(@Query)
END

IF 'ModuleCount,CompletionCount,AvgCompletionPercentage,CompletionRatio,SkillCount,ParticipationCount,AssesmentCount,PassCount,AverageScore,AssesmentResult' like '%' + @orderBy + '%'
BEGIN
	DECLARE @offsetFilterQuery NVARCHAR(MAX)
	IF @orderBy = 'ModuleCount' or @orderBy = 'CompletionCount' or @orderBy = 'AvgCompletionPercentage' or @orderBy = 'CompletionRatio'
	BEGIN
		SET @offsetFilterQuery = REPLACE(@ModuleAudienceDetailsByUserIdQuery,'#tblPaginatedUserIds','#tblFilteredUserIds')
	END
	ELSE IF @orderBy = 'SkillCount'
	BEGIN
		SET @offsetFilterQuery = REPLACE(@UserSkillDetailsQuery,'#tblPaginatedUserIds','#tblFilteredUserIds')
	END
	ELSE IF @orderBy = 'ParticipationCount'
	BEGIN
		SET @offsetFilterQuery = REPLACE(@ModuleParticipationCountQuery,'#tblPaginatedUserIds','#tblFilteredUserIds')
	END
	ELSE IF @orderBy = 'AssesmentCount'
	BEGIN
		SET @offsetFilterQuery = REPLACE(@ModuleUserAssesmentCountQuery,'#tblPaginatedUserIds','#tblFilteredUserIds')
	END
	ELSE IF @orderBy = 'PassCount' or @orderBy = 'AverageScore'
	BEGIN
		SET @offsetFilterQuery = REPLACE(@ModuleAssesmentDetailQuery,'#tblPaginatedUserIds','#tblFilteredUserIds')
	END
	ELSE IF @orderBy = 'AssesmentResult'
	BEGIN
		SET @offsetFilterQuery = REPLACE(@ModuleAssesmentResultQuery,'#tblPaginatedUserIds','#tblFilteredUserIds')
	END


	SET @Query = N'
	INSERT INTO #tblPaginatedUserIds 
	select User_Id,
	TotalCount
	from 
	(
		' + @offsetFilterQuery + @offSetQuery
	+')a'

	EXEC(@Query)
END

IF (@fetchAssesmentDetail = 1 or @fetchAssesmentResult = 1) and (@orderBy not in ('AssesmentCount','PassCount','AverageScore','AssesmentResult'))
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
	inner join #tblPaginatedUserIds  on ActivityScores_View.UserId = #tblPaginatedUserIds.User_Id
END	


SET @Query = N'
insert into #tblModuleAudienceDetailsByUserId'
+ @ModuleAudienceDetailsByUserIdQuery
EXEC(@Query)

IF @fetchSkillCount = 1
BEGIN
	SET @Query = N'
	insert into #tblUserSkillDetails'
	+ @UserSkillDetailsQuery
	EXEC(@Query)
END

IF @fetchParticipationDetails = 1
BEGIN
	SET @Query = N'
	insert into #tblModuleParticipationCount'
	+ @ModuleParticipationCountQuery
	EXEC(@Query)
END



IF @fetchAssesmentDetail = 1 
BEGIN

	SET @Query = N'
	insert into #tblUserAssesmentCount'
	+ @ModuleUserAssesmentCountQuery

	EXEC(@Query)

	SET @Query = N'
	insert into #tblModuleAssesmentDetail'
	+ @ModuleAssesmentDetailQuery

	EXEC(@Query)

END

IF @fetchAssesmentResult = 1
BEGIN
	SET @Query = N'
	insert into #tblModuleAssesmentResult'
	+ @ModuleAssesmentResultQuery

	EXEC(@Query)

END

IF @includeStartAndEndDateForJourney = 1 AND @journeyId IS NOT NULL
BEGIN
	
	DECLARE @journeyModuleCount INT
	SET @journeyModuleCount = (Select Count(1) from Journey_modules where journey_id = @journeyId)
	CREATE TABLE #tmpUserJourneyDetails
	(
		userId INT,
		journeyStartDate DATETIME,
		journeyEndDate DATETIME,
		isJourneyCompleted bit
	)

	INSERT INTO #tmpUserJourneyDetails
	SELECT
	tpui.User_Id,
	CAST(SWITCHOFFSET(MIN(ma.Started_On),ISNULL(@timezoneOffsetInMins,330)) AS DATETIME)  as startDate,
	CAST(SWITCHOFFSET(MAX(ma.Completed_On),ISNULL(@timezoneOffsetInMins,330)) AS DATETIME)  as endDate,
	CASE WHEN count(ma.Is_Complete) = @journeyModuleCount THEN 1 ELSE 0 END 
	FROM
	#tblPaginatedUserIds tpui
	INNER JOIN Journey_Users ju ON ju.user_id = tpui.user_id
	INNER JOIN Journey_modules jm on ju.journey_id = jm.journey_id
	LEFT JOIN Module_Audiences_Copy ma on ju.user_Id = ma.user_id and jm.module_id = ma.module_id
	WHERE ju.journey_Id = @journeyId
	Group By tpui.user_Id 
END


DECLARE @moduleTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_module' and Language = 'en')
DECLARE @skillTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_skill_short' and Language = 'en')
DECLARE @programTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_program' and Language = 'en')
DECLARE @journeyTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_journey' and Language = 'en')

DECLARE @aliasTotalCount varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'TotalCount','[Total Count]')
DECLARE @aliasUserId varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'UserId','[User Id]')
DECLARE @aliasUserName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'UserName','[User Name]')
DECLARE @aliasModuleCount varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ModuleCount','['+@moduleTerminology+' Count]')
DECLARE @aliasSkillCount varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'SkillCount','['+@skillTerminology+' Count]')
DECLARE @aliasParticipationCount varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ParticipationCount','[Participation Count]')
DECLARE @aliasCompletionCount varchar(50) = IIF(ISNULL(@isReport,0) = 0, 'CompletionCount','[Completed '+@moduleTerminology+' Count]')
DECLARE @aliasAvgCompletionPercentage varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'AvgCompletionPercentage','[Avg Completion Percentage]')
DECLARE @aliasCompletionRatio varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'CompletionRatio','[Completion Ratio]')
DECLARE @aliasAssesmentCount varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'AssesmentCount','[Assesment Count]')
DECLARE @aliasPassCount varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'PassCount','[Pass Count]')
DECLARE @aliasPassCountPercent varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'PassPercent','[Pass %]')
DECLARE @aliasAverageScore varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'AverageScore','[Average Score]')
DECLARE @aliasAssesmentResult varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'AssesmentResult','[Assesment Result]')
DECLARE @aliasJourneyModulesCount varchar(100) = IIF(ISNULL(@isReport,0) = 0, 'JourneyModulesCount','['+@journeyTerminology+' '+@moduleTerminology+' Count]')
DECLARE @aliasParticipationAvg varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ParticipationPercent','[Participation %]')
DECLARE @aliasStartDate varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'StartDate','[Start Date]')
DECLARE @aliasEndDate varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'EndDate','[End Date]')
DECLARE @aliasJourneyType varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'JourneyType','['+@journeyTerminology+' Type]')

IF @journeyId IS NOT NULL
BEGIN 
	DECLARE @journeyAssignmentType INT = (SELECT JSON_VALUE(Journey_MetaData,'$.assignmentType') FROM Learner_Journeys where Journey_Id = @journeyId)
	DECLARE @journeyAssignmentFlow INT = (SELECT JSON_VALUE(Journey_MetaData,'$.assignmentFlow') FROM Learner_Journeys where Journey_Id = @journeyId)
	IF(@journeyAssignmentType = 2)
	BEGIN
		IF(@journeyAssignmentFlow = 1)
		BEGIN
			SET @journeyTypeQuery = ',''Flexible '+@journeyTerminology+''' AS '+@aliasJourneyType
		END
		ELSE 
		BEGIN
			SET @journeyTypeQuery = ',''Rigid '+@journeyTerminology+''' AS '+@aliasJourneyType
		END
	END
	ELSE 
	BEGIN
		SET @journeyTypeQuery = ',''Assign all together'' AS '+@aliasJourneyType
	END
END

DECLARE @journeyModulesCount INT
SET @journeyModulesCount = 0

SET @journeyModulesCount = IIF(@journeyId is not null OR @journeyIds IS NOT NULL , (select count(1) from #tblFilteredModuleIds),0)


SET @Query = N'
SELECT  
' + IIF(ISNULL(@isReport,0) = 0, 'Users.User_Id as DbId,','') + '
User_Name as ' + @aliasUserId + ',Display_Name as ' + @aliasUserName + ',Email'
+ IIF(@journeyId is not null , @journeyTypeQuery,'')
+',ISNULL(ModuleCount,0) as ' + @aliasModuleCount 
+ IIF(@fetchTotalUserCount = 1 , ',#tblPaginatedUserIds.TotalCount as ' + @aliasTotalCount ,'') 
+ IIF(@journeyId is not null , ','+CAST(@journeyModulesCount as nvarchar(100))+' as ' + @aliasJourneyModulesCount ,'') 
+ IIF(@fetchSkillCount = 1, ',SkillCount as ' + @aliasSkillCount,'') 
+ IIF(@fetchParticipationDetails = 1 , (IIF(@journeyId IS NOT NULL,',IIF(ISNULL('+CAST(@journeyModulesCount as nvarchar(100))+',0) > 0,(CAST(((CAST(ParticipationCount AS FLOAT)/ CAST(ISNULL('+CAST(@journeyModulesCount as nvarchar(100))+',0) AS FLOAT)) * 100) AS DECIMAL(18,2))),0) as '+@aliasParticipationAvg,''))+IIF(@journeyId IS  NULL,',ParticipationCount as ' + @aliasParticipationCount,'') ,'') 
+ IIF(@includeStartAndEndDateForJourney = 1, ',#tmpUserJourneyDetails.journeyStartDate as ' + @aliasStartDate ,'') 
+ IIF(@includeStartAndEndDateForJourney = 1, ',CASE WHEN #tmpUserJourneyDetails.isJourneyCompleted = 1 THEN #tmpUserJourneyDetails.journeyEndDate ELSE null END as ' + @aliasEndDate ,'') 
+

case when @fetchCompletionDetails = 1 then
','+IIF(@journeyId is not null ,('CAST((CAST(ISNULL(CompletionCount,0) AS decimal(18,2))/(select count(1) from #tblFilteredModuleIds)*100) AS decimal(18,2))  as '),'ISNULL(AvgCompletionPercentage,0) as ') + @aliasAvgCompletionPercentage + ',
ISNULL(CompletionCount,0) as ' + @aliasCompletionCount +
CASE WHEN @journeyId IS NOT NULL THEN
''
ELSE 
',ISNULL(CompletionRatio,0) as ' + @aliasCompletionRatio 
END
else
''
end
+
case when @fetchAssesmentDetail = 1 then
',' +
'ISNULL(AssesmentCount,0) as ' + @aliasAssesmentCount +
IIF(@journeyId IS NULL,',ISNULL(PassCount,0) as ' + @aliasPassCount,'') +','+
IIF(@journeyId IS NOT NULL,'CASE WHEN ISNULL(AssesmentCount,0) > 0 THEN CAST((CAST(ISNULL(PassCount,0) AS FLOAT) / CAST(ISNULL(AssesmentCount,0) AS FLOAT)) * 100 AS DECIMAL(18,2)) ELSE 0 END as '+@aliasPassCountPercent+',','')
+'ISNULL(AverageScore,0) as ' + @aliasAverageScore
+ IIF(@fetchAssesmentResult = 1, ',AssesmentResult as ' + @aliasAssesmentResult,'')
else
''
end
+ IIF(@ModuleAttributeNames is not null, ',' + @ModuleAttributeNames,'')
+ IIF(@ManagerHeaderColumnName <> '', ',' + @ManagerHeaderColumnName , '') 
+ IIF(@ManagerHeaderColumnUserName <> '', ',' + @ManagerHeaderColumnUserName , '') 
+ IIF(@fetchUdfDetails = 1, ',' + @UdfSummaryColumnName,'') 
+ ' FROM  #tblPaginatedUserIds
inner join Users on  #tblPaginatedUserIds.User_Id = Users.User_Id
'+CASE WHEN @includeJourneyNotStartedUsers = 1 THEN
'left outer join #tblModuleAudienceDetailsByUserId on Users.User_Id = #tblModuleAudienceDetailsByUserId.User_Id'
ELSE '
inner join #tblModuleAudienceDetailsByUserId on Users.User_Id = #tblModuleAudienceDetailsByUserId.User_Id' END
  + IIF(@fetchSkillCount = 1, 'LEFT JOIN #tblUserSkillDetails on Users.User_Id = #tblUserSkillDetails.User_Id','') + '
' + IIF(@ManagerColumnName is not null or @ManagerColumnUserName is not null, 'LEFT JOIN #tblUserManagerDetails on Users.User_Id = #tblUserManagerDetails.User_Id','') + '
' + IIF(@fetchUdfDetails = 1 , 'LEFT JOIN UDF_Summary on Users.User_Id = UDF_Summary.User_Id','') + '
' + IIF(@fetchAssesmentDetail = 1 , 'LEFT JOIN #tblUserAssesmentCount ON Users.User_Id = #tblUserAssesmentCount.User_Id','') + '
' + IIF(@fetchAssesmentDetail = 1 , 'LEFT JOIN #tblModuleAssesmentDetail ON Users.User_Id = #tblModuleAssesmentDetail.User_Id','') + '
' + IIF(@fetchAssesmentResult = 1 , 'LEFT JOIN #tblModuleAssesmentResult ON Users.User_Id = #tblModuleAssesmentResult.User_Id','') + '
' + IIF(@fetchParticipationDetails = 1 , 'LEFT JOIN #tblModuleParticipationCount ON Users.User_Id = #tblModuleParticipationCount.User_Id','') + '
' + IIF(@ModuleAttributeNames is not null , 'LEFT JOIN #tblModuleAttributes on Users.User_Id = #tblModuleAttributes.User_Id','') + '
' + IIF(@includeStartAndEndDateForJourney = 1 , 'INNER JOIN #tmpUserJourneyDetails ON Users.User_Id = #tmpUserJourneyDetails.userId','') + '
'
+
'
order by ' + ISNULL(@orderBy,'UserName') + ' '  + ISNULL(@orderByType,'asc ') + '
'
EXEC(@Query)
END
END

GO
---- End of Script 51


CREATE OR ALTER PROCEDURE [dbo].[GetLearnerModuleAnalytics]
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
	@journeyIds VARCHAR(MAX),
	@includeInActiveUsers BIT,
	@searchText NVARCHAR(150),
	@fetchJourneySpecificDetails BIT = 0,
	@fetchCountByStatus BIT = 0,
	@primaryTags NVARCHAR(MAX) = null,
	@secondaryTags NVARCHAR(MAX) = null,
	@datePeriodType INT = null,
	@searchStringForEncryption NVARCHAR (150)=null,
	@userNameForEncryption NVARCHAR (150)=null,
	@emailForEncryption NVARCHAR (150)=null
AS

BEGIN

--DROP TABLE IF EXISTS #tblUserManagerDetails
--DROP TABLE IF EXISTS #tblFilteredUserIds
--DROP TABLE IF EXISTS #tblFilteredModuleIds
--DROP TABLE IF EXISTS #tblUserBatches
--DROP TABLE IF EXISTS #tblActivityScoresView
--DROP TABLE IF EXISTS #tblModuleDetails
--DROP TABLE IF EXISTS #tblFilteredModuleAndUserIds
--DROP TABLE IF EXISTS #tblFilteredModuleAndUserIdsWithDuplicates
--DROP TABLE IF EXISTS #tblModuleAttributes
--DROP TABLE IF EXISTS #tblStatusCounts
--DROP TABLE IF EXISTS #tblModuleJourneyNames

DECLARE @Query AS NVARCHAR(MAX)
DECLARE @iltDetailsQuery NVARCHAR(MAX) 
DECLARE @iltActivityDetailsQuery NVARCHAR(MAX) 
DECLARE @batchDetailsQuery NVARCHAR(MAX) 
DECLARE @OrderByQuery AS NVARCHAR(MAX) 
DECLARE @moduleAudienceFilter NVARCHAR(MAX) 
DECLARE @timeZone VARCHAR(50) 
DECLARE @fullDayHours DECIMAL
DECLARE @dateType NVARCHAR(30)
DECLARE @moduleDetails NVARCHAR(MAX) 

DECLARE @ColumnEncrytpionEnabled BIT
SET @ColumnEncrytpionEnabled = (SELECT JSON_VALUE(Setting_Value,'$.piiDataEncyrpted') From Application_Settings Where Setting_Id = 41)

DECLARE @isJourneyFlow BIT = 0
IF @journeyId is not null
BEGIN
	SET @isJourneyFlow = 1
END

SET @iltDetailsQuery  = ''
SET @iltActivityDetailsQuery  = ''
SET @batchDetailsQuery  = ''
SET @OrderByQuery   = ''
SET @moduleAudienceFilter  = ''
SET @timeZone  = (select Setting_Value from Application_Settings where Setting_Id = 13)
SET @fullDayHours  = 8;
SET @moduleDetails  = ''


SET @fullDayHours = (select cast(JSON_Value(Setting_Value,'$.classroomModuleConfig.fullDayHours') as DECIMAL) from Application_Settings where Setting_Id = 44 and Setting_Value is not null and Setting_Value <> '' and ISJSON(Setting_Value) > 0)
DECLARE @displayTime BIT 
SET @displayTime = (Select JSON_VALUE(Setting_Value, '$.clientDefaults.displayTimeInCompletionReport')  from Application_Settings where Setting_Id = 42);
DECLARE @UdfSummaryColumnName AS NVARCHAR(MAX)
DECLARE @ModuleAttributes AS NVARCHAR(MAX)
DECLARE @applyDateFilterOn NVARCHAR(MAX) 
SET @applyDateFilterOn  = ''

DECLARE @ManagerHeaderColumnName AS NVARCHAR(MAX)
DECLARE @ManagerHeaderColumnUserName AS NVARCHAR(MAX)
DECLARE @ManagerColumnName AS NVARCHAR(MAX)
DECLARE @ManagerColumnUserName AS NVARCHAR(MAX)
DECLARE @ManagerTableColumns AS NVARCHAR(MAX)
DECLARE @SelectColumns NVARCHAR(MAX) 

DECLARE @enableSessionsForBatches BIT
DECLARE @externalTrainingEnabled BIT
DECLARE @displayProgramCategory BIT 
DECLARE @isClassroomModulesExists BIT;
SET @displayProgramCategory = 0
SET @isClassroomModulesExists = 0;

DECLARE @moduleTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_module' and Language = 'en')
DECLARE @skillTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_skill_short' and Language = 'en')
DECLARE @programTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_program' and Language = 'en')
DECLARE @journeyTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_journey' and Language = 'en')

declare @aliasTotalCount varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'TotalCount','[Total Count]') 
declare @aliasUserName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'UserName','[User Id]') 
declare @aliasUserDisplayName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'UserDisplayName','[User Name]') 
declare @aliasUserStatus varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'UserStatus','[User Status]')
declare @aliasModuleName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ModuleName','[' + @moduleTerminology + ' Name]') 
declare @aliasModuleType varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ModuleType','[' + @moduleTerminology + ' Type]') 
declare @aliasModuleTypeId varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ModuleTypeId','[' + @moduleTerminology + ' Type Id]') 
declare @aliasModuleAuthorId varchar(50) = IIF(ISNULL(@isReport,0) = 0, 'ModuleAuthorId','[' + @moduleTerminology + ' Author Id]') 
declare @aliasModuleAuthorName varchar(50) = IIF(ISNULL(@isReport,0) = 0, 'ModuleAuthorName','[' + @moduleTerminology + ' Author Name]') 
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
declare @aliasProgramCategoryName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ProgramCategoryName','[' + @programTerminology + ' Category Name]')
declare @aliasSkillName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'SkillName','[' + @skillTerminology + ' Name]')
declare @aliasAssesmentCount varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'AssesmentCount','[Assessment Count]')
declare @aliasPassCount varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'PassCount','[Pass Count]')
declare @aliasAverageScore varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'AverageScore','[Average Score Percentage]')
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
declare @aliasModuleDueDate varchar(50) = IIF(ISNULL(@isReport,0) = 0, 'moduleDueDate','[Due Date]')
declare @aliasJourneyName varchar(50) = IIF(ISNULL(@isReport,0) = 0, 'JourneyName','[' + @journeyTerminology + ' Name]')
declare @aliasCostPerLearner varchar(50) = IIF(ISNULL(@isReport,0) = 0, 'CostPerLearner','[Batch Cost]')
declare @aliasVenuedetails varchar(50) = IIF(ISNULL(@isReport,0) = 0, 'Venue','[Venue]')
SET @timezoneOffsetInMins = @timezoneOffsetInMins * -1

IF @fetchUdfDetails = 1
BEGIN
	SELECT @UdfSummaryColumnName = ISNULL(@UdfSummaryColumnName + ', ','') 
		   + columnName
	FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' +  IIF(ISNULL(@isReport,0) = 0, REPLACE(Field_Name,' ','_'),Field_Name) + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames
END

CREATE TABLE #tblModuleAttributes
(
  Module_Id INT
)

CREATE TABLE #tblStatusCounts
(
	moduleId INT,
	totalUserCount INT,
	completedCount INT,
	inprogressCount INT,
	notStartedCount INT	
)

IF @isReport = 1
BEGIN 

DECLARE @ModuleAttributeColumns as VARCHAR(MAX)
SET @ModuleAttributeColumns = NULL
    SELECT @ModuleAttributeColumns = COALESCE(@ModuleAttributeColumns + ', ','') + QUOTENAME(Attribute_Name)
    FROM
        (SELECT DISTINCT Attribute_Name
         FROM Module_Attribute_Definitions
        ) AS B

DECLARE @TableColumns NVARCHAR(MAX);
SET @TableColumns=NULL
SELECT @TableColumns= ISNULL(@TableColumns + ',','') 
       + columnName
FROM (SELECT DISTINCT QUOTENAME(Attribute_Name) + ' VARCHAR(1000)' as columnName,Attribute_Name FROM Module_Attribute_Definitions) AS columnNames
ORDER BY Attribute_Name

SET @Query = 'ALTER TABLE #tblModuleAttributes ADD ' + @TableColumns
EXEC(@query)



IF @ModuleAttributeColumns <> ''
	BEGIN
		SET @Query = 'INSERT INTO #tblModuleAttributes 
					SELECT  *
				 FROM 
				 (SELECT Module_Attribute_Values.Module_Id,
				 Module_Attribute_Definitions.Attribute_Name,
				 Module_Attribute_Values.Attribute_Value
				  FROM Module_Attribute_Definitions
				  join Module_Attribute_Values on Module_Attribute_Values.Attribute_Id = Module_Attribute_Definitions.Attribute_Id
				 ) as PivotData
				 PIVOT
				 (
					MIN(Attribute_Value)
					FOR Attribute_Name IN (' + @ModuleAttributeColumns + ')
				 ) AS PivotResult'
		EXEC(@Query)
	END
END

IF @fetchManagerDetails = 1
BEGIN
	SELECT @ManagerHeaderColumnName = ISNULL(@ManagerHeaderColumnName + ',', '') + managerHeaderColumnName
            FROM   (SELECT '(select Display_Name from Users where User_Id = #tblUserManagerDetails.[' + Manager_Type_Name + ' User Id]) as [' + Manager_Type_Name + ']' AS managerHeaderColumnName
                    FROM   Manager_Type_Definitions) AS columnNames;

    SELECT @ManagerHeaderColumnUserName = ISNULL(@ManagerHeaderColumnUserName + ',', '') + managerColumnUserName
            FROM   (SELECT '(select User_Name from Users where User_Id = #tblUserManagerDetails.[' + Manager_Type_Name + ' User Id]) as [' + Manager_Type_Name + ' User Id]' AS managerColumnUserName
                    FROM   Manager_Type_Definitions) AS columnNames;

	SELECT @ManagerColumnName= ISNULL(@ManagerColumnName + ', ','') 
		   + QUOTENAME(Manager_Type_Name)
	FROM (SELECT 
	DISTINCT Manager_Type_Name as Manager_Type_Name,Manager_Type_Id FROM Manager_Type_Definitions) AS columnNames;

	SELECT @ManagerColumnUserName= ISNULL(@ManagerColumnUserName + ', ','') 
		   + QUOTENAME(Manager_Type_Name)
	FROM (SELECT 
	DISTINCT CONCAT(Manager_Type_Name,' ','User Id') as Manager_Type_Name,Manager_Type_Id FROM Manager_Type_Definitions) AS columnUserIds;

	SELECT @ManagerTableColumns= ISNULL(@ManagerTableColumns + ', ','') 
		   + columnName 
	FROM (SELECT DISTINCT QUOTENAME(Manager_Type_Name) + ' VARCHAR(1000)' as columnName,
	Manager_Type_Id FROM Manager_Type_Definitions)
	AS columnNames

	SELECT @ManagerTableColumns= ISNULL(@ManagerTableColumns + ', ','') 
		   + columnUserId 
	FROM (SELECT QUOTENAME(Manager_Type_Name + ' User Id') + ' VARCHAR(1000)' as columnUserId
	FROM Manager_Type_Definitions)
	AS columnUserIds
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

IF @journeyId = 0 AND @fetchJourneySpecificDetails = CAST(1 AS bit)
BEGIN
select @journeyIds = coalesce(@journeyIds + ', ', '') + cast(Journey_Id as nvarchar(5))
from Learner_Journeys WHERE Journey_Type != 2
SET @journeyId = null
END


if(ISNULL(@ColumnEncrytpionEnabled,0) = 1)
BEGIN
	insert into #tblFilteredUserIds
	exec FilterUserIdsForEncryptedDB @udfFilterJson,@managerId,@managerTypeId,@fetchNestedReportees,@userId,@adminUserId,@firstName,@lastName,@userNameForEncryption,@emailForEncryption,@userContexts,@userStatus,@journeyId,@includeInActiveUsers,@searchStringForEncryption,@journeyIds,null,null
END
ELSE
BEGIN
	insert into #tblFilteredUserIds
	exec FilterUserIds @udfFilterJson,@managerId,@managerTypeId,@fetchNestedReportees,@userId,@adminUserId,@firstName,@lastName,@userName,@email,@userContexts,@userStatus,@journeyId,@includeInActiveUsers,@searchText,@journeyIds,null,null
END
insert into #tblFilteredModuleIds
exec FilterModuleIds @programId,@skillId,@moduleId,@moduleType,@partnerId,@moduleIds,@journeyId,@journeyIds,@primaryTags,@secondaryTags

IF EXISTS (Select 1 from Modules m JOIN #tblFilteredModuleIds on m.Module_ID = #tblFilteredModuleIds.Module_Id 
WHERE m.Module_Type = 4)
BEGIN
	SET @isClassroomModulesExists = 1;
END
	
CREATE TABLE #tblUserBatches
(
	User_Id INT,
	Module_Id INT,
	Batch_Id INT,
	Batch_Status INT
)

CREATE TABLE #tblModuleJourneyNames
(
Module_Id INT,
Journey_Name NVARCHAR(MAX),
User_Id INT 
)


IF(@isClassroomModulesExists = 1)
BEGIN
	INSERT INTO #tblUserBatches
	select ma.User_Id, ma.Module_Id,batchId,Batch_Status from 
	Module_Audiences ma	
	JOIN #tblFilteredModuleIds on ma.Module_ID = #tblFilteredModuleIds.Module_Id
	JOIN #tblFilteredUserIds on ma.User_Id = #tblFilteredUserIds.User_Id
	cross apply
		(
			select Audience_Batch_Id as batchId
			UNION ALL
			select batchId from
				openjson(Audience_metadata,'$.additionalBatches')
			with
			(
				batchId INT '$.batchId'
			)
		) mbt
		JOIN Module_Batches mb on ma.Module_ID = mb.Module_Id and mb.Batch_Id = batchId 
		WHERE mb.Batch_Status <> 1
END

IF @journeyIds IS NOT NULL
BEGIN
insert into #tblModuleJourneyNames
SELECT 
Journey_Mandatory_Learning.Learning_Item_Id,
Journey_Name,
JOURNEY_USERS.User_Id
from Learner_Journeys
INNER JOIN Journey_Mandatory_Learning ON Journey_Mandatory_Learning.Journey_Id =  Learner_Journeys.Journey_Id
INNER JOIN JOURNEY_USERS ON  Learner_Journeys.Journey_Id = JOURNEY_USERS.Journey_Id
INNER JOIN #tblFilteredModuleIds ON #tblFilteredModuleIds.Module_Id = Journey_Mandatory_Learning.Learning_Item_Id
INNER JOIN #tblFilteredUserIds ON #tblFilteredUserIds.User_Id = JOURNEY_USERS.User_Id
where Learner_Journeys.Journey_Id in (SELECT value FROM STRING_SPLIT( @journeyIds,',')) and Journey_Mandatory_Learning.Learning_Item_Type = 1
END 
ELSE IF @journeyId IS NOT NULL
BEGIN
	insert into #tblModuleJourneyNames
	SELECT 
	Journey_Mandatory_Learning.Learning_Item_Id,
	Journey_Name,
	JOURNEY_USERS.User_Id
	from Learner_Journeys
	INNER JOIN Journey_Mandatory_Learning ON Journey_Mandatory_Learning.Journey_Id =  Learner_Journeys.Journey_Id
	INNER JOIN JOURNEY_USERS ON  Learner_Journeys.Journey_Id = JOURNEY_USERS.Journey_Id
	INNER JOIN #tblFilteredModuleIds ON #tblFilteredModuleIds.Module_Id = Journey_Mandatory_Learning.Learning_Item_Id
	INNER JOIN #tblFilteredUserIds ON #tblFilteredUserIds.User_Id = JOURNEY_USERS.User_Id
	where Learner_Journeys.Journey_Id = @journeyId and Journey_Mandatory_Learning.Learning_Item_Type = 1
END


IF @ManagerColumnName IS NOT NULL
BEGIN

	SET @Query = 'ALTER TABLE #tblUserManagerDetails ADD ' + @ManagerTableColumns
	EXEC(@Query)

	SET @Query =
		N'
			 insert into #tblUserManagerDetails
			Select p1.User_Id, ' + @managerColumnName + ',' + @managerColumnUserName + ' from
			(select * from
			(
				select 
				Users.User_Id,
				Manager_Type_Name as Manager_Type_Name,     
				User_Managers.Manager_Id as Manager_Id
				from Users
				left join User_Managers on Users.User_Id = User_Managers.User_Id
				left join Manager_Type_Definitions on User_Managers.Manager_Type_Id = Manager_Type_Definitions.Manager_Type_Id
			) as sourcetable
			PIVOT 
			(
				MAX(Manager_Id) FOR Manager_Type_Name in (' + @managerColumnName + ')
			) as PivotTable) as p1
			JOIN
			(select * from
			(
				select 
				Users.User_Id,
				case when Manager_Type_Name is not null then CONCAT(Manager_Type_Name,'' '',''User Id'')  else null end as Manager_Type_User_Id,
				User_Managers.Manager_Id as Manager_User_Id
				from Users
				left join User_Managers on Users.User_Id = User_Managers.User_Id
				left join Manager_Type_Definitions on User_Managers.Manager_Type_Id = Manager_Type_Definitions.Manager_Type_Id
			) as sourcetable
			PIVOT 
			(
				MAX(Manager_User_Id) FOR Manager_Type_User_Id in (' + @managerColumnUserName + ')
			) as PivotTable) as p2
			ON p1.User_Id = p2.User_Id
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
	Modules.Module_ID,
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
		select STRING_AGG(Tag_Name,'|') from Module_Tag_Mapping
		inner join Module_Tags on 
		Module_Tag_Mapping.Tag_Id = Module_Tags.Tag_Id
		where Module_Id = Modules.Module_ID
		and Is_Primary = 1 AND Tag_Name IS NOT NULL AND Tag_Name <> ''
	) as [Primary_Tag],
	(
		select STRING_AGG(Tag_Name,'|') from Module_Tag_Mapping
		inner join Module_Tags on 
		Module_Tag_Mapping.Tag_Id = Module_Tags.Tag_Id
		where Module_Id = Modules.Module_ID
		and Is_Primary = 0 AND Tag_Name IS NOT NULL AND Tag_Name <> ''
	) as [Secondary_Tag]
	from Modules
	inner join #tblFilteredModuleIds on Modules.Module_ID = #tblFilteredModuleIds.Module_Id
	inner join Constants_Module_Types on Modules.Module_Type = Constants_Module_Types.Type_Id
	left join MOOC_PARTNERS on Module_Type = 1 and IIF(Module_Metadata = '',0,cast(JSON_VALUE(Module_Metadata,'$.moduleCourseType') as int)) = Partner_Id
	where
	(Module_State in (2,4)  or (Module_Type = 4 and Module_State in (2,3)) or (Module_Type =  2 and Module_State = 1))
END

DECLARE @ModuleAudiencesTable NVARCHAR(30) 
SET @ModuleAudiencesTable =  'Module_Audiences'

IF(@moduleId is null and @moduleIds is null)
BEGIN
	SET @ModuleAudiencesTable = 'Module_Audiences_Copy'
END

IF EXISTS (Select top 1 * from Program_Categories)
BEGIN
	SET @displayProgramCategory = 1
END

SET @moduleDetails = N'
Completion_Due_Date as '+ @aliasModuleDueDate +
', case when Modules.Module_Type = 1 or Modules.Module_Type = 3 then NULLIF(Module_Est_Time,0) 
when Modules.Module_Type = 4 and Audience_Metadata is not null and Audience_Metadata <> '''' and ISJSON(Audience_Metadata) > 0 then NULLIF(dbo.GetEstimatedDurationForClassroom(Modules.Module_Id,cast(ISNULL(JSON_VALUE(Audience_Metadata,''$.batchId''),0) as int),''' + @timeZone + ''',' + cast(@fullDayHours as varchar(10)) + '),0)
when Modules.Module_Type = 2 and Module_Metadata is not null and Module_Metadata <> '''' and ISJSON(Module_Metadata) > 0 then NULLIF(cast(COALESCE(JSON_VALUE(Module_Metadata,''$.actualSessionDuration''),JSON_VALUE(Module_Metadata,''$.sessionDuration'')) as decimal(18,2)),0)
else null end as ' + @aliasEstimatedDuration + ',
'

--The case statements inside the @SelectColumns is causing field name fetch issue while splitting only with comma. So add an extra space (', ') for seperating columns and avoid adding extra space inside inner case statement. The logic for UTIL_SplitString(@SelectColumns,', ') has been changed to split based on extra space.
SET @SelectColumns = N'
' + IIF(@fetchTotalCount = 1 and ISNULL(@isReport,0) = 0, 'TotalCount as ' + @aliasTotalCount + ', ','') + '
' + IIF(ISNULL(@isReport,0) = 0,' Users.User_Id as UserId, ','') + ' User_Name as ' + @aliasUserName + ', ' + IIF(@fetchCountByStatus = 1 and ISNULL(@isReport,0) = 0,' totalUserCount, completedCount, notStartedCount, inProgressCount, ','') + ' 
Display_Name as ' + @aliasUserDisplayName + ', Email, case when User_Status = 1 then ''Active'' when User_Status = 2 then ''Inactive'' when User_Status = 3 then ''Locked'' else ''Active'' end as ' + @aliasUserStatus + ', '
+ IIF(@fetchModuleSpecificDetails = 1 AND @fetchJourneySpecificDetails = 1,' Journey_Name as ' + @aliasJourneyName+', ','') +
+IIF(ISNULL(@isReport,0) = 0, ' Modules.Module_Id as ModuleId, ','') + ' Module_Name as ' + @aliasModuleName + ', ' 
+ ' (Select TOP 1 User_Name from Users where User_Id = Module_Author) as ' + @aliasModuleAuthorId + ', '
+ ' (
		SELECT TOP 1 Display_Name from Users
		WHERE User_Id = Module_Author
	)  as ' + @aliasModuleAuthorName + ', ' 
+ IIF(@fetchModuleSpecificDetails = 1, '#tblModuleDetails.Module_Type as ' + @aliasModuleType + ', ' + IIF(ISNULL(@isReport,0) = 0, '#tblModuleDetails.Module_Type_Id as ' + @aliasModuleTypeId + ', ' + ' Partner_Id as PartnerId, ','')  + IIF(@journeyId IS NULL,' Primary_Tag as ' + @aliasPrimaryTag + ', Secondary_Tag as ' + @aliasSecondaryTag + ', ',''),'') + '
' + IIF((@fetchModuleSpecificDetails = 1 OR @fetchActivityAnalytics = 1) AND @journeyId IS NULL, 'case when Modules.Module_Type = 1 and (Is_Complete = 1 or Completion_Percentage > 0) then ISNULL(Started_On,Published_On) when Modules.Module_Type = 1 and Is_Complete = 0 and Completion_Percentage = 0 then null else Started_On end as ' + @aliasStartedOn + ',', '') + '
' + IIF((@fetchModuleSpecificDetails = 1 OR @fetchActivityAnalytics = 1) AND @journeyId IS NULL, 
' ' + @moduleDetails + '','') 
 + IIF(@fetchModuleSpecificDetails = 1 AND @journeyId IS NULL, 
 ' case 
 when Modules.Module_Type = 1 AND Cumulative_Time_Spent > 0 AND Module_Est_Time > 0 AND Cumulative_Time_Spent > (2 * Module_Est_Time) THEN (2 * Module_Est_Time)    
 when Modules.Module_Type = 1 or Modules.Module_Type = 2 then NULLIF(Cumulative_Time_Spent,0)
 when Modules.Module_Type = 4 and Audience_Metadata is not null and Audience_Metadata <> '''' and ISJSON(Audience_Metadata) > 0 and Is_Complete = 1 then NULLIF(dbo.GetCumulativeTimeSpentForClassroom(Modules.Module_Id,cast(ISNULL(JSON_VALUE(Audience_Metadata,''$.batchId''),0) as int),Users.User_Id,''' + @timeZone + ''',' + cast(@fullDayHours as varchar(10)) + ',null,null),0)
 when Modules.Module_Type = 3 and Cumulative_Time_Spent > 0 then Cumulative_Time_Spent 
 when Modules.Module_Type = 3 and Module_Est_Time > 0 and Completion_Percentage > 0 then cast((Module_Est_Time * Completion_Percentage) / 100 as int)
 else null end as ' + @aliasTimeSpent + ', ','') 
 + IIF(ISNULL(@isReport,0) = 0, ' Enrollment_Type as EnrollmentType, ','')
+IIF(@journeyId IS NULL,'(
	case
		when Enrollment_Type = 1 then ''Push Enrollment''
		when Enrollment_Type = 2 then ''Self Enrollment''
		when Enrollment_Type = 3 then ''Manager Enrolled''
	end
) as ' + @aliasEnrollmentTypeDescription + ', ','')
+ IIF(@fetchLastAccessedOn = 1 AND @journeyId IS NULL, ' case when Modules.Module_Type = 1 and Is_Complete = 1 then ISNULL(Last_Accessed_On,Completed_On) else Last_Accessed_On end as ' + @aliasLatestActivityOn + ', ','')
+IIF(@journeyId IS NULL,IIF(@fetchIltDetails = 1,'(
	CASE WHEN Modules.Module_Type = 4
		THEN
			CASE WHEN 
				iltDetails.attendance = ''present'' AND iltDetails.batchStatus = 3
			THEN ''Completed''
			ELSE ''Not Started''
		END
	ELSE
		case when (Is_Complete = 1 and Completion_Percentage > 0)
			then ''Completed''
			when (Is_Complete = 0 and Completion_Percentage > 0 and  Completion_Percentage < 100)
			then ''In Progress''
			else
			''Not Started''
		END
	end
) 
as ','(case when (Is_Complete = 1 and Completion_Percentage > 0)
			then ''Completed''
			when (Is_Complete = 0 and Completion_Percentage > 0 and  Completion_Percentage < 100)
			then ''In Progress''
			else
			''Not Started''
		END
) 
as ') + @aliasModuleStatus + ', ','')
 + IIF(@fetchCompletionDetails = 1,IIF(@fetchIltDetails = 1, '(
	CASE WHEN Modules.Module_Type = 4
		THEN
			CASE WHEN 
				iltDetails.attendance = ''present'' AND iltDetails.batchStatus = 3
			THEN 100
			ELSE 0
		END
	ELSE Completion_Percentage END) as ','Completion_Percentage as ')  + @aliasCompletionPercentage + ', ','') + '
' + IIF(ISNULL(@isReport,0) = 0, ' Module_LessonId as ModuleLessonId, ','') + '
Published_On as ' + @aliasPublishedOn + ', ' + '
' + IIF(@fetchCompletionDetails = 1, 'Completed_On as ' + @aliasCompletedOn + ', ','') + '
' + IIF(@fetchCompletionDetails = 1 AND @journeyId IS NULL, IIF(ISNULL(@isReport,0) = 0, 'Is_Complete as ' + @aliasIsComplete + ', ','case when Is_Complete = 1 then ''Yes'' else ''No'' end as ' + @aliasIsComplete + ', '),'') + '
' + IIF(ISNULL(@isReport,0) = 0, 'case when Program_Categories.Category_Id is null then ''-'' else Program_Categories.Category_Id end as ProgramCategoryId, ','') + '
' + IIF(@journeyId IS NULL and @displayProgramCategory = 1,'case when Category_Name is null then ''-'' else Category_Name end as ' + @aliasProgramCategoryName+', ','') + '
' + IIF(ISNULL(@isReport,0) = 0, ' Programs.Program_Id as ProgramId, ','') + '
' + IIF(@journeyId IS NULL,' Program_Name as ' + @aliasProgramName+', ','') + '
' + IIF(ISNULL(@isReport,0) = 0, ' Skills.Skill_Id as SkillId, ','') + '
Skill_Name as ' + @aliasSkillName + '
' + IIF(@fetchAssesmentDetail = 1, ', AssesmentCount as ' + @aliasAssesmentCount + ', PassCount as ' + @aliasPassCount + ', AverageScore as ' + @aliasAverageScore  + IIF(@fetchAssesmentResult = 1, ', AssesmentResult as ' + @aliasAssesmentResult,''),'') + '
' + IIF(@fetchIltDetails = 1, ', Attendance, Comments, PreRead as ' + @aliasPreRead + ', InclassMaterial as ' + @aliasInclassMaterial + 
', PostRead as ' + @aliasPostRead + ', Survey, Batch_Name as ' + @aliasBatchName 
+ ', Batch_Start_Date as ' + @aliasBatchStartDate + ', Batch_End_Date as ' + @aliasBatchEndDate + ', CostPerLearner as '+ @aliasCostPerLearner 
+ IIF(ISNULL(@ColumnEncrytpionEnabled,0) = 1, ' ',', Instructors, InstructorIds as '+@aliasInstructorUserIds)
,'') + '
' + IIF(@fetchIltDetails = 1, +', Venue as ' + @aliasVenueDetails,'') + '
' + IIF(@fetchIltDetails = 1 and @externalTrainingEnabled = 1, ', ILTModuleType as ' + @aliasILTModuleType,'') + '
' + IIF(@fetchIltDetails = 1 and @enableSessionsForBatches = 1, ', TotalSessions as ' + @aliasTotalSessions 
+ ', SessionsAttended as ' + @aliasSessionsAttended,'') + '
' + IIF(@fetchUdfDetails = 1, ', ' + @UdfSummaryColumnName,'') + '
' + IIF(@isReport = 1 AND @ModuleAttributeColumns <> '', ', ' + @ModuleAttributeColumns,'') + '
' + IIF (@ManagerHeaderColumnName <> '', ',' + @ManagerHeaderColumnName , '') + '
' + IIF (@ManagerHeaderColumnUserName <> '', ',' + @ManagerHeaderColumnUserName , '') 

IF ISNULL(@datePeriodType, 0) = 1
BEGIN
	SET @applyDateFilterOn = 'Completed_On'
END
ELSE IF ISNULL(@datePeriodType, 0) = 2
BEGIN
	SET @applyDateFilterOn = 'Last_Accessed_On'
END
ELSE IF ISNULL(@datePeriodType, 0) = 3
BEGIN
	SET @applyDateFilterOn = 'Published_On'
END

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
	+ IIF(@fromTimePeriod is not null and @toTimePeriod is not null and isnull(@datePeriodType, 0) = 0, '
	(
		(Published_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' and Published_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
		or 
		(Completed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' and Completed_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
		or 
		(Last_Accessed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' and Last_Accessed_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
	) 
	and ','')
	+ IIF(@fromTimePeriod is not null and @toTimePeriod is null and isnull(@datePeriodType, 0) = 0, '
	(
		Published_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
		or 
		Completed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' 
		or 
		Last_Accessed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
	) 
	and ','')
	+ IIF(@toTimePeriod is not null and @fromTimePeriod is null and isnull(@datePeriodType, 0) = 0, '
	(
		Published_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
		or 
		Completed_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
		or 
		Last_Accessed_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
	) and ','')
	+ IIF(@fromTimePeriod is not null and @toTimePeriod is not null and isnull(@datePeriodType, 0) != 0, '
	(
		( ' + @applyDateFilterOn + ' >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' and ' + @applyDateFilterOn + ' <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
	) 
	and ','')
	+ IIF(@fromTimePeriod is not null and @toTimePeriod is null and isnull(@datePeriodType, 0) != 0, '
	(
		' + @applyDateFilterOn + ' >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
	) 
	and ','')
	+ IIF(@toTimePeriod is not null and @fromTimePeriod is null and isnull(@datePeriodType, 0) != 0, '
	(
		' + @applyDateFilterOn + ' <= ''' + cast(@toTimePeriod as varchar(100)) + '''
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
	batchStatus,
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
	JSON_VALUE(Batch_MetaData,''$.costperlearner'') as CostPerLearner,
	Batch_End_Date,
	JSON_VALUE(Batch_MetaData,''$.venue'') as Venue '
	+ IIF(ISNULL(@ColumnEncrytpionEnabled,0) = 1, ' ',
	'	,STRING_AGG(Display_Name,'','') as Instructors,
		STRING_AGG(CONVERT(NVARCHAR(max),User_Name),'','') as InstructorIds')
	+'
	from Module_Batches
	inner join Classroom_Module_Users on Module_Batches.Module_Id = Classroom_Module_Users.Module_Id and Module_Batches.Batch_Id = Classroom_Module_Users.Batch_Id and Classroom_Module_Users.User_Id = Module_Audiences.User_Id
	left join Module_Batch_Instructors on Module_Batches.Batch_Id  = Module_Batch_Instructors.Batch_Id
	left join Users on Module_Batch_Instructors.Instructor_User_Id = Users.User_Id
	where 
	Classroom_Module_Users.Module_Id = Module_Audiences.Module_Id and Classroom_Module_Users.User_Id = Module_Audiences.User_Id and Classroom_Module_Users.Batch_Id = iltDetails.Batch_Id
	group by Module_Batches.Batch_Id,Batch_Name,Batch_Start_Date,Batch_End_Date,Batch_MetaData
) batchDetails '

END

DECLARE @moduleDetailQuery NVARCHAR(MAX) = N'SELECT  
	Users.User_Id,
	Modules.Module_Id,
	case 
				when (Is_Complete = 1 and Completed_On is not null) then 
					''Completed''
				when (Is_Complete = 0 and (Completion_percentage > 0 or (Modules.Module_Type = 1 and Started_On is not null))) then 
					''In Progress''
				else
					''Not Started''
			end as [status],
	' + IIF(@fetchTotalCount = 1 and ISNULL(@isReport,0) = 0, 'COUNT(1) OVER() as TotalCount','null as TotalCount') + '
	FROM #tblFilteredUserIds
	INNER JOIN Users on #tblFilteredUserIds.User_Id = Users.User_Id
	'+CASE WHEN @journeyId IS NOT NULL OR (@journeyIds IS NOT NULL AND @fetchJourneySpecificDetails = 1) THEN '
	INNER JOIN #tblModuleJourneyNames ON #tblModuleJourneyNames.User_Id = #tblFilteredUserIds.User_Id
	LEFT OUTER join Module_Audiences on Module_Audiences.User_Id = #tblModuleJourneyNames.User_Id AND #tblModuleJourneyNames.Module_Id = Module_Audiences.Module_Id
	INNER JOIN #tblFilteredModuleIds on #tblModuleJourneyNames.Module_ID = #tblFilteredModuleIds.Module_ID 
	INNER JOIN Modules on #tblModuleJourneyNames.Module_ID = Modules.Module_ID '
	 + IIF(@fetchModuleSpecificDetails = 1, 'INNER JOIN #tblModuleDetails on Modules.Module_ID = #tblModuleDetails.Module_ID','') 
	ELSE 
	'
	INNER JOIN Module_Audiences on Module_Audiences.User_Id = #tblFilteredUserIds.User_Id
	INNER JOIN #tblFilteredModuleIds on Module_Audiences.Module_ID = #tblFilteredModuleIds.Module_ID 
	INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID 	
	' + IIF(@fetchModuleSpecificDetails = 1, 'INNER JOIN #tblModuleDetails on Modules.Module_ID = #tblModuleDetails.Module_ID','') + '
	' + IIF(@fetchModuleSpecificDetails = 1 AND  @fetchJourneySpecificDetails = 1,'INNER JOIN #tblModuleJourneyNames on #tblModuleDetails.Module_ID = #tblModuleJourneyNames.Module_Id AND #tblModuleJourneyNames.User_Id = #tblFilteredUserIds.User_Id','') + '
	' 
	END+'
	INNER JOIN Skills on Modules.Skill_Id = Skills.Skill_Id
	INNER JOIN Programs on Skills.Program_Id = Programs.Program_Id
	INNER JOIN Constants_Module_Types on Modules.Module_Type = Constants_Module_Types.Type_Id';
DECLARE @statusCountQuery NVARCHAR(MAX) = @moduleDetailQuery + '
	 group by Modules.Module_id,Users.User_id,Module_Audiences.Is_Complete,Module_Audiences.Completed_On,Module_Audiences.Is_Complete,Modules.Module_Type,Started_On,Module_Audiences.Completion_Percentage'
DECLARE @countQuery NVARCHAR(MAX) = N'
		select 
			Module_id as moduleId,
			count(1) totalUserCount,
			sum(
				case 
				when status = ''Completed'' then
					1
				else 0
				end
			) CompletedCount,
			sum(
				case 
				when status = ''In Progress'' then
					1
				else 0
				end
			) InProgressCount,
			sum(
				case 
				when status = ''Not Started'' then
					1
				else 0
				end
			) NotStartedCount
		from (' + @statusCountQuery + ') as allAudience group by Module_id
	'
if(@fetchCountByStatus = 1)
BEGIN
	INSERT INTO #tblStatusCounts EXEC(@countQuery)
END


IF EXISTS(Select 1 from Organization_Information WHERE Organization_Identifier in ('IOCL1','Amazon','AmazonIndia2022','IOCLQA','StagingCorp')) and ISNULL(@isJourneyFlow, 0) = 0
BEGIN
	SET @Query = N'
	insert into #tblFilteredModuleAndUserIdsWithDuplicates
	select User_Id,Module_Id,TotalCount
	from
	(
		SELECT  
		'+@ModuleAudiencesTable+'.User_Id,
		'+@ModuleAudiencesTable+'.Module_Id,
		' + IIF(@fetchTotalCount = 1 and ISNULL(@isReport,0) = 0, 'COUNT(1) OVER() as TotalCount','null as TotalCount') + '
		from '+@ModuleAudiencesTable+'
		inner join #tblFilteredUserIds on '+@ModuleAudiencesTable+'.User_Id = #tblFilteredUserIds.User_Id
		INNER JOIN #tblFilteredModuleIds on '+@ModuleAudiencesTable+'.Module_ID = #tblFilteredModuleIds.Module_ID 
		' + @moduleAudienceFilter + '
		 order by Updated_On
		OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS 
		FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY
	)a
	'
END
ELSE
BEGIN
	SET @Query = N'
	insert into #tblFilteredModuleAndUserIdsWithDuplicates
	select User_Id,Module_Id,TotalCount
	from
	(
		SELECT  
		Users.User_Id,
		Modules.Module_Id,
		' + IIF(@fetchTotalCount = 1 and ISNULL(@isReport,0) = 0, 'COUNT(1) OVER() as TotalCount,','null as TotalCount,') + '
		' + (select TOP 1 REPLACE(Item,'Module_Audiences.',@ModuleAudiencesTable+'.') from UTIL_SplitString(@SelectColumns,', ') where Item like '%' + ISNULL(@orderBy,'User_Name') + '%') + '
		FROM #tblFilteredUserIds
		INNER JOIN Users on #tblFilteredUserIds.User_Id = Users.User_Id
		'+CASE WHEN @journeyId IS NOT NULL OR (@journeyIds IS NOT NULL AND @fetchJourneySpecificDetails = 1) THEN '
		INNER JOIN #tblModuleJourneyNames ON #tblModuleJourneyNames.User_Id = #tblFilteredUserIds.User_Id
		LEFT OUTER join '+@ModuleAudiencesTable+' on '+@ModuleAudiencesTable+'.User_Id = #tblModuleJourneyNames.User_Id AND #tblModuleJourneyNames.Module_Id = '+@ModuleAudiencesTable+'.Module_Id
		INNER JOIN #tblFilteredModuleIds on #tblModuleJourneyNames.Module_ID = #tblFilteredModuleIds.Module_ID 
		INNER JOIN Modules on #tblModuleJourneyNames.Module_ID = Modules.Module_ID '
		+ IIF(@isClassroomModulesExists = 1, ' LEFT JOIN #tblUserBatches on Modules.Module_Id = #tblUserBatches.Module_Id AND '+@ModuleAudiencesTable+'.User_Id = #tblUserBatches.User_Id AND Modules.Module_Type = 4','') + 
		 + IIF(@fetchModuleSpecificDetails = 1, 'INNER JOIN #tblModuleDetails on Modules.Module_ID = #tblModuleDetails.Module_ID','') 
		ELSE 
		'
		INNER JOIN '+@ModuleAudiencesTable+' on '+@ModuleAudiencesTable+'.User_Id = #tblFilteredUserIds.User_Id
		INNER JOIN #tblFilteredModuleIds on '+@ModuleAudiencesTable+'.Module_ID = #tblFilteredModuleIds.Module_ID 
		INNER JOIN Modules on '+@ModuleAudiencesTable+'.Module_ID = Modules.Module_ID
		'+ IIF(@isClassroomModulesExists = 1, ' LEFT JOIN #tblUserBatches on Modules.Module_Id = #tblUserBatches.Module_Id AND '+@ModuleAudiencesTable+'.User_Id = #tblUserBatches.User_Id AND Modules.Module_Type = 4','') + '
		' + IIF(@fetchModuleSpecificDetails = 1, 'INNER JOIN #tblModuleDetails on Modules.Module_ID = #tblModuleDetails.Module_ID','') + '
		' + IIF(@fetchModuleSpecificDetails = 1 AND  @fetchJourneySpecificDetails = 1,'INNER JOIN #tblModuleJourneyNames on #tblModuleDetails.Module_ID = #tblModuleJourneyNames.Module_Id AND #tblModuleJourneyNames.User_Id = #tblFilteredUserIds.User_Id','') + '
		' 
		END+'
		INNER JOIN Skills on Modules.Skill_Id = Skills.Skill_Id
		INNER JOIN Programs on Skills.Program_Id = Programs.Program_Id'
		IF(@orderBy in('ProgramCategoryName','ProgramCategoryId','ProgramName','PublishedOn','StartedOn','CompletedOn','LastAccessedOn','IsComplete','SkillId'))
		BEGIN
			SET @Query = @Query + ' LEFT JOIN Program_Categories on Programs.Program_Category_Id = Program_Categories.Category_Id
				INNER JOIN Constants_Module_Types on Modules.Module_Type = Constants_Module_Types.Type_Id'
		END
		IF((@orderBy IS NOT NULL AND  @orderBy<>'') and CHARINDEX('['+@orderBy+']',@UdfSummaryColumnName)>0)
		begin
			SET @Query = @Query + 		
			 + IIF(@fetchUdfDetails = 1, ' LEFT JOIN UDF_Summary on #tblFilteredUserIds.User_Id = UDF_Summary.User_Id','') + '
				' + IIF(@ManagerHeaderColumnName is not null or @ManagerHeaderColumnUserName is not null, 'LEFT JOIN #tblUserManagerDetails on #tblFilteredUserIds.User_Id = #tblUserManagerDetails.User_Id','') + ' '
		end
		IF((@orderBy IS NOT NULL AND  @orderBy<>'') and @orderBy in ('AssesmentCount','PassCount','AverageScore','AssesmentResult'))
		begin
			SET @Query = @Query 
			+ case when @fetchAssesmentDetail = 1 then
		' 
		OUTER APPLY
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
			LEFT JOIN #tblActivityScoresView  ON Module_Activities_Mapping.Activity_ID = #tblActivityScoresView.activityId AND '+@ModuleAudiencesTable+'.User_ID = #tblActivityScoresView.UserId
			where Module_Id = Modules.Module_Id
			group by Module_Id
		) activityDetail '
		else
		' '
		end
		end

		SET @Query = @Query + ' '+
		REPLACE(@iltDetailsQuery,'Module_Audiences.',@ModuleAudiencesTable+'.') + REPLACE(@iltActivityDetailsQuery,'Module_Audiences.',@ModuleAudiencesTable+'.') + REPLACE(@batchDetailsQuery,'Module_Audiences.',@ModuleAudiencesTable+'.')
		+
		REPLACE(@moduleAudienceFilter,'Module_Audiences.',@ModuleAudiencesTable+'.')
		+
		IIF(@isClassroomModulesExists = 1, IIF(@moduleAudienceFilter <> '',' AND',' WHERE') + ' (Modules.Module_Type <> 4 OR (#tblUserBatches.User_Id IS NOT NULL)) ','') 
		+ IIF(ISNULL(@ColumnEncrytpionEnabled,0) = 1, 
		 ' order by Users.Updated_On '  + ISNULL(@orderByType,'Asc') ,
		 ' order by [' + ISNULL(@orderBy,'User_Name') + '] '  + ISNULL(@orderByType,'Asc') + IIF(@orderBy <> 'UserDisplayName', ',Display_Name ','')  )
		+ ' OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS 
		FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY
	)a
	'
END

EXEC(@Query)
insert into #tblFilteredModuleAndUserIds
select distinct * from #tblFilteredModuleAndUserIdsWithDuplicates

IF(@fetchCount IS NULL AND ISNULL(@isReport,0) = 0)
BEGIN
	SELECT User_Id from #tblFilteredModuleAndUserIdsWithDuplicates
	RETURN
END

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

IF @displayTime = 1
	SET @dateType = 'DATETIME'
ELSE
	SET @dateType = 'DATE'

SET @SelectColumns = REPLACE(@SelectColumns,'Published_On','CAST(SWITCHOFFSET(Published_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS ' + @dateType + ')')
SET @SelectColumns = REPLACE(@SelectColumns,'Started_On','CAST(SWITCHOFFSET(Started_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS ' + @dateType + ')')
SET @SelectColumns = REPLACE(@SelectColumns,'Completed_On','CAST(SWITCHOFFSET(Completed_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS ' + @dateType + ')')
SET @SelectColumns = REPLACE(@SelectColumns,'Batch_Start_Date','CAST(SWITCHOFFSET(Batch_Start_Date,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS ' + @dateType + ')')
SET @SelectColumns = REPLACE(@SelectColumns,'Batch_End_Date','CAST(SWITCHOFFSET(Batch_End_Date,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS ' + @dateType + ')')
SET @SelectColumns = REPLACE(@SelectColumns,'Last_Accessed_On','CAST(SWITCHOFFSET(Last_Accessed_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS ' + @dateType + ')')
SET @SelectColumns = REPLACE(@SelectColumns,'Completion_Due_Date','CAST(SWITCHOFFSET(Completion_Due_Date,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS ' + @dateType + ')')


SET @Query = N'
SELECT  
' + @SelectColumns + '
FROM #tblFilteredModuleAndUserIds
INNER JOIN Users on #tblFilteredModuleAndUserIds.User_Id = Users.User_Id
LEFT JOIN #tblStatusCounts on #tblFilteredModuleAndUserIds.Module_ID = #tblStatusCounts.moduleId
'+CASE WHEN @journeyId IS NOT NULL  OR (@journeyIds IS NOT NULL AND @fetchJourneySpecificDetails = 1) THEN 
'LEFT OUTER join Module_Audiences on #tblFilteredModuleAndUserIds.User_Id = Module_Audiences.User_Id  and #tblFilteredModuleAndUserIds.Module_ID = Module_Audiences.Module_Id'
ELSE 
'INNER join Module_Audiences on #tblFilteredModuleAndUserIds.User_Id = Module_Audiences.User_Id  and #tblFilteredModuleAndUserIds.Module_ID = Module_Audiences.Module_Id'
END +'
INNER JOIN Modules on #tblFilteredModuleAndUserIds.Module_ID = Modules.Module_ID
' + IIF(@fetchModuleSpecificDetails = 1, 'INNER JOIN #tblModuleDetails on #tblFilteredModuleAndUserIds.Module_ID = #tblModuleDetails.Module_ID','') + '
' + IIF(@fetchModuleSpecificDetails = 1 AND  @fetchJourneySpecificDetails = 1,'INNER JOIN #tblModuleJourneyNames on #tblModuleDetails.Module_ID = #tblModuleJourneyNames.Module_Id AND #tblModuleJourneyNames.User_Id = #tblFilteredModuleAndUserIds.User_Id','') + '
INNER JOIN Skills on Modules.Skill_Id = Skills.Skill_Id
INNER JOIN Programs on Skills.Program_Id = Programs.Program_Id
LEFT JOIN Program_Categories on Programs.Program_Category_Id = Program_Categories.Category_Id
INNER JOIN Constants_Module_Types on Modules.Module_Type = Constants_Module_Types.Type_Id
' + IIF(@fetchUdfDetails = 1, 'LEFT JOIN UDF_Summary on #tblFilteredModuleAndUserIds.User_Id = UDF_Summary.User_Id','') + '
' + IIF(@isReport = 1, 'LEFT JOIN #tblModuleAttributes on Module_Audiences.Module_Id = #tblModuleAttributes.Module_Id','') + '
' + IIF(@ManagerHeaderColumnName is not null or @ManagerHeaderColumnUserName is not null, 'LEFT JOIN #tblUserManagerDetails on #tblFilteredModuleAndUserIds.User_Id = #tblUserManagerDetails.User_Id','') + ' ' + case when @fetchAssesmentDetail = 1 then
'
OUTER APPLY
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

IF (ISNULL(@ColumnEncrytpionEnabled,0) = 1)
BEGIN
	set @OrderByQuery = 'order by Users.Updated_On ' + ISNULL(@orderByType,'Asc') 
END
ELSE
BEGIN
	set @OrderByQuery = ' order by [' + ISNULL(@orderBy,'User_Name') + '] ' + ISNULL(@orderByType,'Asc') + IIF(@orderBy <> 'UserDisplayName', ',Display_Name ','') 
END

EXEC(@Query + @iltDetailsQuery + @iltActivityDetailsQuery + @batchDetailsQuery + @moduleAudienceFilter + @OrderByQuery)


END

GO
---- End of Script 52


SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

-- ========================================================
-- Author:      Arun Jayaraman
-- Create Date: 22nd March 2021
-- Description: Gets learner time spent detailed analytics 
-- ========================================================
CREATE OR ALTER   PROCEDURE [dbo].[GetLearnerTimeSpentDetailedAnalytics]
(
   @udfFilterJson NVARCHAR(MAX),
	@offset INT,
	@fetchCount INT,
	@adminUserId INT,
	@firstName NVARCHAR(100),
	@lastName NVARCHAR(100),
	@userName NVARCHAR(150),
	@email NVARCHAR(150),
	@userStatus INT,
	@moduleType INT,
	@activityType INT,
	@orderBy NVARCHAR(50),
	@orderByType NVARCHAR(50),
	@fromTimePeriod DATETIME,
	@toTimePeriod DATETIME,
	@searchText NVARCHAR(150),
	@timezoneOffsetInMins INT,
	@provider INT,
	@isReport BIT,
	@includeTotalCount BIT,     
	@userNameForEncryption NVARCHAR(150)=null,
    @emailForEncryption NVARCHAR(150)=null,
	@searchStringForEncryption NVARCHAR(150)=null,
	@userIds NVARCHAR(MAX) = NULL
)
AS

BEGIN
IF @isReport = 1
BEGIN
    SET @offset = null
    SET @fetchCount = null
    SET @includeTotalCount = null
	SET @orderBy = null
END


set @fromTimePeriod = ISNULL(@fromTimePeriod, DATEADD(DAY, -30, GETUTCDATE()));
set @toTimePeriod = ISNULL(@toTimePeriod, GETUTCDATE());

declare @subAdminFilter nvarchar(max)
declare @whereQuery nvarchar(max) 
declare @query nvarchar(max)

SET @subAdminFilter = '';
SET @whereQuery = '';
SET @query = '';

declare @managerColumnName AS nvarchar(max);
declare @managerColumnUserName AS nvarchar(max);
declare @managerTableColumns AS nvarchar(max);
DECLARE @userIdsFilter nvarchar(max) 
SET @userIdsFilter  = '';
DECLARE @ColumnEncrytpionEnabled BIT
SET @ColumnEncrytpionEnabled = (SELECT JSON_VALUE(Setting_Value,'$.piiDataEncyrpted') From Application_Settings Where Setting_Id = 41)


SET @timezoneOffsetInMins = @timezoneOffsetInMins * -1

CREATE TABLE #tblFilterUserIds
(
    User_Id int
)
-- default order by field

SET  @orderBy = ISNULL(@orderBy,'userName')

IF(1 = ISNULL(@ColumnEncrytpionEnabled,0))
BEGIN
	IF(@orderBy IN ('userId','userName','email','firstname','lastname'))
	BEGIN
	  SET @orderBy = 'enrolledon'
	END
END

DECLARE @includeUDFFilter INT
DECLARE @hasUserFilter INT 

SET @includeUDFFilter  = 0
SET @hasUserFilter  = 0

-- Sub Admin Filter
set @whereQuery += iif(@whereQuery <> '', ' and ', '') + isnull(
(select string_agg(' udf_summary.Field_Value_' + cast(Field_Id as nvarchar(max)) + ' in (' + cast(in_clause as nvarchar(max)) + ')', ' and ') 
        from ( select field_id, cast(string_agg(cast(List_Item_Id as nvarchar(max)), ', ') as nvarchar(max)) in_clause
            from Admin_User_Data_Access_Restrictions 
            where Admin_user_id = @adminUserId
            group by admin_user_id, field_id
        ) as tmp)
, '');

--userId filter   
    IF (@userIds is not null and ISJSON(@userIds) = 1)
        begin
			set @userIds = REPLACE(REPLACE(@userIds,']',')'),'[','(')
			set @whereQuery += iif(@whereQuery <> '', ' and ', '') + ' Users.User_Id in ' + @userIds + ''
        end

-- udf filter
IF @udfFilterJson is not null
begin
    set @whereQuery += iif(@whereQuery <> '', ' and ', '') + isnull(
    (
        select
            string_agg(
                case when fieldValue is null  
                then  
                    'udf_summary.Field_Value_' + cast(fieldId as varchar(10)) + ' is null '  
                else  
                    'udf_summary.Field_Value_' + cast(fieldId as varchar(10)) + ' in ( select Item from dbo.UTIL_SplitString(''' + ISNULL(fieldValue,'null') + ''','','') ' + ')'   
                end,
                ' and '
            )
        from OPENJSON(@udfFilterJson)  
        WITH   
        (     
            fieldId   NVARCHAR(20)   '$.fieldId',    
            fieldValue  NVARCHAR(300)  '$.fieldValue'  
        )as udfFilter 
    )
    , '')
end

if(CHARINDEX('udf_summary',@whereQuery) > 0)
	SET @includeUDFFilter = 1

IF(ISNULL(@ColumnEncrytpionEnabled,0) = 1)
BEGIN
	IF @userNameForEncryption IS NOT NULL OR @emailForEncryption IS NOT NULL OR @searchStringForEncryption IS NOT NULL
	BEGIN
		SET @hasUserFilter =  1
		insert into #tblFilterUserIds
			exec FilterUserIdsForEncryptedDB null,null,null,null,null,null,@firstName,@lastName,@userNameForEncryption,@emailForEncryption,null,null,null,null,@searchStringForEncryption,null,null,@userIds
		SELECT @userIdsFilter = STRING_AGG(User_Id,',') FROM #tblFilterUserIds		
		SET @whereQuery += iif(@whereQuery <> '', ' and ', '') + ' Users.User_Id IN ('+@userIdsFilter+')'
	END
END
ELSE
BEGIN
    -- first name filter
    if ISNULL(@firstName, '') <> ''
	BEGIN
		SET @hasUserFilter =  1
		    set @whereQuery += iif(@whereQuery <> '', ' and ', '') + ' Users.First_Name like ''%' + @firstName + '%'''
	END

    -- last name filter
    if ISNULL(@lastName, '') <> ''
	BEGIN
		SET @hasUserFilter =  1
	     set @whereQuery += iif(@whereQuery <> '', ' and ', '') + ' Users.Last_Name like ''%' + @lastName + '%'''
	END
    -- user name filter
    if ISNULL(@userName, '') <> ''
	BEGIN
		SET @hasUserFilter =  1
		   set @whereQuery += iif(@whereQuery <> '', ' and ', '') + ' Users.User_Name like ''%' + @userName + '%'''
	END
    -- email filter
    if ISNULL(@email, '') <> ''
	BEGIN
		SET @hasUserFilter =  1
		   set @whereQuery += iif(@whereQuery <> '', ' and ', '') + ' Users.Email like ''%' + @email + '%'''
	END
	if ISNULL(@searchText, '') <> ''
	BEGIN
		SET @hasUserFilter =  1
			set @whereQuery += iif(@whereQuery <> '', ' and ', '') + N' 
			(
				Users.First_Name like ''%' + @searchText + '%''
				or Users.Last_Name like ''%' + @searchText + '%''
				or Users.User_Name like ''%' + @searchText + '%''
				or Users.Email like ''%' + @searchText + '%''
			)
			'
	END
END
 
-- user status filter
if ISNULL(@userStatus, '') <> ''
BEGIN
	SET @hasUserFilter =  1
    set @whereQuery += iif(@whereQuery <> '', ' and ', '') + ' Users.User_Status = ' + cast(@userStatus as nvarchar(10))
END

-- fetching manager info when @isReport = 1 and is only enabled for report's export functionality

if @isReport = 1
BEGIN
SELECT @managerColumnName = ISNULL(@managerColumnName + ',','') 
        + QUOTENAME(Manager_Type_Name)
FROM (SELECT 
DISTINCT Manager_Type_Name as Manager_Type_Name,Manager_Type_Id FROM Manager_Type_Definitions) AS columnNames;

SELECT @managerColumnUserName= ISNULL(@managerColumnUserName + ',','') 
        + QUOTENAME(Manager_Type_Name)
FROM (SELECT 
DISTINCT CONCAT(Manager_Type_Name,' ','User Id') as Manager_Type_Name,Manager_Type_Id FROM Manager_Type_Definitions) AS columnUserIds;

SELECT @managerTableColumns= ISNULL(@managerTableColumns + ',','') 
        + columnName 
FROM (SELECT DISTINCT QUOTENAME(Manager_Type_Name) + ' VARCHAR(1000)' as columnName,
Manager_Type_Id FROM Manager_Type_Definitions)
AS columnNames

SELECT @ManagerTableColumns= ISNULL(@ManagerTableColumns + ',','') 
        + columnUserId 
FROM (SELECT QUOTENAME(Manager_Type_Name + ' User Id') + ' VARCHAR(1000)' as columnUserId
FROM Manager_Type_Definitions)
AS columnUserIds

    drop table if exists #tblUserManagerMapping

    Create TABLE #tblUserManagerMapping
    (
        User_Id INT
    )

    SET @Query = 'ALTER TABLE #tblUserManagerMapping ADD ' + @managerTableColumns
EXEC(@Query)

SET @Query =
N'
    insert into #tblUserManagerMapping
    Select p1.User_Id, ' + @managerColumnName + ',' + @managerColumnUserName + ' from
    (select * from
    (
        select 
        Users.User_Id,
        Manager_Type_Name as Manager_Type_Name,     
        User_Managers.Manager_Id as Manager_Id
        from Users
        left join User_Managers on Users.User_Id = User_Managers.User_Id
        left join Manager_Type_Definitions on User_Managers.Manager_Type_Id = Manager_Type_Definitions.Manager_Type_Id
    ) as sourcetable
    PIVOT 
    (
        MAX(Manager_Id) FOR Manager_Type_Name in (' + @managerColumnName + ')
    ) as PivotTable) as p1
    JOIN
    (select * from
    (
        select 
        Users.User_Id,
        case when Manager_Type_Name is not null then CONCAT(Manager_Type_Name,'' '',''User Id'')  else null end as Manager_Type_User_Id,
        User_Managers.Manager_Id as Manager_User_Id
        from Users
        left join User_Managers on Users.User_Id = User_Managers.User_Id
        left join Manager_Type_Definitions on User_Managers.Manager_Type_Id = Manager_Type_Definitions.Manager_Type_Id
    ) as sourcetable
    PIVOT 
    (
        MAX(Manager_User_Id) FOR Manager_Type_User_Id in (' + @managerColumnUserName + ')
    ) as PivotTable) as p2
    ON p1.User_Id = p2.User_Id
'
EXEC(@Query)
END


DROP TABLE IF EXISTS #tblEntities
CREATE TABLE #tblEntities
(
    TotalCount INT,
    User_Id INT,
    Entity_Id  NVARCHAR(MAX),
    Entity_Type INT
)

DECLARE @inputJson NVARCHAR(MAX)

SET @inputJson = 
(
    SELECT
    1 as fetchType,
    @moduleType as moduleType,
    @activityType as activityType,
    @provider as [provider],
    @offset as offset,
    @fetchCount as fetchCount,
    @orderBy as orderBy,
    @orderByType as orderByType,
    @fromTimePeriod as fromTimePeriod,
    @toTimePeriod as toTimePeriod,
    @whereQuery as whereQuery,
    @isReport as isReport,
    @includeTotalCount as includeTotalCount,
    @timezoneOffsetInMins as timezoneOffsetInMins,
    @includeUDFFilter as isudfFilter,
    @hasUserFilter as hasUserFilter
    FOR JSON PATH, WITHOUT_ARRAY_WRAPPER
)

SET @Query = dbo.GetTimeSpentQuery(@inputJson)
EXEC(@Query)

SET @inputJson = JSON_MODIFY(@inputJson, '$.fetchType', 2)

SET @Query = dbo.GetTimeSpentQuery(@inputJson)
EXEC(@Query)
	
END
GO


---- End of Script 53


SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

-- ======================================================
-- Author:      Arun Jayaraman
-- Create Date: 22nd March 2021
-- Description: Gets learner time spent summary analytics
-- ======================================================
CREATE OR ALTER PROCEDURE [dbo].[GetLearnerTimeSpentSummaryAnalytics]
(
    @udfFilterJson NVARCHAR(MAX),
    @offset INT,
    @fetchCount INT,
    @adminUserId INT,
    @firstName NVARCHAR(100),
    @lastName NVARCHAR(100),
    @userName NVARCHAR(150),
    @email NVARCHAR(150),
    @userStatus INT,
    @orderBy NVARCHAR(50),
    @orderByType NVARCHAR(50),
    @fromTimePeriod DATETIME,
    @toTimePeriod DATETIME,
    @searchText NVARCHAR(150),
    @isReport BIT,
	@includeTotalCount BIT,
	@userNameForEncryption NVARCHAR(150)=null,
    @emailForEncryption NVARCHAR(150)=null,
	@searchStringForEncryption NVARCHAR(150)=null,
    @outputColumnNames NVARCHAR(MAX) = '',
    @userIds NVARCHAR(MAX) = NULL
)
AS
BEGIN
    set @fromTimePeriod = ISNULL(@fromTimePeriod, DATEADD(DAY, -30, GETUTCDATE()));
    set @toTimePeriod = ISNULL(@toTimePeriod, GETUTCDATE());

    declare @totalCount bigint
    declare @udfSummaryColumn nvarchar(max);
    declare @udfSummaryColumnWithAlias nvarchar(max);
    declare @subAdminFilter nvarchar(max);
	SET @totalCount = 0;

    declare @whereQuery nvarchar(max)
    declare @query nvarchar(max);
    declare @userIdsFilterQuery nvarchar(max) 
	SET @whereQuery  = '';
	SET @userIdsFilterQuery  = '';
    declare @isGo1Available bit 
	SET @isGo1Available = (select cast(isnull(JSON_VALUE(Setting_Value,'$.webEntitlements.isGo1Enabled'), 0) as bit)
    from Application_Settings
    where  Setting_Id = 33);
    declare @isArtifactAvailable bit 
	SET @isArtifactAvailable = iif(exists (select 1 from Application_Settings where Setting_Id = 44 and JSON_VALUE(Setting_Value, '$.artifactModuleConfig.enabled') = 'true'), 1, 0);

    declare @moduleTerminology VARCHAR(300)
    declare @artifactTerminology VARCHAR(300)
    declare @spTerminology VARCHAR(300) 
    declare @iltTerminology VARCHAR(300) 
    declare @moocTerminology VARCHAR(300) 

	 SET @moduleTerminology  = (select PluralForm
    from Terminology_View
    where ItemIdentifier = 'term_module' and Language = 'en')
    SET @artifactTerminology  = (select PluralForm
    from Terminology_View
    where ItemIdentifier = 'term_artefact' and Language = 'en')
    SET @spTerminology  = (select PluralForm
    from Terminology_View
    where ItemIdentifier = 'term_selfpaced_module' and Language = 'en')
    SET @iltTerminology  = (select PluralForm
    from Terminology_View
    where ItemIdentifier = 'term_classroom_module' and Language = 'en')
    SET @moocTerminology  = (select PluralForm
    from Terminology_View
    where ItemIdentifier = 'term_mooc_module' and Language = 'en')


    declare @artifactTimeSpentAlias VARCHAR(300) 
    declare @iltPrePostTimeSpentAlias VARCHAR(300)
    declare @iltTimeSpentAlias VARCHAR(300)
    declare @spTimeSpentAlias VARCHAR(300)
    declare @go1TimeSpentAlias VARCHAR(300)
    declare @moocTimeSpentAlias VARCHAR(300)
    declare @totalTimeSpentHeaderAlias VARCHAR(300)
    declare @userIdHeaderAlias VARCHAR(300)
    declare @userNameHeaderAlias VARCHAR(300)
    declare @emailHeaderAlias VARCHAR(300)
    declare @userStatusAlias VARCHAR(300)

	SET @artifactTimeSpentAlias  = iif(@isReport = 1, '[Time Spent On ' + @artifactTerminology + ' (mins)]', 'timeSpentArtifacts')
	SET @iltPrePostTimeSpentAlias  = iif(@isReport = 1, '[Time Spent On ' + @iltTerminology + ' Materials (mins)]', 'timeSpentILTPrePostReads')
    SET @iltTimeSpentAlias  = iif(@isReport = 1, '[Time Spent On ' + @iltTerminology + ' (mins)]', 'timeSpentILT')
    SET @spTimeSpentAlias  = iif(@isReport = 1, '[Time Spent On ' + @spTerminology + ' (mins)]', 'timeSpentSP')
    SET @go1TimeSpentAlias  = iif(@isReport = 1, '[Time Spent On Go1 ' + @moduleTerminology + ' (mins)]', 'timeSpentGo1')
    SET @moocTimeSpentAlias  = iif(@isReport = 1, '[Time Spent On ' + @moocTerminology + ' (mins)]', 'timeSpentMooc')
    SET @totalTimeSpentHeaderAlias  = iif(@isReport = 1, '[Total Time Spent (mins)]', 'totalTimeSpent')
    SET @userIdHeaderAlias  = iif(@isReport = 1, '[User ID]', 'userId')
    SET @userNameHeaderAlias  = iif(@isReport = 1, '[User Name]', 'userName')
    SET @emailHeaderAlias  = iif(@isReport = 1, '[Email]', 'email')
    SET @userStatusAlias  = iif(@isReport = 1, '[User Status]', 'userStatus')

    DECLARE @ColumnEncrytpionEnabled BIT
    SET @ColumnEncrytpionEnabled = (SELECT JSON_VALUE(Setting_Value,'$.piiDataEncyrpted') From Application_Settings Where Setting_Id = 41)

CREATE TABLE #tblTimeSpentQueries
(
    header nvarchar(200),
    column_name nvarchar(200),
    query nvarchar(max)
)

CREATE TABLE #tblSummaryReport
(
    User_Id int,
    Time_Spent_Artifact decimal(18, 2),
    Time_Spent_ILT_PrePostReads decimal(18, 2),
    Time_Spent_ILT decimal(18, 2),
    Time_Spent_SP decimal(18, 2),
    Time_Spent_Go1 decimal(18, 2),
    Time_Spent_Mooc decimal(18, 2),
    Total_Time_Spent decimal(18, 2)
)

CREATE TABLE #tblFilterUserIds
(
    User_Id int
)

    -- default order by field
    SET  @orderBy = ISNULL(@orderBy,'userName')

    -- Sub Admin Filter
    set @whereQuery += iif(@whereQuery <> '', ' and ', '') + isnull(
            (select string_agg(' udf_summary.Field_Value_' + cast(Field_Id as nvarchar(max)) + ' in (' + cast(in_clause as nvarchar(max)) + ')', ' and ')
    from ( select field_id, cast(string_agg(cast(List_Item_Id as nvarchar(max)), ', ') as nvarchar(max)) in_clause
        from Admin_User_Data_Access_Restrictions
        where Admin_user_id = @adminUserId
        group by admin_user_id, field_id
                  ) as tmp)
        , '');
    

-- udf filter
IF @udfFilterJson is not null
begin
        set @whereQuery += iif(@whereQuery <> '', ' and ', '') + isnull(
                    (
                        select
            string_agg(
                                    case when fieldValue is null
                                             then
                                                 'udf_summary.Field_Value_' + cast(fieldId as varchar(10)) + ' is null '
                                         else
                                                 'udf_summary.Field_Value_' + cast(fieldId as varchar(10)) + ' in ( select Item from dbo.UTIL_SplitString(''' + ISNULL(fieldValue,'null') + ''','','') ' + ')'
                                        end,
                                    ' and '
                                )
        from OPENJSON(@udfFilterJson)
                                      WITH
                                          (
                                          fieldId   NVARCHAR(20)   '$.fieldId',
                                          fieldValue  NVARCHAR(300)  '$.fieldValue'
                                          )as udfFilter
                    )
                , '')
end

IF(ISNULL(@ColumnEncrytpionEnabled,0) = 1)
BEGIN
	insert into #tblFilterUserIds
	exec FilterUserIdsForEncryptedDB null,null,null,null,null,null,@firstName,@lastName,@userNameForEncryption,@emailForEncryption,null,null,null,null,@searchStringForEncryption,null,null,@userIds
	IF ISNULL(@userIdsFilterQuery,'') = ''
		set @userIdsFilterQuery = ' INNER JOIN #tblFilterUserIds AS fui ON fui.User_Id = Users.User_Id ';
END
ELSE
BEGIN
    -- first name filter
    if ISNULL(@firstName, '') <> ''
        set @whereQuery += iif(@whereQuery <> '', ' and ', '') + ' Users.First_Name like ''%' + @firstName + '%'''

    -- last name filter
    if ISNULL(@lastName, '') <> ''
        set @whereQuery += iif(@whereQuery <> '', ' and ', '') + ' Users.Last_Name like ''%' + @lastName + '%'''

    -- user name filter
    if ISNULL(@userName, '') <> ''
        set @whereQuery += iif(@whereQuery <> '', ' and ', '') + ' Users.User_Name like ''%' + @userName + '%'''

    -- email filter
    if ISNULL(@email, '') <> ''
        set @whereQuery += iif(@whereQuery <> '', ' and ', '') + ' Users.Email like ''%' + @email + '%'''

	if ISNULL(@searchText, '') <> ''
		set @whereQuery += iif(@whereQuery <> '', ' and ', '') + N' 
		(
			Users.First_Name like ''%' + @searchText + '%''
			or Users.Last_Name like ''%' + @searchText + '%''
			or Users.User_Name like ''%' + @searchText + '%''
			or Users.Email like ''%' + @searchText + '%''
		)
        '
END
    -- user status filter
    if ISNULL(@userStatus, '') <> ''
        set @whereQuery += iif(@whereQuery <> '', ' and ', '') + ' Users.User_Status = ' + cast(@userStatus as nvarchar(10))
	
	set @whereQuery += iif(@whereQuery <> '', ' and ', '') + ' (Users.Is_Archived is null or Users.Is_Archived <> 1) '

    print(@whereQuery)

   

    IF isnull(@includeTotalCount, 0) = 1 and isnull(@isReport, 0) <> 1
BEGIN
        set @query = N'
            select @totalCount = count(1) 
            from Users
            left join UDF_Summary on Users.User_Id = UDF_Summary.User_Id
            ' + @userIdsFilterQuery
            + iif(@whereQuery <> '', ' where ', '') + @whereQuery;
exec sp_executesql @query, N'@totalCount bigint out', @totalCount out
END

DECLARE @includetblSummaryReport BIT
SET @includetblSummaryReport = 1
if isnull(@isReport, 0) <> 1 and @orderBy in (@artifactTimeSpentAlias,@iltPrePostTimeSpentAlias,@iltTimeSpentAlias,@spTimeSpentAlias,@go1TimeSpentAlias,@moocTimeSpentAlias)
begin
    SET @includetblSummaryReport = 0
end

    if @isArtifactAvailable = 1
begin
insert into #tblTimeSpentQueries
(header, column_name, query)
values( @artifactTimeSpentAlias, 'Time_Spent_Artifact', N'
            select user_id, sum(timeSpent) timeSpent
            from 
            (
                select 
                    cast(
                        dbo.MinOfTwo(
                            sum(Learner_Artifact_Analytics.Time_Spent), 
                            1.5 * max(Artifacts.Estimated_Duration_Seconds)
                        ) / 60.0 
                    as decimal(18,2)) as timeSpent,
                    Learner_Artifact_Analytics.User_Id
                from Learner_Artifact_Analytics '
		+ IIF(@includetblSummaryReport = 1,' INNER JOIN #tblSummaryReport on Learner_Artifact_Analytics.User_Id = #tblSummaryReport.User_Id ','')+
                ' inner join Artifacts on Learner_Artifact_Analytics.Artifact_Id = Artifacts.Artifact_Id
                where Learner_Artifact_Analytics.Viewed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
                and Learner_Artifact_Analytics.Viewed_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
                group by Artifacts.Artifact_Id, Learner_Artifact_Analytics.User_Id
            ) as tmp
            group by user_id
        ');
end

insert into #tblTimeSpentQueries
(header, column_name, query)
values( @iltPrePostTimeSpentAlias, 'Time_Spent_ILT_PrePostReads', N'
        select user_id, sum(timeSpent) timeSpent
        from 
        (
            select 
                cast(
                    dbo.MinOfTwo(
                        sum(DATEDIFF(second, Learner_Activity_Analytics.start_time, Learner_Activity_Analytics.end_time)), 
                        (2 * MAX(Activities.Estimated_Duration))
                    ) / 60.0
                as decimal(18,2)) timeSpent,
                Learner_Activity_Analytics.User_Id
            from Learner_Activity_Analytics '
	    + IIF(@includetblSummaryReport = 1,' INNER JOIN #tblSummaryReport on Learner_Activity_Analytics.User_Id = #tblSummaryReport.User_Id ','')+
            ' inner join Module_Activities_Mapping on Module_Activities_Mapping.Activity_ID = Learner_Activity_Analytics.Activity_Id
            inner join Modules on Modules.Module_ID = Module_Activities_Mapping.Module_Id
            inner join Activities on Activities.Activity_ID = Learner_Activity_Analytics.Activity_Id
            where Learner_Activity_Analytics.start_time >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
            and Learner_Activity_Analytics.start_time <= ''' + cast(@toTimePeriod as varchar(100)) + '''
            and Modules.Module_Type = 4 -- ILT
            group by Activities.Activity_Id, Learner_Activity_Analytics.User_Id
        ) tmp
        group by user_id
    ');


insert into #tblTimeSpentQueries
(header, column_name, query)
values( @iltTimeSpentAlias, 'Time_Spent_ILT', N'
        select user_id, sum(timeSpent) timeSpent
        from 
        (
            select 
                cast(SUM(dbo.GetTimeSpentOnModuleByLearner(Module_Audiences.User_Id, Module_Audiences.Module_ID)) as decimal(18,2)) timeSpent,
                Module_Audiences.User_Id
            FROM Module_Audiences '
	    + IIF(@includetblSummaryReport = 1,' INNER JOIN #tblSummaryReport on Module_Audiences.User_Id = #tblSummaryReport.User_Id ','')+
            ' INNER JOIN Modules ON Modules.Module_ID = Module_Audiences.Module_ID
            INNER JOIN Module_Batches on Module_Batches.Module_Id = Module_Audiences.Module_ID 
                AND Module_Batches.Batch_Id = Module_Audiences.Audience_Batch_Id 
            WHERE Modules.Module_Type = 4
            AND Audience_Metadata IS NOT NULL and Audience_Metadata <> ''''
            and Module_Audiences.Is_Complete = 1
            and Module_Batches.Batch_Start_Date >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
            and Module_Batches.Batch_Start_Date <= ''' + cast(@toTimePeriod as varchar(100)) + '''
            group by Modules.Module_Id, Module_Audiences.User_Id
        ) as tmp
        group by user_id
    ');

insert into #tblTimeSpentQueries
(header, column_name, query)
values( @spTimeSpentAlias, 'Time_Spent_SP', N'
        select user_id, sum(timeSpent) timeSpent
        from 
        (
            select
                cast(dbo.MinOfTwo(
                    sum(DATEDIFF(second, Learner_Activity_Analytics.start_time, Learner_Activity_Analytics.end_time)), 
                    2 * MAX(Activities.Estimated_Duration)
                ) / 60.0 as decimal(18,2)) timeSpent,
                Learner_Activity_Analytics.User_Id
            from Learner_Activity_Analytics '
	    + IIF(@includetblSummaryReport = 1,' INNER JOIN #tblSummaryReport on Learner_Activity_Analytics.User_Id = #tblSummaryReport.User_Id ','')+
            ' inner join Module_Activities_Mapping on  Module_Activities_Mapping.Activity_ID = Learner_Activity_Analytics.Activity_Id
            inner join Modules on Modules.Module_ID = Module_Activities_Mapping.Module_Id
            inner join Activities on Activities.Activity_Id = Learner_Activity_Analytics.Activity_Id
            left join Document_Activity_Details on Document_Activity_Details.Activity_Id = Learner_Activity_Analytics.Activity_Id
                and Document_Activity_Details.file_extn=''zip''
                and isnumeric(substring(reverse(Original_File_Url), 4, charindex(''/'', reverse(Original_File_Url)) - 4)) = 1
            where Learner_Activity_Analytics.start_time >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
            and Learner_Activity_Analytics.start_time <= ''' + cast(@toTimePeriod as varchar(100)) + '''
            and Modules.Module_Type=1 -- SP
            and Document_Activity_Details.Activity_Id is null -- ignore go1 courses
            group by Activities.Activity_ID, Learner_Activity_Analytics.User_Id
        ) as tmp
        group by user_id
    ')

    if @isGo1Available = 1
begin
insert into #tblTimeSpentQueries
(header, column_name, query)
values( @go1TimeSpentAlias, 'Time_Spent_Go1', N'
            select user_id, sum(timeSpent) timeSpent
            from 
            (
                select 
                    cast(dbo.MinOfTwo(
                        sum(DATEDIFF(second, Learner_Activity_Analytics.start_time, Learner_Activity_Analytics.end_time)), 
                        2 * MAX(Activities.Estimated_Duration)
                    ) / 60.0 as decimal(18,2)) timeSpent,
                    Learner_Activity_Analytics.User_Id 
                from Learner_Activity_Analytics '
		+ IIF(@includetblSummaryReport = 1,' INNER JOIN #tblSummaryReport on Learner_Activity_Analytics.User_Id = #tblSummaryReport.User_Id ','')+
                ' inner join Module_Activities_Mapping on Learner_Activity_Analytics.Activity_ID = Module_Activities_Mapping.Activity_Id
                inner join Activities ON Activities.Activity_ID = Learner_Activity_Analytics.Activity_Id
                inner join Modules on Modules.Module_ID = Module_Activities_Mapping.Module_Id
                inner join Document_Activity_Details on Document_Activity_Details.Activity_Id = Learner_Activity_Analytics.Activity_Id
                where Learner_Activity_Analytics.start_time >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
                and Learner_Activity_Analytics.start_time <= ''' + cast(@toTimePeriod as varchar(100)) + '''
                and Modules.Module_Type=1 -- SP
                and Document_Activity_Details.file_extn=''zip''
                and isnumeric(substring(reverse(Original_File_Url), 4, charindex(''/'', reverse(Original_File_Url)) - 4)) = 1
                group by Activities.Activity_ID, Learner_Activity_Analytics.User_Id
            ) as tmp
            group by user_id
        ');
end

insert into #tblTimeSpentQueries
(header, column_name, query)
values(@moocTimeSpentAlias, 'Time_Spent_Mooc', N'
        select
            cast(sum(
                case when Module_Audiences.Cumulative_Time_Spent > 0 then
                    dbo.MinOfTwo(Module_Audiences.Cumulative_Time_Spent, 2 * Modules.Module_Est_Time)
                else 
                    (Modules.Module_Est_Time * Module_Audiences.Completion_Percentage) / 100.0
                end
            )
            as decimal(18,2)) timeSpent,
            Module_Audiences.User_Id
        from Module_Audiences '
	+ IIF(@includetblSummaryReport = 1,' INNER JOIN #tblSummaryReport on Module_Audiences.User_Id = #tblSummaryReport.User_Id ','')+
        ' inner join Modules on Modules.Module_ID = Module_Audiences.Module_Id
        where Modules.Module_Type=3 -- MOOC
        and Module_Audiences.Published_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
        and Module_Audiences.Published_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
        group by Module_Audiences.User_Id
    ');

SELECT @udfSummaryColumnWithAlias = ISNULL(@udfSummaryColumnWithAlias + ',','')
    + columnName
	FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' + IIF(ISNULL(@isReport,0) = 0, REPLACE(Field_Name,' ','_'),Field_Name) + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames

SELECT @udfSummaryColumn = ISNULL(@udfSummaryColumn + ',','')
    + columnName
	FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames

    if (not exists(select 1
        from #tblTimeSpentQueries
        where header = @orderBy) and @orderBy != @totalTimeSpentHeaderAlias) or isnull(@isReport, 0) = 1
begin
        set @query = N'
            insert into #tblSummaryReport (User_id) 
            select user_id from (
                select 
                    Users.User_Id, 
					Users.User_Name ' + @userIdHeaderAlias + ',
                    Users.Display_Name ' + @userNameHeaderAlias + ',
                    Users.Email ' + @emailHeaderAlias + ',                 
                    case
                        when Users.User_Status = 1 then
                            ''Active''
                        when Users.User_Status = 2 then
                            ''Inactive''
                        when Users.User_Status = 3 then
                            ''Locked''
                        when Users.User_Status = 4 then
                            ''Guest''
                        else ''Unknown''
                    end as ' + @userStatusAlias + '
                    ' + iif(isnull(@udfSummaryColumnWithAlias, '') <> '', ' , ' + @udfSummaryColumnWithAlias, '') + '
                from users 
                left join UDF_Summary on Users.User_Id = UDF_Summary.User_Id 
                ' + @userIdsFilterQuery +
                + iif(@whereQuery <> '', ' where ', '') + @whereQuery +
                     ' ) tmp ' +
                     iif(@isReport = 1, ' order by ' + IIF((ISNULL(@ColumnEncrytpionEnabled,0) = 1), @userStatusAlias,' [User Name] '),
                         iif(@orderBy = @totalTimeSpentHeaderAlias, '', 'order by [' + IIF((ISNULL(@ColumnEncrytpionEnabled,0) = 1), 'user_id', @orderBy) + '] ' + ISNULL(@orderByType,'asc ') + '
                  OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS
                 FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY'
                                 )
                             )
        exec(@query)
end

    if @orderBy = @totalTimeSpentHeaderAlias
begin
        set @query = N'
            insert into #tblSummaryReport (User_id) 
            select users.user_id 
            from users 
            left join UDF_Summary on Users.User_Id = UDF_Summary.User_Id
            ' + @userIdsFilterQuery +
             + iif(@whereQuery <> '', ' where ', '') + @whereQuery
        exec(@query)
end

    if isnull(@isReport, 0) <> 1 and exists(select 1
        from #tblTimeSpentQueries
        where header = @orderBy)
begin
        set @query = N'
            insert into #tblSummaryReport (user_id, ' + (select column_name
        from #tblTimeSpentQueries
        where header = @orderBy) + ') 
            select users.user_id,  tmp.timeSpent
            from users 
            left join (
                ' + (select query
        from #tblTimeSpentQueries
        where header = @orderBy) + '
            ) tmp on tmp.user_id = users.user_id
            left join UDF_Summary on Users.User_Id = UDF_Summary.User_Id
            ' + @userIdsFilterQuery +
            + iif(@whereQuery <> '', ' where ', '') + @whereQuery +
                         'order by tmp.timeSpent ' + ISNULL(@orderByType,'asc ') + '
            OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS
            FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY'
        exec(@query)
end


    declare @timeSpentQuery nvarchar(max)
    declare @column nvarchar(200) 
	SET @column = (select column_name
    from #tblTimeSpentQueries
    where header = @orderBy)

    --loop through other columns and then update the column values
    declare query_cursor cursor for
select column_name, query
from #tblTimeSpentQueries
where header != @orderBy

    open query_cursor

    fetch next from query_cursor into @column, @timeSpentQuery

    while @@FETCH_STATUS = 0
begin
        set @query = N'
            update t1
                set t1.' + @column + ' = t2.timeSpent
            from #tblSummaryReport t1 
            inner join (
            ' + @timeSpentQuery + '
            ) as t2 on t1.user_id = t2.user_id'

        exec(@query)

        fetch next from query_cursor into @column, @timeSpentQuery
end

CLOSE query_cursor  
DEALLOCATE query_cursor

update #tblSummaryReport
set Total_Time_Spent = ISNULL(Time_Spent_Artifact, 0)
    + ISNULL(Time_Spent_Go1, 0)
    + ISNULL(Time_Spent_ILT, 0)
    + ISNULL(Time_Spent_ILT_PrePostReads, 0)
    + ISNULL(Time_Spent_Mooc, 0)
    + ISNULL(Time_Spent_SP, 0)

    set @query = N'
        select 
            ' + iif(isnull(@includeTotalCount, 0) = 1 and isnull(@isReport, 0) <> 1, cast(@totalCount as nvarchar(200)) + ' as TotalCount,', '') + '
            Users.User_Name ' + @userIdHeaderAlias + ',
            Users.Display_Name ' + @userNameHeaderAlias + ',
            Users.Email ' + @emailHeaderAlias + ',
            case
                when Users.User_Status = 1 then
                    ''Active''
                when Users.User_Status = 2 then
                    ''Inactive''
                when Users.User_Status = 3 then
                    ''Locked''
                when Users.User_Status = 4 then
                    ''Guest''
                else ''Unknown''
            end as ' + @userStatusAlias + ',
            ' + iif(@isArtifactAvailable = 1, '#tblSummaryReport.Time_Spent_Artifact ' + @artifactTimeSpentAlias + ',', '') + '
            #tblSummaryReport.Time_Spent_ILT_PrePostReads ' + @iltPrePostTimeSpentAlias + ',
            #tblSummaryReport.Time_Spent_ILT ' + @iltTimeSpentAlias + ',
            #tblSummaryReport.Time_Spent_SP ' + @spTimeSpentAlias + ',
             ' + iif(@isGo1Available = 1, '#tblSummaryReport.Time_Spent_Go1 ' + @go1TimeSpentAlias + ',', '') + '
            #tblSummaryReport.Time_Spent_Mooc ' + @moocTimeSpentAlias + ',
            #tblSummaryReport.Total_Time_Spent ' + @totalTimeSpentHeaderAlias + '
            ' + iif(isnull(@udfSummaryColumnWithAlias, '') <> '', ' , ' + @udfSummaryColumnWithAlias, '') + '
        from Users
        inner join #tblSummaryReport on #tblSummaryReport.User_Id = Users.User_Id
        left join UDF_Summary on Users.User_Id = UDF_Summary.User_Id
        ' + @userIdsFilterQuery +
        + iif(@orderBy = @totalTimeSpentHeaderAlias,
              ' order by #tblSummaryReport.Total_Time_Spent ' + ISNULL(@orderByType,'asc ') + '
            OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS
            FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY'
                     , iif(@isReport = 1, ' order by '+IIF((ISNULL(@ColumnEncrytpionEnabled,0) = 1), @spTimeSpentAlias  ,' [User Name] '), ''))

SET @query = IIF(ISNULL(@outputColumnNames, '') <> '' , ' select ' + @outputColumnNames +' from ('+ @query +') as U ', @query)
    exec(@query)
END
GO

---- End of Script 54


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

--DROP TABLE IF EXISTS #tblUserSessionDetails
--DROP TABLE IF EXISTS #tblUserIds
--DROP TABLE IF EXISTS #tblFilteredUserIds

DECLARE @UdfSummaryColumnName AS NVARCHAR(MAX)
DECLARE @Query AS NVARCHAR(MAX)
DECLARE @totalCount INT
DECLARE @ColumnEncrytpionEnabled BIT
SET @ColumnEncrytpionEnabled = (SELECT JSON_VALUE(Setting_Value,'$.piiDataEncyrpted') From Application_Settings Where Setting_Id = 41)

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
exec FilterUserIds null,@managerId,@managerTypeId,null,null,@adminUserId,null,null,null,null,null,null,null,1,@searchText,null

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
IF(ISNULL(@ColumnEncrytpionEnabled,0) = 1)
BEGIN
	IF @orderBy in ('UserName','UserFullName','Email')
	BEGIN
		SET @orderBy = 'TimeSpent'
	END
END
IF @fetchTotalCount = 1 and @offset = 0
BEGIN
	SET @totalCount =
	(
		select COUNT(DISTINCT User_Sessions_View.User_Id) from Users
		inner join User_Sessions_View on Users.User_Id = User_Sessions_View.User_Id
		inner join #tblFilteredUserIds on User_Sessions_View.User_Id = #tblFilteredUserIds.User_Id
		where Login_Time >= @startTime and Login_Time <= @endTime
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
			Display_Name as UserFullName,
			case when User_Status = 1 then ''Active'' when User_Status = 2 then ''Inactive'' when User_Status = 3 then ''Locked'' else ''Active'' end as UserStatus
			from
			Users
			inner join User_Sessions_View on Users.User_Id = User_Sessions_View.User_Id
			inner join #tblFilteredUserIds on User_Sessions_View.User_Id = #tblFilteredUserIds.User_Id
			where Login_Time >= ''' + cast(@startTime as varchar(100)) + ''' and Login_Time <= ''' + cast(@endTime as varchar(100)) + '''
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
			Display_Name as UserFullName,
			' + @UdfSummaryColumnName + '
			from
			Users
			inner join User_Sessions_View on Users.User_Id = User_Sessions_View.User_Id
			inner join #tblFilteredUserIds on User_Sessions_View.User_Id = #tblFilteredUserIds.User_Id
			left join UDF_Summary on Users.User_Id = UDF_Summary.User_Id
			where Login_Time >= ''' + cast(@startTime as varchar(100)) + ''' and Login_Time <= ''' + cast(@endTime as varchar(100)) + '''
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
		User_Sessions_View.User_Id,'
		+ IIF(@orderBy = 'TimeSpent','SUM(DATEDIFF(MINUTE,Login_Time,Logout_Time)) as TimeSpent','') +
		+ IIF(@orderBy = 'Webcount','COUNT(case when LOWER(Browser_Details) not like ''%disprzapp%'' then 1 else null end) as Webcount','') +
		+ IIF(@orderBy = 'Appcount','COUNT(case when LOWER(Browser_Details) like ''%disprzapp%'' then 1 else null end) as Appcount','') + '
		from
		User_Sessions_View
		inner join Users on User_Sessions_View.User_Id = Users.User_Id
		inner join #tblFilteredUserIds on User_Sessions_View.User_Id = #tblFilteredUserIds.User_Id
		where Login_Time >= ''' + cast(@startTime as varchar(100)) + ''' and Login_Time <= ''' + cast(@endTime as varchar(100)) + '''
		group by User_Sessions_View.User_Id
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
	User_Sessions_View.User_Id
	from
	User_Sessions_View
	inner join Users on User_Sessions_View.User_Id = Users.User_Id
	inner join #tblFilteredUserIds on User_Sessions_View.User_Id = #tblFilteredUserIds.User_Id
	where Login_Time >= ''' + cast(@startTime as varchar(100)) + ''' and Login_Time <= ''' + cast(@endTime as varchar(100)) + '''
	group by User_Sessions_View.User_Id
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
User_Sessions_View.User_Id,
SUM(DATEDIFF(MINUTE,Login_Time,Logout_Time)),
COUNT(case when LOWER(Browser_Details) not like '%disprzapp%' then 1 else null end),
COUNT(case when LOWER(Browser_Details) like '%disprzapp%' then 1 else null end),
null
from
User_Sessions_View
inner join #tblUserIds on User_Sessions_View.User_Id = #tblUserIds.User_Id
where Login_Time >= @startTime and Login_Time <= @endTime
group by User_Sessions_View.User_Id


update #tblUserSessionDetails set LastLoginTime =
(
	select MAX(Login_Time) from User_Sessions_View where User_Id = #tblUserSessionDetails.User_Id
)


SET @Query = N'
select '
+ IIF(ISNULL(@fetchTotalCount,0) = 1 and @offset = 0, cast(@totalCount as varchar(10)) + ' as TotalCount,','')
+ IIF(ISNULL(@isReport,0) = 0, 'Users.User_Id as userId,','') + '
Display_Name as ' + IIF(ISNULL(@isReport,0) = 0, 'userFullName','[User Name]') + ',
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
' + IIF(ISNULL(@isReport, 0) = 0, 'ORDER BY [' + ISNULL(@orderBy,'userFullName') + '] '  + ISNULL(@orderByType,'Asc')  + IIF(ISNULL(@ColumnEncrytpionEnabled,0) = 1,'',IIF(@orderBy not in ('userFullName','User Name'), ',userFullName ',''))+ '', '')


EXEC(@Query)

END

GO
---- End of Script 55


CREATE OR ALTER  PROCEDURE GetLoginAnalyticsOfAllUser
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

--DROP TABLE IF EXISTS #tblUserSessionDetails
--DROP TABLE IF EXISTS #tblUserIds
--DROP TABLE IF EXISTS #tblFilteredUserIds
--DROP TABLE IF EXISTS #tblTempSessionsTable

DECLARE @UdfSummaryColumnName AS NVARCHAR(MAX)
DECLARE @Query AS NVARCHAR(MAX)
DECLARE @totalCount INT

SET @timezoneOffsetInMins = @timezoneOffsetInMins * -1
DECLARE @ColumnEncrytpionEnabled BIT
SET @ColumnEncrytpionEnabled = (SELECT JSON_VALUE(Setting_Value,'$.piiDataEncyrpted') From Application_Settings Where Setting_Id = 41)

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

CREATE TABLE #tblTempSessionsTable
(
	userId INT,
	Login_Time DATETIME,
	UserStatus NVARCHAR(100)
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
	SELECT User_Id FROM dbo.GetAllAllowedUserIdsForAdminAccess(@adminUserId)

DECLARE @allowedUserCount INT = (SELECT COUNT(user_Id) FROM #tblFilteredUserIds);

IF(@allowedUserCount = 0)
BEGIN
insert into #tblFilteredUserIds
  SELECT DISTINCT User_ID from User_Sessions_View where Login_Time >= @startTime and Login_Time <= @endTime
  UNION ALL
  SELECT DISTINCT User_ID from User_Sessions_DELETED where Login_Time >= @startTime and Login_Time <= @endTime
END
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
IF(ISNULL(@ColumnEncrytpionEnabled,0) = 1)
BEGIN
	IF @orderBy in ('UserName','UserFullName','Email')
	BEGIN
		SET @orderBy = 'UserId'
	END
END
IF @fetchTotalCount = 1 and @offset = 0
BEGIN
	SET @totalCount =
	(
		select COUNT(DISTINCT User_Sessions_View.User_Id) from Users
		inner join User_Sessions_View on Users.User_Id = User_Sessions_View.User_Id
		inner join #tblFilteredUserIds on User_Sessions_View.User_Id = #tblFilteredUserIds.User_Id
		where Login_Time >= @startTime and Login_Time <= @endTime
	) 
	+ 
	(
		select COUNT(DISTINCT User_Sessions_DELETED.User_Id) from Users_DELETED
		inner join User_Sessions_DELETED on Users_DELETED.User_Id = User_Sessions_DELETED.User_Id
		inner join #tblFilteredUserIds on User_Sessions_DELETED.User_Id = #tblFilteredUserIds.User_Id
		where Login_Time >= @startTime and Login_Time <= @endTime
	)
END
SET @Query = N'

INSERT INTO #tblTempSessionsTable
select
DISTINCT Users.User_Id as userId,
'+IIF(@orderBy = 'LastLoginTime','User_Sessions_View.Login_Time,',''''',')+'
case when User_Status = 1 then ''Active'' when User_Status = 2 then ''Inactive'' when User_Status = 3 then ''Locked'' else ''Active'' end as UserStatus
from
Users
inner join User_Sessions_View on Users.User_Id = User_Sessions_View.User_Id
inner join #tblFilteredUserIds on User_Sessions_View.User_Id = #tblFilteredUserIds.User_Id
where Login_Time >= '''+ cast(@startTime as varchar(100)) + ''' and Login_Time <= ''	' + cast(@endTime as varchar(100)) + '''

UNION ALL

select
DISTINCT Users_DELETED.User_Id as userId,
'+IIF(@orderBy = 'LastLoginTime','User_Sessions_DELETED.Login_Time,',''''',')+'
case when User_Status = 1 then ''Active'' when User_Status = 2 then ''Inactive'' when User_Status = 3 then ''Locked'' else ''Active'' end as UserStatus
from
Users_DELETED
inner join User_Sessions_DELETED on Users_DELETED.User_Id = User_Sessions_DELETED.User_Id
inner join #tblFilteredUserIds on User_Sessions_DELETED.User_Id = #tblFilteredUserIds.User_Id
where Login_Time >= '''+ cast(@startTime as varchar(100)) + ''' and Login_Time <= ''' + cast(@endTime as varchar(100)) + ''''

IF @orderBy not in ('TimeSpent','Webcount','Appcount','LastLoginTime') and  ISNULL(@isReport,0) = 0
BEGIN
	IF @orderBy in ('UserName','UserFullName','UserStatus')
	BEGIN
		DECLARE @columnName NVARCHAR(MAX) = null
		IF @orderBy = 'UserName'
			SET @columnName = 'User_Name'
		ELSE IF @orderBy = 'UserFullName'
			SET @columnName = 'Display_Name'
		ELSE IF @orderBy = 'UserStatus'
			SET @columnName = 'User_Status'
		SET @Query = N'
		insert into #tblUserIds
		select userId from
		(
			select DISTINCT userId,
			'+ @columnName + '[' + ISNULL(@orderBy,'userFullName') + '] 
			from 
			Users
			inner join #tblTempSessionsTable on #tblTempSessionsTable.userId = Users.User_Id
			ORDER BY [' + ISNULL(@orderBy,'userFullName') + '] '  + ISNULL(@orderByType,'Asc')  + '
			OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS
			FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY
		)a
		'

		EXEC(@Query)
	END
	ELSE IF @orderBy = 'UserId'
	BEGIN
		SET @Query = N'
		insert into #tblUserIds
		select userId from
		(
			select DISTINCT userId from #tblTempSessionsTable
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
			select * from #tblTempSessionsTable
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
	select userId from
	(
		select * from #tblTempSessionsTable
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
	select userId from #tblTempSessionsTable
	ORDER BY Login_Time '  + ISNULL(@orderByType,'Asc')  + '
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
	UNION ALL
	select Users_DELETED.User_Id from Users_DELETED
	inner join #tblFilteredUserIds on Users_DELETED.User_Id = #tblFilteredUserIds.User_Id
END

insert into #tblUserSessionDetails
select
User_Sessions_View.User_Id,
SUM(DATEDIFF(MINUTE,Login_Time,Logout_Time)),
COUNT(case when LOWER(Browser_Details) not like '%disprzapp%' then 1 else null end),
COUNT(case when LOWER(Browser_Details) like '%disprzapp%' then 1 else null end),
MAX(Login_Time) as LastLoginTime
from
User_Sessions_View
inner join #tblUserIds on User_Sessions_View.User_Id = #tblUserIds.User_Id
where Login_Time >= @startTime and Login_Time <= @endTime
group by User_Sessions_View.User_Id

UNION ALL

select
User_Sessions_DELETED.User_Id,
SUM(DATEDIFF(MINUTE,Login_Time,Logout_Time)),
COUNT(case when LOWER(Browser_Details) not like '%disprzapp%' then 1 else null end),
COUNT(case when LOWER(Browser_Details) like '%disprzapp%' then 1 else null end),
MAX(Login_Time) as LastLoginTime
from
User_Sessions_DELETED
inner join Users_DELETED on User_Sessions_DELETED.User_Id = Users_DELETED.User_Id
inner join #tblUserIds on User_Sessions_DELETED.User_Id = #tblUserIds.User_Id
where Login_Time >= @startTime and Login_Time <= @endTime
group by User_Sessions_DELETED.User_Id


SET @Query = N'
select '
+ IIF(ISNULL(@fetchTotalCount,0) = 1 and @offset = 0, cast(@totalCount as varchar(10)) + ' as TotalCount,','')
+ IIF(ISNULL(@isReport,0) = 0, 'Users.User_Id as userId,','') + '
Display_Name as ' + IIF(ISNULL(@isReport,0) = 0, 'userFullName','[User Name]') + ',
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
left join UDF_Summary on Users.User_Id = UDF_Summary.User_Id ' +
' UNION ALL 
select '
+ IIF(ISNULL(@fetchTotalCount,0) = 1 and @offset = 0, cast(@totalCount as varchar(10)) + ' as TotalCount,','')
+ IIF(ISNULL(@isReport,0) = 0, 'Users_DELETED.User_Id as userId,','') + '
Display_Name as ' + IIF(ISNULL(@isReport,0) = 0, 'userFullName','[User Name]') + ',
User_Name as ' + IIF(ISNULL(@isReport,0) = 0, 'userName','[User Id]') + ',
''Deleted'' as ' + IIF(ISNULL(@isReport,0) = 0, 'userStatus','[User Status]') + ',
TimeSpent as ' + IIF(ISNULL(@isReport,0) = 0, 'TimeSpent','[Time Spent (in mins)]') + ',
Webcount as ' + IIF(ISNULL(@isReport,0) = 0, 'Webcount','[# Web sign-ins]') + ',
Appcount as ' + IIF(ISNULL(@isReport,0) = 0, 'Appcount','[# App sign-ins]') + ',
CAST(SWITCHOFFSET(LastLoginTime,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME) as ' + IIF(ISNULL(@isReport,0) = 0, 'LastLoginTime','[Recent Login Date]') + ',
' + @UdfSummaryColumnName + '
from
Users_DELETED
inner join #tblUserSessionDetails on Users_DELETED.User_Id = #tblUserSessionDetails.User_Id
left join UDF_Summary on Users_DELETED.User_Id = UDF_Summary.User_Id
' + IIF(ISNULL(@isReport, 0) = 0 , 'ORDER BY [' + ISNULL(@orderBy, 'userFullName') + '] ' + ISNULL(@orderByType, 'Asc')   + IIF(ISNULL(@ColumnEncrytpionEnabled,0) = 1,'',IIF(@orderBy not in ('userFullName','User Name'), ',userFullName ','')) + '', '')


EXEC(@Query)

END

GO
---- End of Script 56


CREATE OR ALTER PROCEDURE [dbo].[GetModuleActivityAnalytics]
(
    @moduleId INT
)
AS

BEGIN

    -- DROP TABLE IF EXISTS #tblActivityScore
    -- DROP TABLE IF EXISTS #tblActityGroup
    -- DROP TABLE IF EXISTS #tblFilterActivityGroup
	DECLARE @ColumnEncrytpionEnabled NVARCHAR(50)
	SET @ColumnEncrytpionEnabled = (SELECT JSON_VALUE(Setting_Value,'$.piiDataEncyrpted') From Application_Settings Where Setting_Id = 41)

    DECLARE @Query AS NVARCHAR(MAX)
    DECLARE @UdfSummaryColumnName AS NVARCHAR(MAX)
    DECLARE @includeScoreColumn AS BIT
	DECLARE @includeResultColumn AS BIT

    SELECT @UdfSummaryColumnName = ISNULL(@UdfSummaryColumnName + ',','')
    + columnName
    FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' +  Field_Name + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames

    CREATE TABLE #tblActivityScore
	(
		User_Id INT,
		Activity_Id INT,
		Activity_Score NVARCHAR(50),
		Activity_Result NVARCHAR(50)
	)

    CREATE TABLE #tblActityGroup
	(
		User_Id int,
		Activity_Id INT,
		groupId nvarchar(50),
		languageCode nvarchar(50),
		status nvarchar(50),
		priority int
	)

	CREATE TABLE #tblFilterActivityGroup
	(
		User_Id int,
		groupId nvarchar(50),
		activityStatus nvarchar(50),
		Activity_Id INT,
		languageCode nvarchar(50)

	)

    INSERT INTO #tblActivityScore
		SELECT Module_Audiences.User_Id,
		Module_Activities_Mapping.Activity_Id,
		Activity_Score,
		IIF(Activity_Type_ID = 2,null,Activity_Result) from Module_Audiences join Module_Activities_Mapping 
		on Module_Audiences.Module_Id = Module_Activities_Mapping.Module_Id 
		join Activities on Activities.Activity_ID = Module_Activities_Mapping.Activity_ID
		join Learner_Activity_Completion on Learner_Activity_Completion.Activity_ID = Module_Activities_Mapping.Activity_ID and Module_Audiences.User_Id = Learner_Activity_Completion.User_Id
		where (Activity_Score is not null or Activity_Result is not null) and Module_Audiences.Module_ID = @moduleId

    IF(select count(Activity_Result) from #tblActivityScore) > 0
	BEGIN
		set @includeResultColumn = 1
	END

	IF(select count(Activity_Score) from #tblActivityScore) > 0
	BEGIN
		set @includeScoreColumn = 1
	END

  	DECLARE @totalTimeSpent As Nvarchar(max) 
	SET @totalTimeSpent = 'sum(DATEDIFF(second, Learner_Activity_Analytics.start_time, Learner_Activity_Analytics.end_time))'

    
    INSERT INTO #tblActityGroup
		SELECT ma.User_Id, mam.Activity_Id,
		JSON_VALUE(mam.Mapping_Meta_Data,'$.groupId') as groupId,
		JSON_VALUE(mam.Mapping_Meta_Data,'$.contentLanguage') as languageCode,
		CASE 
			WHEN lac.User_Id IS NOT NULL
				THEN 
				'Completed'
			WHEN lac.User_Id IS NULL AND laa.User_Id IS NOT NULL
				THEN 'In-Progress'
			WHEN lac.User_Id IS NULL and laa.User_Id IS NULL
				THEN 'Not Started' 
			end as status,
			CASE 
			WHEN lac.User_Id IS NOT NULL THEN 1
			WHEN lac.User_Id IS NULL AND laa.User_Id IS NOT NULL THEN 2
			WHEN lac.User_Id IS NULL and laa.User_Id IS NULL THEN 3 
			end as priority
		from Module_Audiences ma
		JOIN Module_Activities_Mapping mam on ma.Module_ID = mam.Module_ID
		LEFT JOIN Learner_Activity_Completion lac on mam.Activity_ID = lac.Activity_Id and ma.User_Id = lac.User_Id
		LEFT JOIN Learner_Activity_Analytics laa on mam.Activity_ID = laa.Activity_Id and ma.User_Id = laa.User_Id
		AND lac.User_Id IS NULL
		WHERE ma.Module_ID = @moduleId
		order by ma.User_Id

	INSERT INTO #tblFilterActivityGroup
		SELECT User_Id,groupId,
	(
		select top 1 status from #tblActityGroup where User_Id = ta.User_Id and groupId = ta.groupId order by priority
		) 
		as activityStatus,
		(
		select top 1 Activity_Id from #tblActityGroup where User_Id = ta.User_Id and groupId = ta.groupId order by priority
		)
		AS Activity_Id,
		(
		select top 1 languageCode from #tblActityGroup where User_Id = ta.User_Id and groupId = ta.groupId order by priority
		)AS languageCode
		FROM #tblActityGroup ta
		GROUP BY User_Id, groupId

    SET @Query = N'
        WITH cteAllowedDurationForActivity AS(
            SELECT Activity_Id,allowedDuration
            FROM Activities
            CROSS APPLY OPENJSON(Activity_Meta_Information, '+ '''$''' +') 
            WITH (allowedDuration int ' + '''$.allowedDuration'''+')
            WHERE Activity_Type_Id = 3 and Activity_Meta_Information != ''''
		)
        select 
        Display_Name as [userFullName],
        User_Name as [userName],
        Users.User_Id as [userId],
        Activity_Name as [activityName],
        Activity_Type_ID as [activityType],
        activityStatus as [status],
        Module_Activities_Mapping.Activity_Id,
         (
            select MIN(Start_Time)
            from Learner_Activity_Analytics 
            where Learner_Activity_Analytics.Activity_Id = Learner_Activity_Completion.Activity_Id and Learner_Activity_Analytics.User_Id = Learner_Activity_Completion.User_Id 
        ) as [startedon],
        Learner_Activity_Completion.Completed_On as [completedon],
        Learner_Activity_Completion.Is_Complete as [iscomplete],
        cast(Estimated_Duration / 60.0 as decimal(18,2)) as [activityDuration],
        (select cast(
            case when Activity_Type_Id = 3 and ' + @totalTimeSpent + ' != '''' and (select allowedDuration from cteAllowedDurationForActivity where Activity_Id = Module_Activities_Mapping.Activity_Id) != -1
                then dbo.MinOfTwo(
                    (select allowedDuration from cteAllowedDurationForActivity where Activity_Id = Module_Activities_Mapping.Activity_Id),
                    dbo.MinOfTwo(
                        ' + @totalTimeSpent + ', 
                        (2 * Estimated_Duration)
                        ) / 60.0
                    )
            when ' + @totalTimeSpent + ' != ''''
                then dbo.MinOfTwo(
                    ' + @totalTimeSpent + ', 
                    (2 * Estimated_Duration)
                ) / 60.0
            else
                null
            end
            as decimal(18,2)) from Learner_Activity_Analytics
            WHERE Learner_Activity_Analytics.Activity_Id = Module_Activities_Mapping.Activity_Id
            AND  Learner_Activity_Analytics.User_Id = Module_Audiences.User_Id)  
        as timeSpent,
        JSON_VALUE(Mapping_Meta_Data,''$.contentLanguage'') as languageCode,
        ' + IIF(@includeScoreColumn = 1 ,'#tblActivityScore.Activity_Score as score,','') + '
        ' + IIF(@includeResultColumn = 1,'#tblActivityScore.Activity_Result as result,','') + '
        ' + @UdfSummaryColumnName + '
        from Module_Audiences 
        join Users on Module_Audiences.User_Id = Users.User_Id
        join Module_Activities_Mapping on Module_Audiences.Module_ID = Module_Activities_Mapping.Module_ID
        join #tblFilterActivityGroup on #tblFilterActivityGroup.User_Id = Module_Audiences.User_Id and #tblFilterActivityGroup.Activity_Id = Module_Activities_Mapping.Activity_Id
        join Activities on Activities.Activity_ID = Module_Activities_Mapping.Activity_ID
        left join Learner_Activity_Completion on Learner_Activity_Completion.Activity_ID = Module_Activities_Mapping.Activity_ID and  Learner_Activity_Completion.User_Id = Users.User_Id
        left join #tblActivityScore on #tblActivityScore.Activity_ID = Module_Activities_Mapping.Activity_ID and #tblActivityScore.User_Id = Users.User_Id
        left join UDF_Summary on Users.User_Id = UDF_Summary.User_Id
        where Module_Audiences.Module_ID = ' + cast(@moduleId as nvarchar(max))+ ' order by '+IIF('true'=@ColumnEncrytpionEnabled,'',' [UserFullName], ')+' [activityName]'

    EXEC(@Query)

END
Go

---- End of Script 57


/****** Object:  StoredProcedure [dbo].[GetModuleAnalyticsReport]    Script Date: 1/6/2022 12:01:00 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER OFF
GO

--DIS-3538 Modified Procedure to consider timezoneoffset for valid and issued on
--END


--DIS--3323 Audience Analytics adding User Status Column and ability to Filter by this field
--START

CREATE OR ALTER PROCEDURE [dbo].[GetModuleAnalyticsReport]
(
    -- Add the parameters for the stored procedure here
    @moduleId int,
	@details bit,
	@adminUserId INT = -1,

	--pagination Parameters
	@limit INT = 50,
	@offset INT = 0,

	--Sorting Parameters
	@sortBy NVARCHAR(200) = 'username',
	@sortDirection NVARCHAR(10) = 'ASC',

	--User Filter Parameters
	@firstname NVARCHAR(200) = null,
	@lastname NVARCHAR(200) = null,
	@userId NVARCHAR(200) = null,
	@email NVARCHAR(200) = null,
	@searchString NVARCHAR(MAX) = null,
	@udfFilters NVARCHAR(MAX) = null,

	--Status filter
	@status INT = -1,
	@userStatus INT = 0
)
AS
BEGIN

	--Local variable
	DECLARE @Query AS NVARCHAR(MAX)
	DECLARE @TableCreateColumns AS NVARCHAR(MAX)
	DECLARE @ColumnName AS NVARCHAR(MAX)
	DECLARE @whereQuery NVARCHAR(MAX)
	DECLARE @udfFilterQuery NVARCHAR(MAX)
	DECLARE @countQuery NVARCHAR(MAX)
	DECLARE @allowedUserIdsForAdminAccessCount INT 
	DECLARE @ColumnEncrytpionEnabled NVARCHAR(50)
	SET @ColumnEncrytpionEnabled = (SELECT JSON_VALUE(Setting_Value,'$.piiDataEncyrpted') From Application_Settings Where Setting_Id = 41)

	CREATE TABLE #tblTotalCount
	(
		TotalCount INT,
		CompletedCount INT,
		InProgressCount INT,
		NotStartedCount INT
	)

	CREATE TABLE #tblUserIds
	(
		UserId INT
	)

    -- Insert statements for procedure here
	INSERT INTO #tblUserIds
	SELECT User_Id FROM Module_Audiences WHERE User_Id in (SELECT User_Id FROM dbo.GetAllowedUserIdsForAdminAccess(@adminUserId))

	IF NOT EXISTS (SELECT 1 FROM #tblUserIds)
	BEGIN
		INSERT INTO #tblUserIds
		SELECT User_Id 
		FROM Module_Audiences
		WHERE Module_Id = @moduleId
	END

	DECLARE @ModuleAttributeColumns as NVARCHAR(MAX)
	SELECT @ModuleAttributeColumns = COALESCE(@ModuleAttributeColumns + ', ','') + QUOTENAME(Attribute_Name)
    FROM
        (SELECT DISTINCT Attribute_Name
         FROM Module_Attribute_Definitions as mad 
		 join Module_Attribute_Values as mav 
		 on mad.Attribute_Id = mav.Attribute_Id
		 where mav.Module_Id = @moduleId
        ) AS B

	CREATE TABLE #tblModuleAttributes
	(
		Module_Id INT
	);

	DECLARE @TableAttributeColumns NVARCHAR(MAX);

	SELECT @TableAttributeColumns= ISNULL(@TableAttributeColumns + ',','') 
       + columnName
		FROM (SELECT DISTINCT QUOTENAME(Attribute_Name) + ' NVARCHAR(300)' AS columnName FROM Module_Attribute_Definitions AS mad 
		JOIN Module_Attribute_Values AS mav ON mad.Attribute_Id = mav.Attribute_Id
		WHERE mav.Module_Id = @moduleId) AS columnNames

	SET @Query = 'ALTER TABLE #tblModuleAttributes ADD ' + @TableAttributeColumns
	EXEC(@query)
	IF @ModuleAttributeColumns <> ''
		BEGIN
			SET @Query = 'INSERT INTO #tblModuleAttributes
					SELECT  *
					 FROM 
					 (SELECT Module_Attribute_Values.Module_Id,
					 Module_Attribute_Definitions.Attribute_Name,
					 Module_Attribute_Values.Attribute_Value
					  FROM Module_Attribute_Definitions
					  join Module_Attribute_Values on Module_Attribute_Values.Attribute_Id = Module_Attribute_Definitions.Attribute_Id
					  where Module_Attribute_Values.Module_Id = ' + cast(@moduleId as varchar(10)) + ' 
					 ) as PivotData
					 PIVOT
					 (
						MIN(Attribute_Value)
						FOR Attribute_Name IN (' + @ModuleAttributeColumns + ')
					 ) AS PivotResult'
		EXEC(@Query)
	END


	SELECT @ColumnName= ISNULL(@ColumnName + ',','') + QUOTENAME(Field_Name)
	FROM (SELECT DISTINCT Field_Name,Field_Id FROM Organisation_Meta_Data_Definitions) AS columnNames ORDER BY Field_Id

	SELECT @TableCreateColumns = ISNULL(@TableCreateColumns + ',','')  + QUOTENAME(Field_Name) + ' NVARCHAR(500) '
	FROM (SELECT DISTINCT Field_Name,Field_Id FROM Organisation_Meta_Data_Definitions) AS columnNames ORDER BY Field_Id
    
	CREATE TABLE #tblUserUDFs
	(
		[userid] int,
		[userstatus] int
	)

	SET @Query = 'ALTER TABLE #tblUserUDFs ADD ' + @TableCreateColumns
	EXEC(@Query)

	SET @Query = N'
		INSERT INTO #tblUserUDFs
		SELECT * FROM 
		(
			SELECT 	u.User_Id as [userid],
					u.User_Status as [userstatus],
					omdd.Field_Name as fieldId,
					case when lower(Field_Type) = ''string'' then umd.Field_Value else List_Item_Value end as fieldValue
			FROM Users u
			left join User_Meta_Data umd on u.User_Id = umd.User_Id
			left join Organisation_Meta_Data_Definitions omdd on umd.Field_Id = omdd.Field_Id
			left join User_Defined_Fields_List_Master 
				on umd.Field_Id = User_Defined_Fields_List_Master.Field_Id 
				and umd.Field_Value = cast(User_Defined_Fields_List_Master.List_Item_Id as nvarchar(500))
			WHERE u.User_Id in (SELECT UserId from #tblUserIds)
		) as UserDetails
		PIVOT 
		(
		MAX(fieldValue) FOR fieldId in (' + @ColumnName + ')
		) as PivotTable
	'
	EXEC(@Query)

	SET @whereQuery = ' '
	SET @udfFilterQuery = ' '

	SET @searchString = RTRIM(LTRIM(ISNULL(@searchString, '')))
	SET @firstname = RTRIM(LTRIM(ISNULL(@firstname, '')))
	SET @lastname = RTRIM(LTRIM(ISNULL(@lastname, '')))
	SET @userId = RTRIM(LTRIM(ISNULL(@userId, ''))) 
	SET @email = RTRIM(LTRIM(ISNULL(@email, '')))
	IF('true' = @ColumnEncrytpionEnabled)
	BEGIN
	if @searchString = ''
		BEGIN
			if @firstname <> '' 
				SET @whereQuery += ' and first_name = ''' + @firstname + ''''

			if @lastname <> '' 
				SET @whereQuery += ' and last_name = ''' + @lastname + ''''

			if @userId <> '' 
				SET @whereQuery += ' and user_name = ''' + @userId + ''''

			if  @email <> '' 
				SET @whereQuery += ' and email = ''' + @email + ''''
		END

		ELSE
			SET @whereQuery += ' and ( first_name = ''' + @searchString + '''' +'
				or last_name = ''' + @searchString + '''' +'
				or user_name = ''' + @searchString + '''' +'
				or email like = ''' + @searchString + '''' 
	END
	ELSE
	BEGIN
		if @searchString = ''
		BEGIN
			if @firstname <> '' 
				SET @whereQuery += ' and first_name like ''%' + @firstname + '%'' '

			if @lastname <> '' 
				SET @whereQuery += ' and last_name like ''%' + @lastname + '%'' '

			if @userId <> '' 
				SET @whereQuery += ' and user_name like ''%' + @userId + '%'' '

			if  @email <> '' 
				SET @whereQuery += ' and email like ''%' + @email + '%'' '
		END

		ELSE
			SET @whereQuery += ' and ( first_name like ''%' + @searchString + '%'' 
				or last_name like ''%' + @searchString + '%'' 
				or user_name like ''%' + @searchString + '%'' 
				or email like ''%' + @searchString + '%'' ) '
	END
	if @userStatus <> 0
		SET @whereQuery += ' and user_status = ' + cast(@userStatus as varchar(10)) + ' '

	SET @Query = 
	N'
	select 
			Users.Display_Name as [userfullname],
			Users.User_Name as [username],
			* from
	(
		select *,
			case 
				when (iscomplete = 1 and completedon is not null) then 
					''Completed''
				when (iscomplete = 0 and (completionpercentage > 0 or (moduletype = 1 and startedon is not null))) then 
					''In Progress''
				else
					''Not Started''
			end as [status]
		from 
		(
			select 
				#tblUserUDFs.*,
				Published_On as [enrolledon],
				Enrollment_Type as [enrollmenttype], 
				Completion_Due_Date as [moduleduedate],
				case when Modules.Module_Type = 1 then
				(
					select MIN(Start_Time) from Learner_Activity_Analytics
					INNER JOIN Module_Activities_Mapping ON Learner_Activity_Analytics.Activity_Id = Module_Activities_Mapping.Activity_Id
					WHERE Module_Activities_Mapping.Module_Id = Modules.Module_Id
					AND Learner_Activity_Analytics.User_Id = Module_Audiences.User_Id 
				)
				else
					null
				end as [startedon],
				Completed_On as [completedon],
				Completion_Percentage [completionpercentage],
				Is_Complete as [iscomplete],
				Modules.Module_Type as [moduletype]'
				+ IIF(@ModuleAttributeColumns <> '', ',' + @ModuleAttributeColumns,'') + '
			from Module_Audiences
			inner join Modules on Module_Audiences.Module_Id = Modules.Module_Id
			inner join Users on Module_Audiences.User_Id = Users.User_Id
			inner join #tblUserUDFs on #tblUserUDFs.UserId = Users.User_Id
			LEFT JOIN #tblModuleAttributes on Module_Audiences.Module_Id = #tblModuleAttributes.Module_Id
			where Module_Audiences.Module_Id = ' + cast(@moduleId as varchar(10)) + '
			' + @whereQuery + '
		) as subquery
	) as sourcetable
	INNER JOIN Users ON Users.User_Id = sourcetable.userid
	WHERE 1=1 
	'


	if @udfFilters is not null and ISJSON(@udfFilters) = 1
	BEGIN
		SET @udfFilterQuery = (
			select string_agg(whereclause, ' and ')
			from (
				select
					concat( '[', Field_Name, '] in ( ', 
						string_agg(
							'''' + list_item_value + '''', ','
						) 
					, ') ') whereclause,
					1 dummyColumn
				from (

					select List_Item_Value, Organisation_Meta_Data_Definitions.Field_Name
					from openjson( @udfFilters)
						with (
							fieldId int,
							fieldType nvarchar(50),
							stringVal nvarchar(200),
							listVal nvarchar(max)
						) as udfFilter
					JOIN Organisation_Meta_Data_Definitions on Field_Id = Organisation_Meta_Data_Definitions.Field_ID
					inner join User_Defined_Fields_List_Master on User_Defined_Fields_List_Master.Field_Id = Organisation_Meta_Data_Definitions.Field_Id
					where list_item_id in ( (select * from STRING_SPLIT(listVal, ',')))
					and fieldType = 'List'
				) as filters
				group by Field_Name
				union
				select concat('[', Field_Name, '] like ''%' + stringVal + '%''') whereclause,
					1 dummyColumn
				from openjson( @udfFilters)
					with (
						fieldId int,
						fieldType nvarchar(50),
						stringVal nvarchar(200),
						listVal nvarchar(max)
					) as udfFilter
				JOIN Organisation_Meta_Data_Definitions on fieldId = Organisation_Meta_Data_Definitions.Field_ID
				where fieldType = 'String'
			) listFilters
			
			group by dummyColumn
		)
		if LTRIM(rtrim(@udfFilterQuery)) <> ''
			SET @Query =  @Query + ' and ' + @udfFilterQuery + ' '
	END

	SET @countQuery = N'
		select 
			count(1) TotalCount,
			sum(
				case 
				when status = ''Completed'' then
					1
				else 0
				end
			) CompletedCount,
			sum(
				case 
				when status = ''In Progress'' then
					1
				else 0
				end
			) InProgressCount,
			sum(
				case 
				when status = ''Not Started'' then
					1
				else 0
				end
			) NotStartedCount
		from (' + @Query + ') as allAudience 
	'
	insert into #tblTotalCount EXEC(@countQuery)

	--if status filter is present 
	if @status <> -1
		if @status = 0
			SET @Query += ' and status = ''Not Started'''
		else if @status = 1
			SET @Query += ' and status = ''In Progress'''
		else if @status = 2
			SET @Query += ' and status = ''Completed'''

	if ISNULL(@sortBy, '') = ''
		SET @sortBy = 'username'

		If('true' = @ColumnEncrytpionEnabled)
	BEGIN
		IF(@sortBy in ('username','userfullname','first_name','last_name','email'))
		BEGIN
			SET @sortBy = 'Updated_On'
		END
	END
	SET @Query += N' order by [' + @sortBy + '] ' + ISNULL(@sortDirection, 'asc') + '
			offset ' + cast(@offset as varchar(50)) + ' rows'

	if @limit <> -1 
	begin
		SET @Query += ' fetch next ' + cast(@limit as varchar(50)) + ' rows only '
	end

	if @details = 0
		SET @Query = 'select userid from ( ' + @Query + ' ) as userList'

	EXEC(@Query)

	select 
		ISNULL(TotalCount, 0) TotalCount,
		ISNULL(CompletedCount, 0) CompletedCount,
		ISNULL(InProgressCount, 0) InProgressCount,
		ISNULL(NotStartedCount, 0) NotStartedCount
	from #tblTotalCount

	--DROP TABLE #tblTotalCount
	--DROP TABLE #tblUserUDFs
	--DROP TABLE #tblUserIds

END
GO
---- End of Script 58


/****** Object:  StoredProcedure [dbo].[GetModuleCompletionDataForUser]    Script Date: 1/30/2020 2:42:45 PM ******/
DROP PROCEDURE [dbo].[GetModuleCompletionDataForUser]
GO
/****** Object:  StoredProcedure [dbo].[GetModuleCompletionDataForUser]    Script Date: 1/30/2020 2:42:45 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE    PROCEDURE [dbo].[GetModuleCompletionDataForUser]
	@userId INT,
	@programId INT,
	@skillId INT,
	@moduleType INT,
	@partnerId INT,
	@isComplete INT,
	@inProgress INT,
	@notStarted INT,
	@moduleUserId NVARCHAR(300),
	@fieldId INT,
	@fieldValue NVARCHAR(300),
	@offset INT,
	@fetchCount INT,
	@orderBy NVARCHAR(300),
	@orderByType NVARCHAR(300),
	@getTotalUserCount BIT,
	@returnRows BIT,
	@totalUserCount INT OUTPUT

AS

BEGIN

--IF OBJECT_ID('tempdb..#tblUserDetails') IS NOT NULL
--    DROP TABLE #tblUserDetails

--IF OBJECT_ID('tempdb..#tblActivityScoresView') IS NOT NULL
--    DROP TABLE #tblActivityScoresView

--IF OBJECT_ID('tempdb..#tblUserCount') IS NOT NULL
--    DROP TABLE #tblUserCount

--IF OBJECT_ID('tempdb..#tblModuleDetails') IS NOT NULL
--    DROP TABLE #tblModuleDetails

--IF OBJECT_ID('tempdb..#tblModuleDetailsForUser') IS NOT NULL
--    DROP TABLE #tblModuleDetailsForUser

--IF OBJECT_ID('tempdb..#tblUserManagerDetails') IS NOT NULL
--    DROP TABLE #tblUserManagerDetails

DECLARE @allowedUserIdsForAdminAccessCount INT 

SET @allowedUserIdsForAdminAccessCount = (SELECT COUNT(User_Id) from GetAllowedUserIdsForAdminAccess(@userId));

DECLARE @Query AS NVARCHAR(MAX)
DECLARE @TotalCountQuery AS NVARCHAR(MAX)

DECLARE @ColumnName AS NVARCHAR(MAX)
DECLARE @TableColumns AS NVARCHAR(MAX)

DECLARE @ManagerColumnName AS NVARCHAR(MAX)
DECLARE @ManagerTableColumns AS NVARCHAR(MAX)

SELECT @ColumnName= ISNULL(@ColumnName + ',','') 
       + QUOTENAME(Field_Name)
FROM (SELECT DISTINCT Field_Name,Field_Id FROM Organisation_Meta_Data_Definitions) AS columnNames;


SELECT @TableColumns= ISNULL(@TableColumns + ',','') 
       + columnName
FROM (SELECT DISTINCT QUOTENAME(Field_Name) + ' VARCHAR(1000)' as columnName,Field_Id FROM Organisation_Meta_Data_Definitions) AS columnNames

SELECT @ManagerColumnName= ISNULL(@ManagerColumnName + ',','') 
       + QUOTENAME(Manager_Type_Name)
FROM (SELECT DISTINCT Manager_Type_Name,Manager_Type_Id FROM Manager_Type_Definitions) AS columnNames;


SELECT @ManagerTableColumns= ISNULL(@ManagerTableColumns + ',','') 
       + columnName
FROM (SELECT DISTINCT QUOTENAME(Manager_Type_Name) + ' VARCHAR(1000)' as columnName,Manager_Type_Id FROM Manager_Type_Definitions) AS columnNames

CREATE TABLE #tblUserDetails
(
User_Id INT,
First_Name NVARCHAR(200),
Last_Name NVARCHAR(200),
User_Name NVARCHAR(300),
Email NVARCHAR(300),
Status NVARCHAR(20)
)

CREATE TABLE #tblActivityScoresView
(
ActivityId INT,
UserId INT,
UserScorePercentage DECIMAL(5,2),
Result NVARCHAR(10)
)

CREATE TABLE #tblUserCount
(
	UserCount INT
)

CREATE TABLE #tblModuleDetails
(
Module_Id INT,
Module_Type NVARCHAR(500),
Module_Type_Id INT,
Partner_Id INT,
Estimated_Duration DECIMAL(18,2),
Primary_Tag NVARCHAR(1000),
Secondary_Tag NVARCHAR(1000)
)

CREATE TABLE #tblModuleDetailsForUser
(
Module_Id INT,
User_Id INT,
First_Name NVARCHAR(200),
Last_Name NVARCHAR(200),
User_Name NVARCHAR(300),
[User Status] NVARCHAR(20),
Program_Name NVARCHAR(300),
Skill_Name NVARCHAR(300),
Skill_Id NVARCHAR(300),
Module_Name NVARCHAR(300),
Module_Type INT,
Type_Name NVARCHAR(300),
Enrollment_Type INT,
Completion_Percentage FLOAT,
Module_LessonId INT,
Published_On DATETIME,
Started_On DATETIME,
Completed_On DATETIME,
Is_Complete BIT,
Program_Id INT,
[Assesment Count] INT,
[Assesment Passed] INT,
AverageScore DECIMAL(5,2),
[Actual Time Spent]  DECIMAL(18,2)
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
		case when User_Status = 1 then ''Active'' when User_Status = 2 then ''Inactive'' when User_Status = 3 then ''Locked'' else ''Active'' end as Status,
		Organisation_Meta_Data_Definitions.Field_Name as fieldName,
		case when lower(Field_Type) = ''string'' then User_Meta_Data.Field_Value else List_Item_Value end as fieldValue
		from Users
		left join User_Meta_Data on Users.User_Id = User_Meta_Data.User_Id
		left join Organisation_Meta_Data_Definitions on User_Meta_Data.Field_Id = Organisation_Meta_Data_Definitions.Field_Id
		left join User_Defined_Fields_List_Master on User_Meta_Data.Field_Id = User_Defined_Fields_List_Master.Field_Id and User_Meta_Data.Field_Value = cast(User_Defined_Fields_List_Master.List_Item_Id as nvarchar(300))
		where User_Status != 2
	) as sourcetable
	PIVOT 
	(
		MAX(fieldValue) FOR fieldName in (' + @ColumnName + ')
	) as PivotTable

'
EXEC(@Query)

IF @ManagerColumnName IS NOT NULL
BEGIN

	CREATE TABLE #tblUserManagerDetails
	(
	User_Id INT
	)

	SET @Query = 'ALTER TABLE #tblUserManagerDetails ADD ' + @ManagerTableColumns

	EXEC(@Query)

	SET @Query =
	N'
		insert into #tblUserManagerDetails
		select * from
		(
			select 
			Users.User_Id,
			Manager_Type_Name,
		
			(
				select Display_Name from Users
				where User_Id = User_Managers.Manager_Id
			) as Manager_Name
			from Users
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
	case when Module_Type = 1 then
	(
		select cast(cast(SUM(Estimated_Duration) as decimal)/60 as decimal(18,2)) from Activities
		where Activity_Id in
		(
			select Activity_Id from Module_Activities_Mapping where Module_Id = Modules.Module_Id
		)
	)
	else null
	end
) as [Estimated_Duration],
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


IF @ManagerColumnName IS NOT NULL
BEGIN
	SET @Query = 'ALTER TABLE #tblModuleDetailsForUser ADD ' + @ManagerTableColumns
	EXEC(@Query)
END



SET @Query = 'ALTER TABLE #tblModuleDetailsForUser ADD ' + @TableColumns

EXEC(@Query)

IF @returnRows = 1
BEGIN 
	SET @Query =
	N'
		insert into #tblModuleDetailsForUser
		select 
		Modules.Module_ID,
		Module_Audiences.User_Id,
		First_Name,
		Last_Name,
		User_Name,
		Status,
		Program_Name,
		Skill_Name,
		Skills.SKill_Id,
		Module_Name,
		Modules.Module_Type,
		Type_Name,
		Enrollment_Type, 
		Completion_Percentage ,
		Module_LessonId,
		Published_On,
		(
			case when Modules.Module_Type = 1 then
				(
					select MIN(Start_Time) from Learner_Activity_Analytics
					INNER JOIN Module_Activities_Mapping ON Learner_Activity_Analytics.Activity_Id = Module_Activities_Mapping.Activity_Id
					WHERE Module_Activities_Mapping.Module_Id = Modules.Module_Id
					AND Learner_Activity_Analytics.User_Id = #tblUserDetails.User_Id 
				)
			else
			null
			end
		) as Started_On,
		Completed_On,
		Is_Complete,
		Programs.Program_Id,
		(
			SELECT COUNT(DISTINCT Activities.Activity_ID) FROM Activities 
			INNER JOIN Module_Activities_Mapping on Activities.Activity_Id = Module_Activities_Mapping.Activity_Id
			INNER JOIN Module_Audiences on Module_Activities_Mapping.Module_ID = Module_Audiences.Module_ID
			INNER JOIN Modules M on Module_Audiences.Module_ID = M.Module_ID
			where User_Id = #tblUserDetails.User_Id 
			AND M.Module_ID = Modules.Module_ID
			and ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%''))
		) as [Assesment Count],
		(
			SELECT COUNT(distinct Module_Activities_Mapping.Activity_Id) FROM Module_Audiences
			INNER JOIN Modules M On Module_Audiences.Module_ID = M.Module_ID
			INNER JOIN Module_Activities_Mapping ON Module_Audiences.Module_ID = Module_Activities_Mapping.Module_ID
			INNER JOIN #tblActivityScoresView  ON Module_Activities_Mapping.Activity_ID = #tblActivityScoresView.activityId AND Module_Audiences.User_ID = #tblActivityScoresView.UserId
			INNER JOIN #tblModuleDetails on  M.Module_ID = #tblModuleDetails.Module_ID
			WHERE M.Module_State in (2,4,3) 
			AND #tblModuleDetails.Module_Type_Id = ' + ISNULL( cast(@moduleType as varchar(50)),'#tblModuleDetails.Module_Type_Id') + '
			AND ISNULL(#tblModuleDetails.Partner_Id,0) = ' + ISNULL( cast(@partnerId as varchar(50)),'ISNULL(#tblModuleDetails.Partner_Id,0)') + '
			AND M.Module_Type = ' + ISNULL( cast(@moduleType as varchar(50)),'M.Module_Type') + '
			AND #tblActivityScoresView.Result = ''Pass''
			AND Module_Audiences.User_Id = #tblUserDetails.User_Id 
			AND M.Module_ID = Modules.Module_ID
		)as [Assesment Passed],
		(
			SELECT AVG(UserScorePercentage) FROM Module_Audiences
			INNER JOIN Modules M On Module_Audiences.Module_ID = M.Module_ID
			INNER JOIN Module_Activities_Mapping ON Module_Audiences.Module_ID = Module_Activities_Mapping.Module_ID
			INNER JOIN #tblActivityScoresView  ON Module_Activities_Mapping.Activity_ID = #tblActivityScoresView.activityId AND Module_Audiences.User_ID = #tblActivityScoresView.UserId
			INNER JOIN #tblModuleDetails on  M.Module_ID = #tblModuleDetails.Module_ID
			WHERE M.Module_State in (2,4,3) 
			AND #tblModuleDetails.Module_Type_Id = ' + ISNULL( cast(@moduleType as varchar(50)),'#tblModuleDetails.Module_Type_Id') + '
			AND ISNULL(#tblModuleDetails.Partner_Id,0) = ' + ISNULL( cast(@partnerId as varchar(50)),'ISNULL(#tblModuleDetails.Partner_Id,0)') + '
			AND M.Module_Type = ' + ISNULL( cast(@moduleType as varchar(50)),'M.Module_Type') + '
			AND Module_Audiences.User_Id = #tblUserDetails.User_Id
			AND M.Module_ID = Modules.Module_ID 
		)  as AverageScore,
		(
			case when Modules.Module_Type = 1 then
			(
				select cast(SUM(DATEDIFF(MINUTE,Start_Time,End_Time)) as decimal(18,2)) from Learner_Activity_Analytics
				where Activity_Id in
				(
					select Activity_Id from Module_Activities_Mapping where Module_Id = Modules.Module_Id
				) and User_Id = #tblUserDetails.User_Id
			)
			else null
			end
		)
		as [Actual Time Spent],
		' + IIF(@ManagerColumnName is not null,@ManagerColumnName + ',','') + '
		' + @ColumnName + '
		from Module_Audiences
		inner join Modules on Module_Audiences.Module_Id = Modules.Module_Id
		inner join Skills on Modules.Skill_Id = Skills.Skill_Id
		inner join Programs on Skills.Program_Id = Programs.Program_Id
		inner join Constants_Module_Types on Modules.Module_Type = Constants_Module_Types.Type_Id
		inner join #tblUserDetails on Module_Audiences.User_Id = #tblUserDetails.User_Id
		inner join #tblModuleDetails on Modules.Module_Id = #tblModuleDetails.Module_Id
		' + IIF(@ManagerColumnName is not null,'inner join #tblUserManagerDetails on Module_Audiences.User_Id = #tblUserManagerDetails.User_Id','') + '
		where
		(Module_State in (2,4)  or (Modules.Module_Type = 4 and Module_State in (2,3))) and
		#tblModuleDetails.Module_Type_Id = ' + ISNULL( cast(@moduleType as varchar(50)),'#tblModuleDetails.Module_Type_Id') + ' and
		(
			' + ISNULL( cast(@partnerId as varchar(20)),'0') + ' = 0
			or
			#tblModuleDetails.Partner_Id = ' + ISNULL( cast(@partnerId as varchar(50)),'#tblModuleDetails.Partner_Id') + '
		) and
	(
		' + cast(@allowedUserIdsForAdminAccessCount as varchar(20)) + ' = 0
		OR
		Module_Audiences.User_Id IN (SELECT User_Id from GetAllowedUserIdsForAdminAccess(' + cast(@userId as varchar(20)) + '))
	) and
	(
		' + ISNULL( cast(@programId as varchar(20)),'0') + ' = 0
		or
		Programs.Program_Id = ' + ISNULL( cast(@programId as varchar(20)),'0') + '
	) and
	(
		' + ISNULL( cast(@skillId as varchar(20)),'0') + ' = 0
		or
		SKills.Skill_Id = ' + ISNULL( cast(@skillId as varchar(20)),'0') + '
	) and
	(
		' + ISNULL( cast(@isComplete as varchar(20)),'0') + ' = 0
		or
		(Is_Complete = 1 and Completion_Percentage > 0)
	) and
	(
		' + ISNULL( cast(@inProgress as varchar(20)),'0') + ' = 0
		or
		(Is_Complete = 0 and Completion_Percentage > 0 and  Completion_Percentage < 100)
	) and
	(
		' + ISNULL( cast(@notStarted as varchar(20)),'0') + ' = 0
		or
		(Is_Complete = 0 and Completion_Percentage = 0)
	) and 
	(
		' + ISNULL( cast(@fieldId as varchar(20)),'0') + ' = 0
		or
		Module_Audiences.User_Id in 
		(
			select distinct User_Id as userId from User_Meta_Data 
			where Field_Id = ' + ISNULL(cast(@fieldId as varchar(100)),'0') + ' and
			 Field_Value = ''' + ISNULL(@fieldValue,'0') + '''
		)
	)
	and 
	(
		''' + ISNULL( cast(@moduleUserId as varchar(300)),'0') + ''' = ''0''
		or
		User_Name =  ''' + ISNULL( cast(@moduleUserId as varchar(300)),'0') + '''
	) 
		order by [' + ISNULL(@orderBy,'User_Name') + '] ' + ISNULL(@orderByType,'Asc') + '
		OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS 
		FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY
	' 
	print @Query

	EXEC(@Query)

	SET @Query = 
	N'
	select 
	Display_Name as [User Name],
	User_Name as [User Id],
	[User Status],
	Program_Name as [Program Name],
	Skill_Name as [Skill Name],
	Module_Name as [Module],
	#tblModuleDetails.Module_Type as [Module Type],
	(
		case
			when Enrollment_Type = 1 then ''Push Enrollment''
			when Enrollment_Type = 2 then ''Self Enrolled''
			when Enrollment_Type = 3 then ''Manager Enrolled''
		end
	) as [Enrollment Type],
	(
		case when (Is_Complete = 1 and Completion_Percentage > 0)
		then ''Completed''
		when (Is_Complete = 0 and Completion_Percentage > 0 and  Completion_Percentage < 100)
		then ''In Progress''
		else
		''Not Started''
		end
	) 
	as [Module Status],
	Published_On as [Enrolled On],
	Started_On as [Started On],
	[Actual Time Spent] as [Actual Time Spent (in minutes)],
	Completion_Percentage as [Completion Level],
	Completed_On as [Completed On],
	[Assesment Count],
	[Assesment Passed],
	AverageScore,
	Primary_Tag as [Primary Tag],
	Secondary_Tag as [Secondary Tag],
	' + IIF(@ManagerColumnName is not null,@ManagerColumnName + ',','') + '
	' + @ColumnName + '
	from #tblModuleDetailsForUser
	inner join #tblModuleDetails on #tblModuleDetailsForUser.Module_Id = #tblModuleDetails.Module_Id 
	order by Display_Name,Module_Name
	'

	EXEC(@Query)
END




SET @TotalCountQuery =  
N' 
 select 
	Count(1) moduleCount
	from Module_Audiences
	inner join Modules on Module_Audiences.Module_Id = Modules.Module_Id 
	inner join Skills on Modules.Skill_Id = Skills.Skill_Id
	inner join Programs on Skills.Program_Id = Programs.Program_Id
	inner join #tblUserDetails on Module_Audiences.User_Id = #tblUserDetails.User_Id
	inner join #tblModuleDetails on Modules.Module_Id = #tblModuleDetails.Module_Id
	' + IIF(@ManagerColumnName is not null,'inner join #tblUserManagerDetails on Module_Audiences.User_Id = #tblUserManagerDetails.User_Id','') + '
	where 
(
	' + cast(@allowedUserIdsForAdminAccessCount as varchar(20)) + ' = 0
	OR
	Module_Audiences.User_Id IN (SELECT User_Id from GetAllowedUserIdsForAdminAccess(' + cast(@userId as varchar(20)) + '))
) and
(
	' + ISNULL( cast(@programId as varchar(20)),'0') + ' = 0
	or
	Programs.Program_Id = ' + ISNULL( cast(@programId as varchar(20)),'0') + '
) and
(
	' + ISNULL( cast(@skillId as varchar(20)),'0') + ' = 0
	or
	SKills.Skill_Id = ' + ISNULL( cast(@skillId as varchar(20)),'0') + '
) and 
(
	' + ISNULL( cast(@isComplete as varchar(20)),'0') + ' = 0
	or
	(Is_Complete = 1 and Completion_Percentage > 0)
) and
(
	' + ISNULL( cast(@inProgress as varchar(20)),'0') + ' = 0
	or
	(Is_Complete = 0 and Completion_Percentage > 0 and  Completion_Percentage < 100)
) and
(
	' + ISNULL( cast(@notStarted as varchar(20)),'0') + ' = 0
	or
	(Is_Complete = 0 and Completion_Percentage = 0)
) and 
(
	' + ISNULL( cast(@fieldId as varchar(20)),'0') + ' = 0
	or
	Module_Audiences.User_Id in 
	(
		select distinct User_Id as userId from User_Meta_Data 
		where Field_Id = ' + ISNULL(cast(@fieldId as varchar(100)),'0') + ' and
		 Field_Value = ''' + ISNULL(@fieldValue,'0') + '''
	) 
) and 
(
	''' + ISNULL( cast(@moduleUserId as varchar(20)),'0') + ''' = ''0''
	or
	User_Name =  ''' + ISNULL( cast(@moduleUserId as varchar(20)),'0') + '''
) and
	(Module_State in (2,4)  or (Modules.Module_Type = 4 and Module_State in (2,3))) and
	#tblModuleDetails.Module_Type_Id = ' + ISNULL( cast(@moduleType as varchar(50)),'#tblModuleDetails.Module_Type_Id') + ' and
	(
		' + ISNULL( cast(@partnerId as varchar(20)),'0') + ' = 0
		or
		#tblModuleDetails.Partner_Id = ' + ISNULL( cast(@partnerId as varchar(50)),'#tblModuleDetails.Partner_Id') + '
	)'

IF @getTotalUserCount = 1 
BEGIN

	insert into #tblUserCount
	EXEC(@TotalCountQuery)

	SET @totalUserCount = (select UserCount from #tblUserCount)
END

print @totalUserCount




END


GO
---- End of Script 59


CREATE OR ALTER  PROCEDURE [dbo].[GetModulesForTrainer]
     @skillId INT,
    @userId INT,
    @createdBy  NVARCHAR(500),
    @searchTextList  NVARCHAR(MAX),
    @orderBy NVARCHAR(50),
    @orderByType NVARCHAR(50),
    @offset  INT,
    @limit INT
AS

BEGIN
	DECLARE @sqlquery NVARCHAR(MAX) 
        DECLARE @searchCount INT 
	DECLARE @totalCount INT
	DECLARE @relevantCount INT
	DECLARE @othersCount INT  
	DECLARE @onlyMeCount INT

	SET @sqlquery = ''
        SET @searchCount = 0 
	SET @totalCount = 0 
	SET @relevantCount = 0 
	SET @othersCount = 0 
	SET @onlyMeCount = 0 

	CREATE TABLE #tmpModule
	(
	     moduleId INT,
	     modulename NVARCHAR(150)
	)

	CREATE TABLE #tmpModuleIdToSearch
	(searchmoduleId INT)

	CREATE TABLE #tmpModuleIdRelevant
	(relevantmoduleId INT)

	CREATE TABLE #tmpModuleIdOthers
	(OthermoduleId INT)

	INSERT INTO #tmpModule
		SELECT Module_ID,Module_Name FROM MODULES WHERE Skill_ID = @skillId

    INSERT INTO #tmpModuleIdOthers
        SELECT DISTINCT module.Module_ID FROM #tmpModule tmpmodule 
        INNER JOIN Modules module
		ON module.Module_Author != @userId and module.Module_ID= tmpmodule.moduleId

	INSERT INTO #tmpModuleIdRelevant
		SELECT DISTINCT modulesaccessibility.Module_ID FROM #tmpModule 
		INNER JOIN Skill_Master_Modules_Accessibility_View modulesaccessibility 
		ON modulesaccessibility.User_Id = @userId AND modulesaccessibility.Skill_Id = @skillId
			AND #tmpModule.moduleId = modulesaccessibility.Module_ID	

	SET @totalCount = (SELECT COUNT(moduleId) FROM #tmpModule)
	SET @othersCount = (SELECT COUNT(OthermoduleId) FROM #tmpModuleIdOthers)
	SET @relevantCount = (SELECT COUNT(relevantmoduleId) FROM #tmpModuleIdRelevant)	
	SET @onlyMeCount = @totalCount-@othersCount

	IF(@createdBy = 'me')
	BEGIN
		DELETE FROM #tmpModule WHERE moduleId NOT IN
			(SELECT relevantmoduleId FROM #tmpModuleIdRelevant)
	END
	ELSE
	IF(@createdBy = 'onlyme') 
	BEGIN	                           
		DELETE FROM #tmpModule WHERE moduleId IN
			(SELECT othermoduleId FROM #tmpModuleIdOthers)
	END
	ELSE
	IF(@createdBy = 'others') 
	BEGIN	                           
		DELETE FROM #tmpModule WHERE moduleId NOT IN
			(SELECT othermoduleId FROM #tmpModuleIdOthers)
	END

	IF(0 <> LEN(@searchTextList))
	BEGIN	
		INSERT INTO #tmpModuleIdToSearch
		SELECT DISTINCT moduleId FROM 
		(
		SELECT DISTINCT Value as searchstring FROM STRING_SPLIT(@searchTextList,',') WHERE Value <> ''
		) SearchQuery
		INNER JOIN #tmpModule ON moduleName LIKE '%'+ SearchQuery.searchstring +'%' 

		SET @searchCount = (SELECT COUNT(searchmoduleId) FROM #tmpModuleIdToSearch)
		DELETE FROM #tmpModule WHERE moduleId NOT IN
			(SELECT searchmoduleId FROM #tmpModuleIdToSearch)
	END

	SELECT @totalCount as totalCount,@onlyMeCount as onlyMeCount,@relevantCount as relevantCount,@searchCount as searchCount,@othersCount as OthersCount
                          
	SET @sqlquery = '
		SELECT 
			module.Module_ID As moduleId,
			module.Module_Name As name,
			module.Updated_On As updatedOn,
			module.Module_State As state,
			module.Module_Type As moduleType,    
			module.Module_Author as author,
			module.Module_Author as authorUserId,
			CAST(module.Allow_Self_Enrollment AS BIT) as allowSelfEnrollment,
			module.Skill_ID  as skillId,
			module.Module_Due_Date as moduleDueDate,
			module.Module_Est_Time as estimatedTime,
			module.Module_LessonId as lessonId,
			module.Module_Description as description,
			module.Module_Activity_Count as activityCount,
			module.Module_Publish_Date as publishDate,
			module.Module_Image_URL as moduleImageUrl,
			module.Module_Metadata as metaInformation,
			module.Target_Competency_Level as targetCompetencyLevel,
			module.Provider_Meeting_Id as providerMeetingId,
			CAST(IIF(EXISTS(Select 1 FROM #tmpModuleIdRelevant tmpRelevant WHERE tmpRelevant.relevantmoduleId = module.module_ID),1,0) AS BIT) as isAccessible,
			(Select Skill_CourseId from Skills where Skill_ID =  module.Skill_ID)  as skillCourseId,		
			(Select Display_Name  FROM Users where Users.User_Id = module.Module_Author) as authorName,
			(Select count(*) from Module_Audiences
				WHERE module_id = module.module_id) as allLearnersCount,
			(Select count(*) from Module_Audiences
				WHERE module_id = module.module_id and Is_Complete=1) as completedLearnersCount,
			(Select STRING_AGG(Modules.Module_Name,'','') from Modules INNER JOIN Module_Prerequisites modulePrerequistes ON Modules.module_id = modulePrerequistes.module_id WHERE modulePrerequistes.Prerequesite_Module_Id = module.module_ID) as prerequisiteToModulesList,
			(Select STRING_AGG(Modules.Module_Name,'','') from Modules INNER JOIN Module_Remedial_Courses moduleremedialcourses ON Modules.module_id = moduleremedialcourses.module_ID WHERE moduleremedialcourses.Remedial_Module_Id = module.module_ID ) as remedialToModulesList,	
			(Select Activities.Activity_ID as activityId, Activity_Type_ID as activityType, Activity_Meta_Information as metaInformation, Mapping_Meta_Data as mappingMetadata, Estimated_Duration as estimatedDuration, ISNULL(Activity_Volume,0) as volume FROM Module_Activities_Mapping INNER JOIN Activities ON Module_Activities_Mapping.Activity_ID = Activities.Activity_ID WHERE Module_Activities_Mapping.Module_ID = module.module_id 
				FOR JSON PATH, INCLUDE_NULL_VALUES  
			) as activitiesJson,
			(
				Select  
				Field_Id AS fieldId, 
				List_Item_Id AS listItemId
				FROM Module_User_Defined_Field_Associations WHERE
				Module_User_Defined_Field_Associations.Module_Id = module.module_id 
				FOR JSON PATH, INCLUDE_NULL_VALUES  
			) as moduleUdfMappingJson,
			(
				Select  
				Module_Tags.Tag_Id AS tagId, 
				Tag_Name AS tagName, 
				Is_Primary AS isPrimary
				FROM Module_Tag_Mapping INNER JOIN Module_Tags ON 
				Module_Tags.Tag_Id =  Module_Tag_Mapping.Tag_Id WHERE
				Module_Tag_Mapping.Module_Id = module.module_id 
				FOR JSON PATH, INCLUDE_NULL_VALUES  
			) as moduleTagMappingsJson
			FROM MODULES module INNER JOIN #tmpModule tmpModule ON
			module.module_ID = tmpmodule.moduleId
		'
		SET @sqlquery = @sqlquery + ' ORDER BY ' + 
							CASE WHEN @orderBy  = 'name'  THEN 'name'
							WHEN @orderBy  = 'recent'  THEN 'updatedOn'
							WHEN @orderBy  = 'modulestate'  THEN 'state'
							WHEN @orderBy  = 'moduletype'  THEN 'moduleType'
							ELSE 'name'
							END  + ' ' 
                    + ISNULL(@orderByType,'Asc')  
                            
        SET @sqlquery = @sqlquery + 
                            ' OFFSET ' + ISNULL(CAST(@offset as NVARCHAR(20)),'0') + ' ROWS ' +
						        IIF((ISNULL(CAST(@limit as NVARCHAR(20)),'20') != '-1'), 
                              ' FETCH NEXT ' + ISNULL(CAST(@limit as NVARCHAR(20)),'20') +' ROWS ONLY', '')
        EXEC(@sqlquery)		 

END

---- End of Script 60


CREATE OR ALTER PROCEDURE [dbo].[GetOrganisationReportByUser]
	@managerId INT,
	@managerTypeId INT
AS
BEGIN

DECLARE @Query AS NVARCHAR(MAX) = null
DECLARE @DynamicPivotQuery1 AS NVARCHAR(MAX) = null
DECLARE @DynamicPivotQuery2 AS NVARCHAR(MAX) = null
DECLARE @DynamicPivotQuery3 AS NVARCHAR(MAX) = null
DECLARE @ColumnName AS NVARCHAR(MAX) = null
DECLARE @TableColumns AS NVARCHAR(MAX) = null
DECLARE @ColumnEncrytpionEnabled NVARCHAR(50) = null
SET @ColumnEncrytpionEnabled = (SELECT JSON_VALUE(Setting_Value,'$.piiDataEncyrpted') From Application_Settings Where Setting_Id = 41)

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
Activity_Id INT,
User_Id INT,
Activity_Score DECIMAL,
Activity_Result NVARCHAR(10)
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
select Activity_Id,User_id,Activity_Score,Activity_Result from Learner_Activity_Completion
where User_Id in
(
	select User_Id from #tblUserIds
) and Activity_Result IS NOT NULL AND Activity_Score > 0
 
SET @Query='select Users.User_Id as UserId,
Users.User_Name as UserName,
Display_Name as UserFullName,
(
	select count(distinct Skill_Id) from Skill_Users_Mapping 
	where 
	User_Id = Users.User_Id AND User_Context_Id = 2
) as SkillCount,
(
	select count(distinct Module_Audiences.Module_ID) from Module_Audiences INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
	where User_Id = Users.User_Id AND (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State in (1,2))) 
) as ModuleCount,
(
	select count(distinct Journey_Users.Journey_Id) from Journey_Users 
	INNER JOIN Learner_Journeys on Journey_Users.Journey_Id = Learner_Journeys.Journey_Id
	where Learner_Journeys.Journey_Type = 1 AND User_Id = Users.User_Id 
) as JourneyCount,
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
	and ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%''))
) as AssesmentCount,
1 as AssesmentUserCount,
ISNULL
(
(
	SELECT COUNT(distinct Module_Activities_Mapping.Activity_Id) FROM Module_Audiences
	INNER JOIN Modules On Module_Audiences.Module_ID = Modules.Module_ID
	INNER JOIN Module_Activities_Mapping ON Module_Audiences.Module_ID = Module_Activities_Mapping.Module_ID
	INNER JOIN #tblActivityScoresView  ON Module_Activities_Mapping.Activity_ID = #tblActivityScoresView.Activity_Id AND Module_Audiences.User_ID = #tblActivityScoresView.User_Id
	WHERE (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1)) and #tblActivityScoresView.Activity_Result = ''Pass''
	AND Module_Audiences.User_Id = Users.User_Id 
),0) as PassCount,
ISNULL
(
(
	SELECT AVG(Activity_Score) FROM Module_Audiences
	INNER JOIN Modules On Module_Audiences.Module_ID = Modules.Module_ID
	INNER JOIN Module_Activities_Mapping ON Module_Audiences.Module_ID = Module_Activities_Mapping.Module_ID
	INNER JOIN #tblActivityScoresView  ON Module_Activities_Mapping.Activity_ID = #tblActivityScoresView.Activity_Id AND Module_Audiences.User_ID = #tblActivityScoresView.User_Id
	WHERE (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1)) 
	AND Module_Audiences.User_Id = Users.User_Id 
),0) as AverageScore,
#tblUdfDetails.*,
(
	select Display_Name from Users where User_Id = User_Managers.Manager_Id
) as ReporteeOf,
Manager_Type_Name as ReporteeType,
User_Managers.Manager_Type_Id as ManagerTypeId,
cast
(
	(
		case when exists(select user_Id from User_Managers where manager_id=Users.User_Id  and Manager_Type_Id = ' + cast(@managerTypeId as varchar(100)) + ')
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
and Manager_Id = ' + cast(@managerId as varchar(100)) + ' and User_Managers.Manager_Type_Id = ' + cast(@managerTypeId as varchar(100)) + ''

SET @Query = @Query + IIF('true' = @ColumnEncrytpionEnabled, ' order by (Users.Updated_On)', ' order by (Display_Name)')
EXEC(@Query)

END

GO
---- End of Script 61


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




-- DROP TABLE IF EXISTS #cteUserManager
-- DROP TABLE IF EXISTS #cteModuleAudiences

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
Users.Display_Name as UserFullName,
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
order by User_Id


END

GO
---- End of Script 62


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
	
	DECLARE @DynamicPivotQuery AS NVARCHAR(MAX) = null
	DECLARE @ColumnName AS NVARCHAR(MAX) = null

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
			Users.User_Id,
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
	Users.User_Name as UserName,
	Users.Display_Name as UserFullName,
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
	INNER JOIN Users on Users.User_Id = tblUserDetails.User_Id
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
---- End of Script 63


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
	Users.Display_Name as UserFullName,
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
		and ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%''))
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
---- End of Script 64


CREATE OR ALTER PROCEDURE [dbo].[GetQuizAnalyticsByUser] @quizIds NVARCHAR(MAX),
                                                         @isPaginated bit = 0,
                                                         @offSet INT = 0,
                                                         @rowCount INT = 0,
                                                         @fetchParticipantAnswers bit,
                                                         @adminUserId int,
                                                         @isUDFFilterToBeApplied bit = 0,
                                                         @udfFilterJson NVARCHAR(MAX) = null,
                                                         @searchText NVARCHAR(MAX) = null,
                                                         @totalUserCount INT = 0 OUTPUT,
                                                         @identityResultType INT = 0,
                                                         @assessmentResultType INT = 0,
							 @searchStringForEncryption NVARCHAR (150)=NULL
AS
BEGIN

    --DROP TABLE IF EXISTS #tblUserDetails
    --DROP TABLE IF EXISTS #tblQuizIds
    --DROP TABLE IF EXISTS #tblAllowedUserIds
    --DROP TABLE IF EXISTS #tblIltBatchDetails

    CREATE TABLE #tblQuizIds (
        quizId INT
    );
    CREATE TABLE #tblIltBatchDetails (
        UserId         INT            ,
        batchName      NVARCHAR (1000),
        instructorName NVARCHAR (MAX) 
    );
    IF (@quizIds IS NOT NULL
        AND LEN(@quizIds) > 0)
        BEGIN
            INSERT INTO #tblQuizIds
            SELECT value
            FROM   string_split (@quizIds, ',');
        END
    DECLARE @Query AS NVARCHAR (MAX);
    DECLARE @FilterQuery AS NVARCHAR (MAX);
    SET @FilterQuery = '';
    DECLARE @ColumnName AS NVARCHAR (MAX);
    DECLARE @TableColumns AS NVARCHAR (MAX);
    DECLARE @IdentityResultRange AS NVARCHAR (MAX);
    SET @IdentityResultRange = '';
    DECLARE @AssessmentResultRange AS NVARCHAR (MAX);
    SET @AssessmentResultRange = '';
    DECLARE @ColumnEncrytpionEnabled AS BIT;
    SET @ColumnEncrytpionEnabled = (SELECT JSON_VALUE(Setting_Value, '$.piiDataEncyrpted')
                                    FROM   Application_Settings
                                    WHERE  Setting_Id = 41);
    DECLARE @totalCountQuery AS NVARCHAR (MAX);
    DECLARE @isIltQuizActivity AS INT;
    IF (@identityResultType = 1)
        BEGIN
            SET @IdentityResultRange = ' AND qp.Identity_Result_Score >= 0.7 ';
        END
    ELSE
        IF (@identityResultType = 2)
            BEGIN
                SET @IdentityResultRange = ' AND qp.Identity_Result_Score >= 0.5 AND qp.Identity_Result_Score < 0.7 ';
            END
        ELSE
            IF (@identityResultType = 3)
                BEGIN
                    SET @IdentityResultRange = ' AND qp.Identity_Result_Score < 0.5 ';
                END
    IF (@assessmentResultType = 1)
        BEGIN
            SET @AssessmentResultRange = ' AND (lac.Activity_Score >= 0 AND lac.Activity_Score <= 30) ';
        END
    ELSE
        IF (@assessmentResultType = 2)
            BEGIN
                SET @AssessmentResultRange = ' AND (lac.Activity_Score > 30 AND lac.Activity_Score <= 70) ';
            END
        ELSE
            IF (@assessmentResultType = 3)
                BEGIN
                    SET @AssessmentResultRange = ' AND (lac.Activity_Score > 70 AND lac.Activity_Score <= 100) ';
                END
    IF EXISTS (SELECT Mapping_Type
               FROM   #tblQuizIds AS qid
                      INNER JOIN
                      Module_Activities_Mapping AS mam
                      ON mam.Activity_ID = qid.quizId
                         AND Mapping_Type IN (1, 2, 3))
        BEGIN
            SET @isIltQuizActivity = 1;
            IF @ColumnEncrytpionEnabled = 1
                SET @Query = 'INSERT INTO #tblIltBatchDetails
            SELECT   cmu.User_Id,
                     Batch_Name,
                     NULL AS instructorName
            FROM     #tblQuizIds AS qid
                     INNER JOIN
                     Module_Activities_Mapping AS mam
                     ON mam.Activity_ID = qid.quizId
                     INNER JOIN
                     Module_Batches AS mb
                     ON mb.Module_Id = mam.Module_ID
                     INNER JOIN
                     Classroom_Module_Users AS cmu
                     ON cmu.Batch_Id = mb.Batch_Id
                     LEFT OUTER JOIN
                     Module_Batch_Instructors AS mbi
                     ON mbi.Module_Id = mb.Module_Id
                        AND mbi.Batch_Id = mb.Batch_Id
                     LEFT OUTER JOIN
                     Users AS u
                     ON u.User_Id = mbi.Instructor_User_Id
            GROUP BY cmu.User_Id, mb.Batch_Id, Batch_Name';
            ELSE
                SET @Query = 'INSERT INTO #tblIltBatchDetails
            SELECT   cmu.User_Id,
                     Batch_Name,
                     STRING_AGG(u.Display_Name, '', '') AS instructorName
            FROM     #tblQuizIds AS qid
                     INNER JOIN
                     Module_Activities_Mapping AS mam
                     ON mam.Activity_ID = qid.quizId
                     INNER JOIN
                     Module_Batches AS mb
                     ON mb.Module_Id = mam.Module_ID
                     INNER JOIN
                     Classroom_Module_Users AS cmu
                     ON cmu.Batch_Id = mb.Batch_Id
                     LEFT OUTER JOIN
                     Module_Batch_Instructors AS mbi
                     ON mbi.Module_Id = mb.Module_Id
                        AND mbi.Batch_Id = mb.Batch_Id
                     LEFT OUTER JOIN
                     Users AS u
                     ON u.User_Id = mbi.Instructor_User_Id
            GROUP BY cmu.User_Id, mb.Batch_Id, Batch_Name';
            EXECUTE (@Query);
        END
    SELECT @ColumnName = ISNULL(@ColumnName + ',', '') + columnName
    FROM   (SELECT Field_Id,
                   CASE WHEN Field_Type = 'String' THEN 'Field_Value_' + CAST (Field_ID AS VARCHAR (10)) ELSE 'List_Item_Value_' + CAST (Field_ID AS VARCHAR (10)) END + ' as [' + Field_Name + ']' AS columnName
            FROM   Organisation_Meta_Data_Definitions) AS columnNames;
    CREATE TABLE #tblUserDetails (
        User_Id     INT,
        User_Status INT
    );
    CREATE TABLE #tblAllowedUserIds (
        userId INT
    );
    INSERT INTO #tblAllowedUserIds
    SELECT User_Id
    FROM   dbo.GetAllowedUserIdsForAdminAccess(@adminUserId);
    DECLARE @allowedUserCount AS INT = (SELECT COUNT(userId)
                                        FROM   #tblAllowedUserIds);
    IF (@allowedUserCount = 0)
        BEGIN
            INSERT INTO #tblAllowedUserIds
            SELECT DISTINCT Participant_User_Id
            FROM   Quiz_Participants
                   INNER JOIN
                   #tblQuizIds
                   ON Quiz_participants.Quiz_ID = #tblQuizIds.quizId;
        END
    IF (@isUDFFilterToBeApplied = 1
        AND @udfFilterJson IS NOT NULL)
       OR @searchText IS NOT NULL
       OR @searchStringForEncryption IS NOT NULL
        BEGIN
            CREATE TABLE #tblFilteredUserIds (
                User_Id INT
            );
            IF (ISNULL(@ColumnEncrytpionEnabled, 0) = 1)
                BEGIN
                    INSERT INTO #tblFilteredUserIds
                    EXECUTE FilterUserIdsForEncryptedDB @udfFilterJson, NULL, NULL, NULL, NULL, @adminUserId, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, @searchStringForEncryption, NULL, NULL, NULL;
                END
            ELSE
                BEGIN
                    INSERT INTO #tblFilteredUserIds
                    EXECUTE FilterUserIds @udfFilterJson, NULL, NULL, NULL, NULL, @adminUserId, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, @searchText, NULL, NULL, NULL;
                END
            SET @FilterQuery = ' and Users.User_Id in
(
select User_Id from #tblFilteredUserIds
)';
            SET @totalCountQuery = '(select @totalUserCount = COUNT(DISTINCT Participant_User_Id)
                                   from Quiz_Participants as qp
                                            JOIN #tblQuizIds on qp.Quiz_ID = #tblQuizIds.quizId
                                            JOIN #tblAllowedUserIds
                                                 on qp.Participant_User_Id = #tblAllowedUserIds.userId
                                            JOIN #tblFilteredUserIds
                                                 on qp.Participant_User_Id = #tblFilteredUserIds.User_Id
                                            left join Learner_Activity_Completion as lac
                                                 on lac.Activity_id = qp.Quiz_id and lac.User_id = qp.Participant_User_Id
                                   where Participant_Status = 2' + @IdentityResultRange + @AssessmentResultRange + ' )';
            EXECUTE sp_executesql @totalCountQuery, N'@totalUserCount int output', @totalUserCount OUTPUT;
        END
    ELSE
        BEGIN
            SET @totalCountQuery = '(select @totalUserCount = COUNT(DISTINCT Participant_User_Id)
                                   from Quiz_Participants as qp
                                            JOIN #tblQuizIds on qp.Quiz_ID = #tblQuizIds.quizId
                                            left join Learner_Activity_Completion as lac
                                                 on lac.Activity_id = qp.Quiz_id and lac.User_id = qp.Participant_User_Id
                                   where Participant_Status = 2' + @IdentityResultRange + @AssessmentResultRange + ' )';
            EXECUTE sp_executesql @totalCountQuery, N'@totalUserCount int output', @totalUserCount OUTPUT;
        END
    SET @Query = N'
                insert into #tblUserDetails
                select 
                Users.User_Id,
                User_Status
                from Users
                where Users.User_Id in
                (
                select Participant_User_Id from Quiz_Participants
                JOIN #tblQuizIds on Quiz_Participants.Quiz_ID = #tblQuizIds.quizId
                JOIN #tblAllowedUserIds on Quiz_Participants.Participant_User_Id = #tblAllowedUserIds.userId
                where Participant_Status = 2
                )' + @FilterQuery + '
' + CASE WHEN @isPaginated = 1 THEN +' ORDER BY ' + IIF (1 = @ColumnEncrytpionEnabled, ' Users.Updated_On', ' Users.Display_Name') + ' OFFSET ' + CAST (@offSet AS VARCHAR (20)) + ' ROWS 
FETCH NEXT ' + CAST (@rowCount AS VARCHAR (20)) + ' ROWS ONLY
' ELSE '' END + '';
    EXECUTE (@Query);
    SET @Query = N'
                select 
                qsv.ActivityId as quizId,
                us.user_id as userId,
                users.Display_Name as fullName,
                users.First_Name as firstName ,
                users.Last_Name as lastName ,
                users.user_name as userName,
                us.User_Status as userStatus,
                users.Email,
                qp.Updated_On as completionDate,
                qp.Timespent as timeSpent,
                qp.Identity_Result_Score as identityResultScore,
                qp.Identity_Result as identityResult,
                u.Display_Name as identityFullName,
                qp.Identity_Updated_On as identityUpdatedOn,
                qp.Modified_Result as modifiedResult,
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
                JOIN #tblAllowedUserIds on Quiz_Participants_Past_Attempts.Participant_User_Id = #tblAllowedUserIds.userId
                where Participant_User_Id = us.user_id
                ) as attemptCount,
				(select count(1) from Module_Audiences_Archive mau
				join Module_Activities_Mapping mam on mau.Module_ID=Mam.Module_ID
				where User_id=us.user_id and Archival_Type in (1,3)
				and Activity_Id=qsv.ActivityId)
				as resetCount,'
		   + CASE WHEN @fetchParticipantAnswers = 1 THEN '(
                        select
                        Question_No as questionNo,
                        is_Correct as isCorrect, 
                        JSON_QUERY(Participant_Answer_Data,''$.answers'') as participantAnswerData
                        from
                        Quiz_Participant_Answers where Quiz_Id = qsv.ActivityId and Participant_User_Id = qp.Participant_User_Id
                        FOR JSON PATH
                        ) as quizAnswerDetails,' ELSE '' END + IIF (ISNULL(@isIltQuizActivity, 0) = 0, '', 'instructorName, batchName,') + @ColumnName + '
from #tblQuizIds
INNER JOIN QuizScore_View as qsv on #tblQuizIds.quizId = qsv.ActivityId
INNER JOIN Module_Activities_Mapping as mam on qsv.ActivityId = mam.Activity_ID
left join Quiz_Participants as qp on qsv.UserId = qp.Participant_User_Id and qsv.ActivityId = qp.Quiz_ID
JOIN #tblAllowedUserIds on qsv.UserId = #tblAllowedUserIds.userId
inner join #tblUserDetails as us on qsv.UserId = us.User_Id
inner join Users as users on users.User_Id = us.User_Id
left join UDF_Summary on us.User_Id = UDF_Summary.User_Id
' + IIF (ISNULL(@isIltQuizActivity, 0) = 0, '', 'join #tblIltBatchDetails ilt on ilt.UserId = qsv.UserId') + '
left join Users as u on qp.Identity_Updated_By = u.User_Id and qp.Identity_Updated_By IS NOT NULL
left join Learner_Activity_Completion as lac on lac.Activity_id = qp.Quiz_id and lac.User_id = qp.Participant_User_Id
where qp.Participant_Status = 2 ' + @IdentityResultRange + @AssessmentResultRange + +' ORDER BY ' + IIF (1 = @ColumnEncrytpionEnabled, ' qp.Quiz_ID', ' users.Display_Name');
    EXECUTE (@Query);
END
GO
---- End of Script 65


CREATE OR ALTER PROCEDURE [dbo].[GetQuizAnalyticsByUsersReport]
		@quizId int,
		@adminUserId int
AS
BEGIN

DECLARE @Query AS NVARCHAR(MAX)

DECLARE @ColumnName AS NVARCHAR(MAX)
DECLARE @TableColumns AS NVARCHAR(MAX)

CREATE TABLE #quizIds
(
   quizId INT
);

INSERT INTO #quizIds
	Select Activity_Id from Module_Activities_Mapping where JSON_VALUE(Mapping_Meta_Data,'$.groupId') = (select top 1 JSON_VALUE(Mapping_Meta_Data,'$.groupId') from Module_Activities_Mapping Where Activity_ID = @quizId)


SELECT @ColumnName= ISNULL(@ColumnName + ',','') 
       + columnName
FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' + Field_Name + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames


CREATE TABLE #tblAllowedUserIds
(
  userId INT
);

INSERT INTO #tblAllowedUserIds
   SELECT User_Id FROM dbo.GetAllowedUserIdsForAdminAccess(@adminUserId)

DECLARE @allowedUserCount INT = (SELECT COUNT(userId) FROM #tblAllowedUserIds);

IF(@allowedUserCount = 0)
BEGIN
INSERT INTO #tblAllowedUserIds
  Select Distinct Participant_User_Id from Quiz_Participants
  JOIN #quizIds on Quiz_Participants.Quiz_ID = #quizIds.quizId
END

Create table #tmpParticipantResponses
(
quizId int,
questionNo int,
userId int,
participantAnswer int,
isCorrect bit,
attemptNo int,
participantAnswerData nvarchar(max)
)

Create table #tmpParticipantResponsesCurrent
(
quizId int,
questionNo int,
userId int,
participantAnswer int,
isCorrect bit,
attemptNo int,
participantAnswerData nvarchar(max)
)

insert into #tmpParticipantResponses
select 
Quiz_Id as quizId,
Question_No as questionNo,
Participant_User_Id as userId,
Participant_Answer as participantAnswer,
Is_Correct as isCorrect,
Attempt_Number as attemptNo,
Participant_Answer_Data as participantAnswerData
from Quiz_Participant_Answers_Past_Attempts as qpapa
JOIN #quizIds on qpapa.Quiz_Id = #quizIds.quizId
join #tblAllowedUserIds on qpapa.Participant_User_Id = #tblAllowedUserIds.userId


insert into #tmpParticipantResponsesCurrent
select 
Quiz_Id as quizId,
Question_No as questionNo,
Participant_User_Id as userId,
Participant_Answer as participantAnswer,
Is_Correct as isCorrect,
case when (select  MAX(attemptNo) FROM #tmpParticipantResponses where userId = Participant_User_Id) is null then 1 else (select  MAX(attemptNo) FROM #tmpParticipantResponses where userId = participant_user_Id)+1 end as attemptNo,
Participant_Answer_Data as participantAnswerData
from Quiz_Participant_Answers as qpapa
JOIN #quizIds on qpapa.Quiz_Id = #quizIds.quizId
join #tblAllowedUserIds on qpapa.Participant_User_Id = #tblAllowedUserIds.userId

insert into #tmpParticipantResponses
select * from #tmpParticipantResponsesCurrent


SET @Query =
N'
select 
tud.user_id as userId,
tud.Display_Name as fullName,
tud.First_Name as firstName ,
tud.Last_Name as lastName ,
tud.user_name as userName,
tud.User_Status as userStatus,
tud.Email,
tpr.quizId,
tpr.questionNo,
tpr.participantAnswer,
CASE when tpr.isCorrect = 1 THEN ''Yes'' ELSE ''No'' END as isCorrect,
tpr.attemptNo,
tpr.participantAnswerData,'
+ @ColumnName + '
from 
#tmpParticipantResponses as tpr
join UDF_Summary as us on  tpr.userId = us.User_Id
join Users as tud on tud.user_id = tpr.userId'

EXEC(@Query)

END 
GO
---- End of Script 66


/****** Object:  StoredProcedure [dbo].[GetScormReportByUser]    Script Date: 7/30/2022 6:51:35 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER OFF
GO


CREATE OR ALTER PROCEDURE [dbo].[GetScormReportByUser]
	@activityIds NVARCHAR(MAX),
	@offset INT,
	@fetchCount INT,
	@fieldId INT,
	@fieldValue NVARCHAR(300),
	@userFilter NVARCHAR(300),
	@orderBy NVARCHAR(200),
	@orderByType NVARCHAR(200),
	@adminUserId INT,
	@isReport BIT,
	@getTotalUserCount BIT,
	@totalUserCount INT OUTPUT
AS
BEGIN

 --Declare @activityIds NVARCHAR(MAX) = '97450'
 --Declare @offset INT = 0
 --Declare @fetchCount INT = 10
 --Declare @fieldId INT
 --Declare @fieldValue NVARCHAR(300)
 --Declare @userFilter NVARCHAR(300)
 --Declare @orderBy NVARCHAR(200)
 --Declare @orderByType NVARCHAR(200)
 --Declare @adminUserId INT = 1
 --Declare @isReport BIT = 0
 --Declare @getTotalUserCount BIT = 1
 --Declare @totalUserCount INT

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

 --DROP TABLE if exists #tblActivityIds
 --DROP TABLE if exists #tblActivityUserIds
 --DROP TABLE if exists #tblAllowedUserIds
 --DROP TABLE if exists #tblFilteredUserId
 --DROP TABLE if exists #tblQuestionInteractionResults
 --DROP TABLE if exists #tblActivityStatus
 --Drop Table if exists #tblAnalyticsIds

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

Create Table #tblActivityStatus
(
	AnalyticsId int,
	userId int,
	activityId int,
	completionStatus nvarchar(max),
	successStatus nvarchar(max)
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




CREATE TABLE #tblAllowedUserIds
(
  userId INT
);

INSERT INTO #tblAllowedUserIds
   SELECT User_Id FROM dbo.GetAllowedUserIdsForAdminAccess(@adminUserId)

DECLARE @allowedUserCount INT 
SET @allowedUserCount = (SELECT COUNT(userId) FROM #tblAllowedUserIds);

drop table if exists #learnerActivityAnalytics
CREATE TABLE #learnerActivityAnalytics
(
	Analytics_Id INT,
	Activity_Id INT,
	User_Id INT,
	Start_Time DATETIME,
	End_Time DATETIME,
	Meta_Data NVARCHAR(MAX)
)

Create NonClustered Index NclIndx_#learnerActivityAnalytics_Activity_Id_User_Id On #learnerActivityAnalytics
(Activity_Id , User_Id)



insert into #learnerActivityAnalytics
select
Analytics_Id,
Learner_Activity_Analytics.Activity_Id,
User_Id,
Start_Time,
End_Time,
Meta_Data
from #tblActivityIds
inner join Learner_Activity_Analytics on #tblActivityIds.Activity_Id = Learner_Activity_Analytics.Activity_Id

delete from #learnerActivityAnalytics where Meta_Data is null or Meta_Data = '' or ISJSON(Meta_Data) < 1

IF(@allowedUserCount = 0)
BEGIN
INSERT INTO #tblAllowedUserIds
  Select Distinct User_Id from #learnerActivityAnalytics
	 JOIN #tblActivityIds on #learnerActivityAnalytics.Activity_Id = #tblActivityIds.Activity_Id
END

DECLARE @ColumnEncrytpionEnabled NVARCHAR(50)
SET @ColumnEncrytpionEnabled = (SELECT JSON_VALUE(Setting_Value,'$.piiDataEncyrpted') From Application_Settings Where Setting_Id = 41)

IF('true' = @ColumnEncrytpionEnabled)
BEGIN
	SET @orderBy = '[score]'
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
	distinct #learnerActivityAnalytics.User_Id,
	#learnerActivityAnalytics.ACtivity_Id
	from #learnerActivityAnalytics
	inner join User_Meta_Data on #learnerActivityAnalytics.User_Id = User_Meta_Data.User_Id
	inner join Organisation_Meta_Data_Definitions on User_Meta_Data.Field_Id = Organisation_Meta_Data_Definitions.Field_Id
	inner join #tblActivityIds on #learnerActivityAnalytics.Activity_Id = #tblActivityIds.Activity_Id
	inner join #tblAllowedUserIds on #learnerActivityAnalytics.User_Id = #tblAllowedUserIds.userId
	where Meta_Data is not null and Meta_Data <> '' and ISJSON(Meta_Data) > 0  and Meta_Data like '{"cmi%'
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
		Display_Name as userDisplayName,
		Organisation_Meta_Data_Definitions.Field_Id as fieldName,
		case when lower(Field_Type) = ''string'' then User_Meta_Data.Field_Value else List_Item_Value end as fieldValue
		from Users 
		inner join #tblFilteredUserIds on #tblFilteredUserIds.user_Id = Users.User_Id 
		left join User_Meta_Data on Users.User_Id = User_Meta_Data.User_Id
		left join Organisation_Meta_Data_Definitions on User_Meta_Data.Field_Id = Organisation_Meta_Data_Definitions.Field_Id
		left join User_Defined_Fields_List_Master on User_Meta_Data.Field_Id = User_Defined_Fields_List_Master.Field_Id and User_Meta_Data.Field_Value = cast(User_Defined_Fields_List_Master.List_Item_Id as nvarchar(300))
		) as SourceTable
	PIVOT 
	(
		MAX(fieldValue) FOR fieldName in (' + @ColumnName + ')
	) as PivotTable'
	+' ORDER BY ' + IIF('true' = @ColumnEncrytpionEnabled,' Users.Updated_On', ISNULL(@OrderByUsers,'userDisplayName') ) + ' ' + ISNULL(@orderByType,'ASC') 
	+' OFFSET ' + ISNULL(cast(@offsetUsers as varchar(20)),'0') + ' ROWS 
	FETCH NEXT ' + ISNULL(cast(@fetchCountUsers as varchar(20)),'2000000000') + ' ROWS ONLY'

	SET @TotalCountQuery = 
	N'
		select 
		COUNT(User_Id)
		from Users 
		inner join #tblFilteredUserIds on #tblFilteredUserIds.user_Id = Users.User_Id 
	'
END
ELSE
BEGIN
	IF @orderBy in ('[userStatus]','[startDate]','[endDate]','[quizResult]','[isCompleted]','[score]')
	BEGIN
		SET @OrderByUsers = 'Display_Name'
	END
	ELSE
	BEGIN
		IF @orderBy = '[userDisplayName]'
		BEGIN
			SET @OrderByUsers = 'Display_Name'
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
		 distinct #learnerActivityAnalytics.User_Id,
		#learnerActivityAnalytics.Activity_Id
		from #learnerActivityAnalytics
		JOIN #tblActivityIds on #learnerActivityAnalytics.Activity_Id = #tblActivityIds.Activity_Id
		inner join #tblAllowedUserIds on #learnerActivityAnalytics.User_Id = #tblAllowedUserIds.userId
		where Meta_Data is not null and Meta_Data <> '' and ISJSON(Meta_Data) > 0  and Meta_Data like '{"cmi%' 

	insert into #tblFilteredUserId
	select User_Id from #tblActivityUserIds

	SET @Query = 
	N'
	select 
	Users.User_Id as UserId
	from Users 
	inner join #tblFilteredUserId on #tblFilteredUserId.user_Id = Users.User_Id '
	+' ORDER BY ' + IIF('true' = @ColumnEncrytpionEnabled,' Users.Updated_On', ISNULL(@OrderByUsers,'Display_Name') ) + ' ' + ISNULL(@orderByType,'ASC') 
	+' OFFSET ' + ISNULL(cast(@offsetUsers as varchar(20)),'0') + ' ROWS 
	FETCH NEXT ' + ISNULL(cast(@fetchCountUsers as varchar(20)),'2000000000') + ' ROWS ONLY'

	SET @TotalCountQuery = 
	N'
	select 
	COUNT(Users.User_Id)
	from Users 
	inner join #tblFilteredUserId on #tblFilteredUserId.user_Id = Users.User_Id 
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

Insert into #tblActivityStatus
Select Analytics_Id,#learnerActivityAnalytics.User_Id, #learnerActivityAnalytics.Activity_Id, Json_Value(Meta_Data,'$.cmi.completion_status') as completionStatus, Json_Value(Meta_Data,'$.cmi.success_status') as successStatus
from #learnerActivityAnalytics 
JOIN #tblActivityIds on #learnerActivityAnalytics.Activity_Id = #tblActivityIds.Activity_Id
Inner Join #tblUserIds on #learnerActivityAnalytics.User_Id = #tblUserIds.User_Id
where Meta_Data is not null and Meta_Data <> '' and ISJSON(Meta_Data) > 0 


insert into #tblCompletedAnalytics
select distinct
Analytics_Id,
#learnerActivityAnalytics.User_Id,
#learnerActivityAnalytics.activity_Id,
ROW_NUMBER() OVER (PARTITION BY #learnerActivityAnalytics.User_Id,#learnerActivityAnalytics.activity_Id ORDER BY Start_Time ASC) AS Row_Number
from #learnerActivityAnalytics 
JOIN #tblActivityIds on #learnerActivityAnalytics.Activity_Id = #tblActivityIds.Activity_Id
Inner Join #tblUserIds on #learnerActivityAnalytics.User_Id = #tblUserIds.User_Id
Inner Join #tblActivityStatus on #learnerActivityAnalytics.User_Id = #tblActivityStatus.userId and #learnerActivityAnalytics.Analytics_Id = #tblActivityStatus.AnalyticsId
where Meta_Data is not null and Meta_Data <> '' and ISJSON(Meta_Data) > 0  and Meta_Data like '{"cmi%'
and (#tblActivityStatus.completionStatus =  'completed' or #tblActivityStatus.successStatus = 'passed')


insert into #tblNotCompletedAnalytics
select distinct
Analytics_Id,
#learnerActivityAnalytics.activity_Id,
ROW_NUMBER() OVER (PARTITION BY #learnerActivityAnalytics.User_Id,#learnerActivityAnalytics.activity_Id ORDER BY Start_Time DESC) AS Row_Number
from #learnerActivityAnalytics 
JOIN #tblActivityIds on #learnerActivityAnalytics.Activity_Id = #tblActivityIds.Activity_Id
Inner Join #tblUserIds on #learnerActivityAnalytics.User_Id = #tblUserIds.User_Id
Inner Join #tblActivityStatus on #learnerActivityAnalytics.User_Id = #tblActivityStatus.userId and #learnerActivityAnalytics.Analytics_Id = #tblActivityStatus.AnalyticsId
where Meta_Data is not null and Meta_Data <> '' and ISJSON(Meta_Data) > 0  and Meta_Data like '{"cmi%'
and (#tblActivityStatus.completionStatus !=  'completed' or #tblActivityStatus.successStatus != 'passed')

Create table #tblAnalyticsIds(analyticsId int)

Insert into #tblAnalyticsIds
select Analytics_Id from #tblCompletedAnalytics where RowNumber = 1
union 
select Analytics_Id from #tblNotCompletedAnalytics where RowNumber = 1


insert into #tblScormDetails 
select
#learnerActivityAnalytics.User_Id,
#learnerActivityAnalytics.Activity_Id,
JSON_VALUE(#learnerActivityAnalytics.Meta_Data,'$.cmi.completion_status') as completionstatus,
JSON_VALUE(#learnerActivityAnalytics.Meta_Data,'$.cmi.success_status') as successStatus,
JSON_VALUE(#learnerActivityAnalytics.Meta_Data,'$.cmi.score.raw') as rawScore,
JSON_VALUE(#learnerActivityAnalytics.Meta_Data,'$.cmi.score.max') as maxScore,
#learnerActivityAnalytics.Start_Time,
#learnerActivityAnalytics.End_Time,
JSON_VALUE(mam.Mapping_Meta_Data,'$.contentLanguage') as contentLanguage
from #learnerActivityAnalytics 
INNER JOIN Module_Activities_Mapping as mam on #learnerActivityAnalytics.Activity_Id = mam.Activity_ID
Inner Join #tblAnalyticsIds on #learnerActivityAnalytics.Analytics_Id = #tblAnalyticsIds.analyticsId
where #learnerActivityAnalytics.Meta_Data is not null and #learnerActivityAnalytics.Meta_Data <> '' and ISJSON(#learnerActivityAnalytics.Meta_Data) > 0


insert into #tblQuestionInteractions  

select 
#learnerActivityAnalytics.User_Id,
ActivitY_ID,
case when ISJSON(value) > 0 then JSON_VALUE(value,'$.id') end as id,
case when ISJSON(value) > 0 then JSON_VALUE(value,'$.result') end as result
from #learnerActivityAnalytics 
Inner Join #tblAnalyticsIds on #learnerActivityAnalytics.Analytics_Id = #tblAnalyticsIds.analyticsId
Inner Join #tblFilteredUserId on #learnerActivityAnalytics.User_Id = #tblFilteredUserId.User_Id
CROSS APPLY  OPENJSON(Meta_Data,'$.cmi.interactions') 
where Meta_Data is not null and Meta_Data <> '' and ISJSON(Meta_Data) > 0
and value is not null and value <> '' and ISJSON(value) > 0
and (DB_NAME() ! = 'Skilltron_DelhiveryV2' or case when ISJSON(value) > 0 then JSON_VALUE(value,'$.id') end like '%_0_0')



DECLARE @udfSummaryColumnWithAlias NVARCHAR(MAX);

SELECT @udfSummaryColumnWithAlias = ISNULL(@udfSummaryColumnWithAlias + ',','')
+ columnName
FROM (SELECT Field_Id, CASE WHEN Field_Type = 'String' THEN 'Field_Value_' 
+ cast(Field_ID AS VARCHAR(10)) ELSE 'List_Item_Value_' + cast(Field_ID AS VARCHAR(10)) END 
+ ' as [' + REPLACE(Field_Name,' ','_') + ']' 
AS columnName 
FROM Organisation_Meta_Data_Definitions) AS columnNames

SET @Query = 
N'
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
		Display_Name as ' + case when @isReport = 0 then 'userDisplayName' else '[User Name]' end + ',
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
) as ' + case when @isReport = 0 then 'score' else '[Score]' end + ','
+ @udfSummaryColumnWithAlias + '
from 
Users 
inner join #tblActivityUserIds on #tblActivityUserIds.User_Id =  Users.User_Id 
LEFT JOIN UDF_Summary on Users.User_Id = UDF_Summary.User_Id
 ORDER BY ' + IIF('true' = @ColumnEncrytpionEnabled,' [Score]', 
										case when @isReport = 0 then 
									ISNULL(@OrderByResult,'[userDisplayName]') 
									else '[User Name]' end  ) 
+ ' '  + 
case when @isReport = 0 then ISNULL(@orderByType,'ASC') else 'ASC' end +
case when @isReport = 0 
then
'
OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS 
FETCH NEXT ' + ISNULL(cast(@fetchCount as varchar(20)),'2000000000') + ' ROWS ONLY'
else
''
end

EXEC (@query )

END
GO
---- End of Script 67


/****** Object:  StoredProcedure [dbo].[GetUserDetails]    Script Date: 22-08-2022 5.37.54 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE OR ALTER PROCEDURE [dbo].[GetUserDetails]
	@userIds NVARCHAR(max),
	@adminUserId INT,
	@fetchAllowedViews BIT = 0,
	@userStatus NVARCHAR(max) = '[1,2,3,4]',
	@includeDeletedUser BIT = 0,
	@includeManagerDetail BIT = 1,
	@includeDates BIT = 1,
	@includePreferredLanguage BIT = 1
AS
BEGIN

--DROP TABLE IF EXISTS #tblUserContext
--DROP TABLE IF EXISTS #tblDeletedUserContext
--DROP TABLE IF EXISTS #tblAllowedUserIds
--DROP TABLE IF EXISTS #tblUserStatusLog
--DROP TABLE IF EXISTS #tblUserManagerSummary
--DROP TABLE IF EXISTS #tblUserIds
--DROP TABLE IF EXISTS #tblUserManagers
--DROP TABLE IF EXISTS #tblUserSessions

CREATE TABLE #tblUserContext
(
User_Id INT,
User_Context_Names NVARCHAR(200)
)

CREATE TABLE #tblAllowedUserIds
(
	User_Id INT
)

CREATE TABLE #tblUserStatusLog
(
User_Id INT,
Deactivation_on DATETIME
)

CREATE TABLE #tblUserManagerSummary
(
User_Id INT
)

CREATE TABLE #tblUserIds
(
User_Id INT
)
CREATE CLUSTERED INDEX clIndx_tblUserIds ON #tblUserIds (User_Id);

CREATE TABLE #tblUserManagers
(
User_Id INT,
Manager_Id INT,
Manager_Type_Id INT,
Updated_On DateTime
)

CREATE TABLE #tblUserSessions
(
User_Id INT,
Login_Time NVARCHAR(50)
)
    DECLARE @UdfHeaderColumnName AS NVARCHAR (MAX) = NULL;
    DECLARE @ManagerHeaderColumnName AS NVARCHAR (MAX) = NULL;
    DECLARE @ManagerHeaderColumnUserName AS NVARCHAR (MAX) = NULL;
    DECLARE @ManagerColumnName AS NVARCHAR (MAX) = NULL;
    DECLARE @ManagerColumnUserName AS NVARCHAR (MAX) = NULL;
    DECLARE @ManagerTableColumns AS NVARCHAR (MAX) = NULL;
    DECLARE @Query AS NVARCHAR (MAX) = NULL;
    DECLARE @DeletedUsersQuery AS NVARCHAR (MAX) = NULL;
    DECLARE @includeDeactivatedOn AS BIT = NULL;
    DECLARE @capturePreferredLanguage AS NVARCHAR (10) = NULL;
    DECLARE @columnEncryptionEnabled AS BIT = NULL;
    SET @columnEncryptionEnabled = (SELECT CAST (JSON_VALUE(Setting_Value, '$.piiDataEncyrpted') AS BIT)
                                    FROM   Application_Settings
                                    WHERE  Setting_Id = 41);
IF @fetchAllowedViews = 1
BEGIN
	SET @Query = N'
	insert into #tblUserContext
	select	
	Users.User_Id,
	STUFF((SELECT '', '' + ISNULL(User_Context_Terminology_Name,'''') + '' View''
	from OPENJSON(User_Contexts,''$'') 
	inner join UserContext_View on value = User_Context_Id
	FOR XML PATH('''')), 1, 1, '''')
	FROM Users
	where ISJSON(User_Contexts) = 1 '
	 + IIF(@userIds is not null,' and User_Id in (' + @userIds + ')','')

	EXEC(@Query)	
END


IF @includeDeletedUser = 1
BEGIN
	SET @Query = N'
	INSERT INTO #tblUserIds
	SELECT User_Id FROM Users 
	' + IIF(@userIds is not null,' Where User_Id in (' + @userIds + ')','') + '
	UNION 
	SELECT User_Id FROM Users_Deleted
	'
	+ IIF(@userIds is not null,' Where User_Id in (' + @userIds + ')','')

	EXEC(@Query)

	SET @Query = N'
	INSERT INTO #tblUserManagers
	SELECT User_Id, Manager_Id, Manager_Type_Id, Updated_On FROM User_Managers 
	' + IIF(@userIds is not null,' Where User_Id in (' + @userIds + ')','') + '
	UNION 
	SELECT User_Id, Manager_Id, Manager_Type_Id, Updated_On FROM User_Managers_Deleted
	'
	+ IIF(@userIds is not null,' Where User_Id in (' + @userIds + ')','')

	EXEC(@Query)

	SET @Query = N'
	INSERT INTO #tblUserSessions
	SELECT User_Id, CAST(MAX(Login_Time) AS DATETIME) AS Login_Time FROM User_Sessions 
	' + IIF(@userIds is not null,' Where User_Id in (' + @userIds + ')','') + '
	GROUP BY User_Id 
	UNION
	SELECT User_Id, CAST(MAX(Login_Time) AS DATETIME) AS Login_Time FROM User_Sessions_DELETED 
	' + IIF(@userIds is not null,' Where User_Id in (' + @userIds + ')','') + '
	GROUP BY User_Id
	'

	EXEC(@Query)
END
ELSE
BEGIN
	SET @Query = N'
	INSERT INTO #tblUserIds
	SELECT User_Id FROM Users
	'
	+ IIF(@userIds is not null,' Where User_Id in (' + @userIds + ')','')

	EXEC(@Query)

	SET @Query = N'
	INSERT INTO #tblUserSessions
	SELECT User_Id, CAST(MAX(Login_Time) AS DATETIME) AS Login_Time FROM User_Sessions 
	' + IIF(@userIds is not null,' Where User_Id in (' + @userIds + ')','') + '
	GROUP BY User_Id
	'
	

	EXEC(@Query)
END
    SET @capturePreferredLanguage = (SELECT JSON_VALUE(Setting_Value, '$.clientDefaults.capturePreferredLanguage')
                                     FROM   Application_settings
                                     WHERE  Setting_Id = 42);
    SELECT @UdfHeaderColumnName = ISNULL(@UdfHeaderColumnName + ',', '') + udfHeaderColumnName
    FROM   (SELECT Field_Id,
                   CASE WHEN Field_Type = 'String' THEN 'Field_Value_' + CAST (Field_ID AS VARCHAR (10)) ELSE 'List_Item_Value_' + CAST (Field_ID AS VARCHAR (10)) END + ' as [' + Field_Name + ']' AS udfHeaderColumnName
            FROM   Organisation_Meta_Data_Definitions) AS columnNames;
    IF (@includeManagerDetail = 1)
        BEGIN
            SELECT @ManagerHeaderColumnName = ISNULL(@ManagerHeaderColumnName + ',', '') + managerHeaderColumnName
            FROM   (SELECT '(select Display_Name from Users where User_Id = #tblUserManagerSummary.[' + Manager_Type_Name + ' User_Id]) as [' + Manager_Type_Name + ' (Manager Type)]' AS managerHeaderColumnName
                    FROM   Manager_Type_Definitions) AS columnNames;
            SELECT @ManagerHeaderColumnUserName = ISNULL(@ManagerHeaderColumnUserName + ',', '') + managerColumnUserName
            FROM   (SELECT '(select User_Name from Users where User_Id = #tblUserManagerSummary.[' + Manager_Type_Name + ' User_Id]) as [' + Manager_Type_Name + ' User Id (Manager Type)]' AS managerColumnUserName
                    FROM   Manager_Type_Definitions) AS columnNames;
            SELECT @ManagerColumnName = ISNULL(@ManagerColumnName + ', ', '') + QUOTENAME(Manager_Type_Name)
            FROM   (SELECT DISTINCT Manager_Type_Name AS Manager_Type_Name,
                                    Manager_Type_Id
                    FROM   Manager_Type_Definitions) AS columnNames;
            SELECT @ManagerColumnUserName = ISNULL(@ManagerColumnUserName + ', ', '') + QUOTENAME(Manager_Type_Name)
            FROM   (SELECT DISTINCT CONCAT(Manager_Type_Name, ' ', 'User Id') AS Manager_Type_Name,
                                    Manager_Type_Id
                    FROM   Manager_Type_Definitions) AS columnUserIds;
            SELECT @ManagerTableColumns = ISNULL(@ManagerTableColumns + ', ', '') + columnName
            FROM   (SELECT DISTINCT QUOTENAME(Manager_Type_Name + ' User_Id') + ' VARCHAR(1000)' AS columnName,
                                    Manager_Type_Id
                    FROM   Manager_Type_Definitions) AS columnNames;
            SET @Query = 'ALTER TABLE #tblUserManagerSummary ADD ' + @ManagerTableColumns;
            EXECUTE (@Query);
            SET @Query = N'
		insert into #tblUserManagerSummary
		Select p1.User_Id, ' + @ManagerColumnName + ' from
		(select * from
		(
			select 
			Users.User_Id,
			Manager_Type_Name as Manager_Type_Name,		
			(
				select top 1 User_Id from Users
				where User_Id = User_Managers.Manager_Id
			) as Manager_Name
			from #tblUserIds
			inner join Users on #tblUserIds.User_Id = Users.User_Id 
			left join User_Managers on Users.User_Id = User_Managers.User_Id
			left join Manager_Type_Definitions on User_Managers.Manager_Type_Id = Manager_Type_Definitions.Manager_Type_Id
		) as sourcetable
		PIVOT 
		(
			MAX(Manager_Name) FOR Manager_Type_Name in (' + @ManagerColumnName + ')
		) as PivotTable) as p1
		';
EXEC(@Query)

IF @includeDeletedUser = 1
BEGIN
	SET @Query =
		N'
			insert into #tblUserManagerSummary
			Select p1.User_Id, ' + @ManagerColumnName + ' from
			(select * from
			(
				select 
				Users_Deleted.User_Id,
				Manager_Type_Name as Manager_Type_Name,		
				(
					select top 1 User_Id from Users
					where User_Id = #tblUserManagers.Manager_Id
				) as Manager_Name
				from #tblUserIds
				inner join Users_Deleted on #tblUserIds.User_Id = Users_Deleted.User_Id 
				left join #tblUserManagers on Users_Deleted.User_Id = #tblUserManagers.User_Id
				left join Manager_Type_Definitions on #tblUserManagers.Manager_Type_Id = Manager_Type_Definitions.Manager_Type_Id
			) as sourcetable
			PIVOT 
			(
				MAX(Manager_Name) FOR Manager_Type_Name in (' + @ManagerColumnName + ')
			) as PivotTable) as p1
			';
                    EXECUTE (@Query);
                END
        END
    DECLARE @allowedUserIdsForAdminAccessCount AS INT = NULL;
    SET @allowedUserIdsForAdminAccessCount = (SELECT COUNT(User_Id)
                                              FROM   GetAllowedUserIdsForAdminAccess(@adminUserId));
    IF @allowedUserIdsForAdminAccessCount > 0
        BEGIN
            INSERT INTO #tblAllowedUserIds
            SELECT User_Id
            FROM   GetAllowedUserIdsForAdminAccess(@adminUserId);
            IF NOT EXISTS (SELECT User_Id
                           FROM   #tblAllowedUserIds
                           WHERE  User_Id = @adminUserId)
                BEGIN
                    INSERT  INTO #tblAllowedUserIds (User_Id)
                    VALUES                         (@adminUserId);
                END
        END
    IF EXISTS (SELECT value
               FROM   OPENJSON (@userStatus)
               WHERE  value IN (2, 3))
        BEGIN
            SET @Query = N'
	insert into #tblUserStatusLog 
	select User_Id,max(Changed_On) from users_status_log 
	where New_User_Status in (2,3) 
	' + IIF (@userIds IS NOT NULL, ' and User_Id in (' + @userIds + ')', '') + '
	group by User_Id
	';
            EXECUTE (@Query);
            SET @includeDeactivatedOn = 1;
        END
    IF @includeDeletedUser = 1
        BEGIN
            SET @includeDeactivatedOn = 1;
            CREATE TABLE #tblDeletedUserContext (
                User_Id            INT           ,
                User_Context_Names NVARCHAR (200)
            );
            IF @fetchAllowedViews = 1
                BEGIN
                    SET @DeletedUsersQuery = N'
			insert into #tblDeletedUserContext
			select	
			Users_Deleted.User_Id,
			STUFF((SELECT '', '' + ISNULL(User_Context_Terminology_Name,'''') + '' View''
			from OPENJSON(User_Contexts,''$'') 
			inner join UserContext_View on value = User_Context_Id
			FOR XML PATH('''')), 1, 1, '''')
			FROM Users_Deleted
			where ISJSON(User_Contexts) = 1 ' + IIF (@userIds IS NOT NULL, ' and User_Id in (' + @userIds + ')', '');
                    EXECUTE (@DeletedUsersQuery);
                END
            SET @DeletedUsersQuery = N'
	select 
	Display_Name as [User Name],
	First_Name as [First Name],
	Last_Name as [Last Name],
	Users_Deleted.User_Name as [User Id],
	Email as [User Email],
	Mobile_Number as [Mobile Number],
	''Deleted'' as Status,
	' + IIF (@includeDates = 1, 'Created_On as [Created On],
	Updated_On as [Last Modified Date],
	ISNULL(Login_Time, ''-'') as [Last Login Date],', '') + '
	' + IIF (@capturePreferredLanguage = 'true'
                                                                                                                                                                                                                                                                                                                                                                                       AND @includePreferredLanguage = 1, 'case when User_Preferred_Language is null then ''English'' else Language_Name end as [User Preferred Language],', '') + '
	' + IIF (@includeDates = 1, 'Updated_On as [Deleted On / Deactivated on],', '') + '
	' + IIF (@fetchAllowedViews = 1, 'User_Context_Names as [Allowed Views],', '') + '
	' + IIF (@ManagerHeaderColumnName <> '', @ManagerHeaderColumnName + ',', '') + '
	' + IIF (@ManagerHeaderColumnUserName <> '', @ManagerHeaderColumnUserName + ',', '') + '
	' + @UdfHeaderColumnName + '
	from Users_Deleted
	' + IIF (@fetchAllowedViews = 1, 'inner join #tblDeletedUserContext on Users_Deleted.User_Id = #tblDeletedUserContext.User_Id', '') + '
	' + IIF (@includeManagerDetail = 1, ' left join #tblUserManagerSummary on Users_Deleted.User_Id = #tblUserManagerSummary.User_Id ', '') + 'left join UDF_Summary on Users_Deleted.User_Id = UDF_Summary.User_Id
	left join #tblUserSessions on Users_Deleted.User_Id = #tblUserSessions.User_Id
	left join Constants_Language on Users_Deleted.User_Preferred_language = Constants_Language.Disprz_Language_code
	where Users_Deleted.User_Id in (' + ISNULL(@userIds, 'Users_Deleted.User_Id') + ') and 
	(
		' + CAST (@allowedUserIdsForAdminAccessCount AS VARCHAR (20)) + ' = 0
		OR
		Users_Deleted.User_Id IN (SELECT User_Id from  #tblAllowedUserIds)
	) ';
        END
    IF @userStatus IS NOT NULL
        BEGIN
            SET @Query = N'
	select
	Users.Display_Name as [User Name],
	Users.First_Name as [First Name],
	Users.Last_Name as [Last Name],
	Users.User_Name as [User Id],
	Users.Email as [User Email],
	Users.Mobile_Number as [Mobile Number],
	case when Users.User_Status = 1 then ''Active'' when Users.User_Status = 2 then ''Inactive'' when Users.User_Status = 3 then ''Locked'' when Users.User_Status = 4 then ''Guest'' else ''Active'' end as Status,
	' + IIF (@includeDates = 1, 'Users.Created_On as [Created On],
	Users.Updated_On as [Last Modified Date],
	ISNULL(Login_Time, ''-'') as [Last Login Date],', '') + '
	' + IIF (@capturePreferredLanguage = 'true'
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                          AND @includePreferredLanguage = 1, 'case when Users.User_Preferred_Language is null then ''English'' else Language_Name end as [User Preferred Language],', '') + '
	' + IIF (@includeDeactivatedOn = 1
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                         AND @includeDates = 1, 'case when Users.User_Status = 1 OR Users.User_Status = 4 then null when Users.User_Status = 2 OR Users.User_Status = 3 then Isnull(Deactivation_on, Users.Updated_on) else null end as [Deleted On / Deactivated on],', '') + '
	' + IIF (@fetchAllowedViews = 1, 'User_Context_Names as [Allowed Views],', '') + '
	' + IIF (@ManagerHeaderColumnName <> '', @ManagerHeaderColumnName + ',', '') + '
	' + IIF (@ManagerHeaderColumnUserName <> '', @ManagerHeaderColumnUserName + ',', '') + '
	' + @UdfHeaderColumnName + '
	from Users
	' + IIF (@fetchAllowedViews = 1, 'inner join #tblUserContext on Users.User_Id = #tblUserContext.User_Id', '') + '
	left join #tblUserManagerSummary on Users.User_Id = #tblUserManagerSummary.User_Id
	left join UDF_Summary on Users.User_Id = UDF_Summary.User_Id
	left join #tblUserSessions on Users.User_Id = #tblUserSessions.User_Id
	left join Constants_Language on Users.User_Preferred_language = Constants_Language.Disprz_Language_code
	left join #tblUserStatusLog on  Users.User_Id = #tblUserStatusLog.User_Id
	where Users.User_Id in (' + ISNULL(@userIds,'Users.User_Id') + ') and
	(
	' + cast(@allowedUserIdsForAdminAccessCount as varchar(20)) + ' = 0
	OR
	Users.User_Id IN (SELECT User_Id from  #tblAllowedUserIds)
	) AND Users.User_Status in ( select value from openjson(''' + @userStatus + '''))
	' + IIF (@includeDeletedUser = 1, 'union ' + @DeletedUsersQuery + '', '') + '
	order by ' + IIF (@columnEncryptionEnabled = 1, 'Users.Created_On', 'Users.Display_Name ');
            EXECUTE (@Query);
        END
    ELSE
        BEGIN
            IF @includeDeletedUser = 1
                BEGIN
                    SET @DeletedUsersQuery = @DeletedUsersQuery + ' order by ' + IIF (@columnEncryptionEnabled = 1, 'Users_Deleted.Created_On', 'Users_Deleted.Display_Name ');
		    EXEC(@DeletedUsersQuery)
                END
        END
END

GO
---- End of Script 68


/****** Object:  StoredProcedure [dbo].[GetUserDetailsForImport]    Script Date: 12/14/2020 11:50:20 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE OR ALTER PROCEDURE [dbo].[GetUserDetailsForImport]
(
	@userIds NVARCHAR(MAX),
	@adminUserId INT,
	@moduleId INT = 0,
	@filterModuleUsers BIT,
	@forAllUsers BIT = 0
)
AS
BEGIN

CREATE TABLE #tblUserDetails 
(
  userId INT
);


INSERT INTO #tblUserDetails (userId)
 SELECT value from string_split(@userIds,',')

 DECLARE @allowedUserIdsForAdminAccessCount INT 

SET @allowedUserIdsForAdminAccessCount = (SELECT COUNT(User_Id) from GetAllowedUserIdsForAdminAccess(@adminUserId));


IF(@filterModuleUsers = 1 AND @moduleId != 0)
	BEGIN
		
			Select distinct u.user_Id,User_Name,First_Name,Last_Name,Email,Profile_Pic,User_Profile_Links,Display_Name
			from users u
			JOIN #tblUserDetails on u.user_Id = #tblUserDetails.userId 
			LEFT JOIN Module_Audiences ma on u.User_Id = ma.User_Id AND @moduleId = ma.Module_ID
			where User_Status != 2 AND CHARINDEX('2',User_Contexts) > 0
			AND (@allowedUserIdsForAdminAccessCount = 0 OR u.User_Id IN (SELECT User_Id FROM dbo.GetAllowedUserIdsForAdminAccess(@adminUserId))) AND ma.User_Id IS NULL

	END

ELSE IF(@forAllUsers = 1)
	BEGIN 
		
			Select distinct u.user_Id,User_Name,First_Name,Last_Name,Email,Profile_Pic,User_Profile_Links,Display_Name
			from users u
			JOIN #tblUserDetails on u.user_Id = #tblUserDetails.userId 
			where User_Status != 2
			AND (@allowedUserIdsForAdminAccessCount = 0 OR u.User_Id IN (SELECT User_Id FROM dbo.GetAllowedUserIdsForAdminAccess(@adminUserId)))
	END


-- Do not join Module audiences if we don't need to filter users
ELSE
	BEGIN	
			Select distinct u.user_Id,User_Name,First_Name,Last_Name,Email,Profile_Pic,User_Profile_Links,Display_Name
			from users u
			JOIN #tblUserDetails on u.user_Id = #tblUserDetails.userId 
			where User_Status != 2 AND CHARINDEX('2',User_Contexts) > 0
			AND (@allowedUserIdsForAdminAccessCount = 0 OR u.User_Id IN (SELECT User_Id FROM dbo.GetAllowedUserIdsForAdminAccess(@adminUserId)))

	END		
END
GO
---- End of Script 69


/****** Object:  StoredProcedure [dbo].[GetUserDetailsForBulkImport]    Script Date: 24-07-2022 11:05:16 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER PROCEDURE [dbo].[GetUserDetailsForInput]
(
    @userIds NVARCHAR(MAX),
	@adminUserId INT,
	@excludedUserStatus NVARCHAR(100) = '[2]'
)
AS
BEGIN
	DECLARE @udfSummaryColumnWithAlias NVARCHAR(MAX);
	DECLARE @query NVARCHAR(MAX);
	DECLARE @allowedUserIdsForAdminAccessCount INT;
	
	CREATE TABLE #tblUserStatus
	(
	  userStatus int
	);
	INSERT INTO #tblUserStatus (userStatus) SELECT VALUE FROM OPENJSON(@excludedUserStatus)
    
	CREATE TABLE #tblUserDetails 
	(
	  userId INT
	);
	
	INSERT INTO #tblUserDetails 
		SELECT value from string_split(@userIds, ',')

	CREATE TABLE #tblUserList
	(
		user_Id INT
	);

	SET @allowedUserIdsForAdminAccessCount = (SELECT COUNT(User_Id) FROM GetAllowedUserIdsForAdminAccess(@adminUserId));

	SELECT @udfSummaryColumnWithAlias = ISNULL(@udfSummaryColumnWithAlias + ',','')
    + columnName
	FROM (SELECT Field_Id, CASE WHEN Field_Type = 'String' THEN 'Field_Value_' 
	+ cast(Field_ID AS VARCHAR(10)) ELSE 'List_Item_Value_' + cast(Field_ID AS VARCHAR(10)) END 
	+ ' as [' + REPLACE(Field_Name,' ','_') + ']' 
	AS columnName 
	FROM Organisation_Meta_Data_Definitions) AS columnNames

	INSERT INTO #tblUserList
	SELECT DISTINCT u.user_Id
	FROM users u
	JOIN #tblUserDetails ON user_Id = #tblUserDetails.userId
	LEFT JOIN #tblUserStatus us ON u.User_Status = us.userStatus
	WHERE us.userStatus IS NULL AND CHARINDEX('2',User_Contexts) > 0
	AND (@allowedUserIdsForAdminAccessCount = 0 OR u.User_Id IN (SELECT User_Id FROM dbo.GetAllowedUserIdsForAdminAccess(@adminUserId)))
		
	SET @query = N'SELECT #tblUserList.user_ID AS userId, Users.User_Name as userName, Users.Display_Name as userFullName, Users.Email as email' + 
	+ iif(isnull(@udfSummaryColumnWithAlias, '') <> '', ' , ' + @udfSummaryColumnWithAlias, '')
	+'from #tblUserList INNER JOIN Users ON Users.User_Id = #tblUserList.User_Id LEFT JOIN UDF_Summary on #tblUserList.user_ID = UDF_Summary.User_Id';

	EXEC(@query)
END
GO
---- End of Script 70


SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE OR ALTER PROCEDURE [dbo].[GetUserDetailsForSkillImport]
(
	@userDetailsJson NVARCHAR(MAX),
	@roleDetailsJson NVARCHAR(MAX),
	@adminUserId INT,
	@skillId INT = 0
)
AS
BEGIN

CREATE TABLE #tblUserDetails 
(
  userId INT,
  roleName varchar(max)
);

CREATE TABLE #availableRoles
(
  roleName varchar(max),
  contextId int,
  userCount int
)


INSERT INTO #tblUserDetails (userId,roleName)
 SELECT userId,roleName from OPENJSON(@userDetailsJson) WITH 
 (
   userId int,
   roleName varchar(max)
 )

INSERT INTO #availableRoles (roleName,contextId,userCount)
   SELECT roleName,contextId,userCount from OPENJSON(@roleDetailsJson) WITH
   (
		roleName varchar(max),
		contextId int,
		userCount int
	)


 DECLARE @allowedUserIdsForAdminAccessCount INT 

SET @allowedUserIdsForAdminAccessCount = (SELECT COUNT(User_Id) from GetAllowedUserIdsForAdminAccess(@adminUserId));

Select u.user_Id as UserId,User_Name as UserName,First_Name as FirstName,Last_Name as LastName,Email,Display_Name AS userFullName, User_Profile_Links as userProfileLinks,
CASE WHEN sku.User_Id IS NOT NULL 
	THEN
	sku.Skill_User_Role_Name
ELSE
	CASE WHEN EXISTS (Select top 1 roleName from #availableRoles WHERE roleName = tbu.roleName)
		THEN
		(Select top 1 roleName from #availableRoles WHERE roleName = tbu.roleName)
	ELSE
		tbu.roleName
	END
END AS RoleName,	
CASE WHEN sku.User_Id IS NOT NULL 
	THEN
	1 -- User have the rolename
ELSE
	CASE WHEN EXISTS (Select top 1 roleName from #availableRoles WHERE roleName = tbu.roleName)
		THEN
			CASE WHEN (CHARINDEX(cast((Select top 1 contextId from #availableRoles WHERE roleName = tbu.roleName) as varchar(5)),User_Contexts) > 0)
				THEN 2 -- User doesn't have rolename but has context
			ELSE 4 -- No role and Context
		END
	ELSE
		3 -- Input role is not valid
	END
END AS userStatus
from users u
JOIN #tblUserDetails tbu on User_Id = tbu.userId 
LEFT JOIN Skill_Users_Mapping sku on u.User_Id = sku.User_Id AND @skillId = sku.Skill_ID AND tbu.roleName = sku.Skill_User_Role_Name 
where User_Status != 2
AND (@allowedUserIdsForAdminAccessCount = 0 OR u.User_Id IN (SELECT User_Id FROM dbo.GetAllowedUserIdsForAdminAccess(@adminUserId))) 
END
GO
---- End of Script 71


/****** Object:  StoredProcedure [dbo].[GetUsersUnderRoleInSkill]    Script Date: 1/30/2020 2:42:45 PM ******/
DROP PROCEDURE IF EXISTS [dbo].[GetUsersUnderRoleInSkill]
GO
/****** Object:  StoredProcedure [dbo].[GetUsersUnderRoleInSkill]    Script Date: 1/30/2020 2:42:45 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


--Included userStatus whicle fetching data
CREATE OR ALTER   PROCEDURE [dbo].[GetUsersUnderRoleInSkill]
(
	@skillId int,
	@details bit,
	@adminUserId int, 
	@roleName NVARCHAR(MAX) = null,

	--pagination Parameters
	@limit INT = 50,
	@offset INT = 0,

		--User Filter Parameters
	@firstname NVARCHAR(200) = null,
	@lastname NVARCHAR(200) = null,
	@userId NVARCHAR(200) = null,
	@email NVARCHAR(200) = null,
	@searchString NVARCHAR(MAX) = null,
	@udfFilters NVARCHAR(MAX) = null,
	@userStatus int = -1,
	@totalCount INT = 0 OUTPUT,
	@searchCount INT = 0 OUTPUT,
	@searchStringForEncryption NVARCHAR (150)=null,
	@userNameForEncryption NVARCHAR (150)=null,
	@emailForEncryption NVARCHAR (150)=null
)
AS
BEGIN

--drop table if exists #tblUserIds
--drop table if exists #tblFilteredUserIds
--drop table if exists #tmpFilteredUsers

DECLARE @Query AS NVARCHAR(MAX);
DECLARE @whereQuery AS NVARCHAR(MAX);
DECLARE @udfFilterQuery AS NVARCHAR(MAX);
DECLARE @TableCreateColumns AS NVARCHAR(MAX)
DECLARE @ColumnName AS NVARCHAR(MAX)
DECLARE @FilterApplied BIT
DECLARE @ColumnEncrytpionEnabled BIT
SET @ColumnEncrytpionEnabled = (SELECT JSON_VALUE(Setting_Value,'$.piiDataEncyrpted') From Application_Settings Where Setting_Id = 41)

CREATE TABLE #tblUserIds
(
	UserId INT
)



	INSERT INTO #tblUserIds
	SELECT Distinct(User_Id) FROM Skill_Users_Mapping WHERE User_Id in (SELECT User_Id FROM dbo.GetAllowedUserIdsForAdminAccess(@adminUserId)) and  Skill_ID = @skillId

	IF NOT EXISTS (SELECT 1 FROM #tblUserIds)
	BEGIN
		INSERT INTO #tblUserIds
		SELECT DISTINCT(User_Id) 
		FROM Skill_Users_Mapping
		WHERE Skill_ID = @skillId
	END
	ELSE
	BEGIN
		IF NOT EXISTS (SELECT UserId FROM #tblUserIds where UserId = @adminUserId) 
		BEGIN
			INSERT INTO #tblUserIds (UserId) values (@adminUserId)
		END
	END
	CREATE TABLE #tblFilteredUserIds
	(
	User_Id INT
	)

	DECLARE @userStatusInfo  INT
	SET @userStatusInfo = IIF(@userStatus <> -1, @userStatus, null)

	if (@udfFilters is not null and ISJSON(@udfFilters) = 1)
	OR @searchString IS NOT NULL OR @userId IS NOT NULL OR @email IS NOT NULL
	OR @searchStringForEncryption IS NOT NULL OR @userNameForEncryption IS NOT NULL OR @emailForEncryption IS NOT NULL	
	OR @userStatusInfo IS NOT NULL
	BEGIN
		SET @FilterApplied = 1
		DECLARE @udfFilterJson NVARCHAR(MAX)
		SET @udfFilterJson = 
		(
			select fieldId,fieldValue from OPENJSON(@udfFilters)
			with
			(
				fieldId int '$.fieldId',
				fieldValue nvarchar(max) '$.listVal'
			)
			FOR JSON PATH
		)		
		IF(ISNULL(@ColumnEncrytpionEnabled,0) = 1)
		BEGIN
			insert into #tblFilteredUserIds
			exec FilterUserIdsForEncryptedDB @udfFilterJson,null,null,null,@userId,null,@firstName,@lastName,@userNameForEncryption,@emailForEncryption,null,@userStatusInfo ,null,1,@searchStringForEncryption,null,null,null
		END
		ELSE
		BEGIN
			insert into #tblFilteredUserIds
			exec FilterUserIds @udfFilterJson,null,null,null,@userId,null,@firstName,@lastName,@userId,@email,null,@userStatusInfo,null,1,@searchString,null,null,null
		END
	END

	SET @whereQuery = ' '
	SET @udfFilterQuery = ' '

	if @roleName != null or @roleName != ''
	BEGIN
	SET @whereQuery += ' and Skill_User_Role_Name = '''+ @roleName + ''''
	END 

	SET @Query = N'SET @totalCount = (select COUNT(DISTINCT User_Id) from Skill_Users_Mapping inner join  #tblUserIds tui on Skill_Users_Mapping.User_Id = tui.UserId where skill_id = '+cast(@skillId as varchar(20))+' '+@whereQuery+' )'

	EXEC sp_executesql @Query,N'@totalCount int out',@totalCount out;

			
Create Table #tmpFilteredUsers
(
UserId int,
Skill_User_Role_Name NVARCHAR(400),
searchScore int
)



SET @Query = 
N'
insert into #tmpFilteredUsers
select
Skill_Users_Mapping.User_Id as UserId,
ISNULL(STRING_AGG(Skill_User_Role_Name,'',''),''''),
0 as searchScore
from
Skill_Users_Mapping
inner join Users on Skill_Users_Mapping.User_Id = Users.User_Id
' + IIF(ISNULL(@FilterApplied,0) = 1, ' inner join #tblFilteredUserIds on #tblFilteredUserIds.User_Id = Users.User_Id ','') + '
where Skill_Id = '+cast(@skillId as varchar(20))+' '+@whereQuery
+ ' group by Skill_Users_Mapping.User_Id
 order by Skill_Users_Mapping.User_Id
 OFFSET '+cast(@offset as varchar(20))+' ROWS 
 FETCH NEXT '+cast(@limit as varchar(20))+' ROWS ONLY'
	
	EXEC (@Query)

	SET @Query = 
	N'
	select
	@searchCount = COUNT(1)
	from
	(
	select
	Skill_Users_Mapping.User_Id
	from
	Skill_Users_Mapping
	inner join Users on Skill_Users_Mapping.User_Id = Users.User_Id
	' + IIF(ISNULL(@FilterApplied,0) = 1, ' inner join #tblFilteredUserIds on #tblFilteredUserIds.User_Id = Users.User_Id ','') + '
	where Skill_Id = '+cast(@skillId as varchar(20))+' '+@whereQuery
	+ ' group by Skill_Users_Mapping.User_Id
	)a'

	EXECUTE sp_executesql @Query,N'@searchCount INT OUT',@searchCount OUT

	SET @Query =
	N'
	select 
	UserId,
	Users.First_Name as FirstName,
	Users.Last_Name as LastName,
	Users.Profile_Pic as ProfilePic,
	Users.Email ,
	Users.User_Name as UserName,
	Users.Display_Name as userFullName,
	Users.User_Profile_Links as userProfileLinks,
	Users.User_Status as userStatus,
	searchScore,
	Skill_User_Role_Name as RoleName
	from 
	#tmpFilteredUsers
	INNER JOIN Users On Users.User_Id = #tmpFilteredUsers.UserId
	'

	if @details = 0
	SET @Query = N'select UserId as userId,userFullName,ProfilePic,ISNULL(Skill_User_Role_Name,'''') as RoleName from #tmpFilteredUsers INNER JOIN Users On Users.User_Id = #tmpFilteredUsers.User_Id'
	
	
	EXEC (@Query)
	
END

GO
---- End of Script 72


/****** Object:  StoredProcedure [dbo].[GetUsersWithCertificates]    Script Date: 1/30/2020 2:42:45 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER OFF
GO

--DIS-3538 Modified Procedure to consider timezoneoffset for valid and issued on
--Start

-- DIS-3940 Added unique number on 10/03/2020

CREATE OR ALTER   PROCEDURE [dbo].[GetUsersWithCertificates]
@offset INT=0,
@limit INT=0,	
@totalCount INT=0 OUTPUT,
@udfFilterCriteria NVARCHAR(MAX) = null,
@certificateTypes NVARCHAR(100)= null,
@issuedBy NVARCHAR(MAX)= null,
@issuedOn NVARCHAR(100)=null,
@validUntil NVARCHAR(1000)=null,
@searchText NVARCHAR(1000)=null,
@emailSearch NVARCHAR(1000)=null,
@userIdSearch NVARCHAR(1000)=null,
@firstNameSearch NVARCHAR(1000)=null,
@lastNameSearch NVARCHAR(1000)=null,
@uniqueIdSearch NVARCHAR(1000)=null,
@timeZoneOffset INT = 0,
@adminUserId INT,
@userNameForEncryption NVARCHAR(150) =  null,
@emailForEncryption NVARCHAR(150) = null,
@searchStringForEncryption NVARCHAR(150) = null

AS
BEGIN
	DECLARE @Query nvarchar(max);
	DECLARE @ColumnName AS NVARCHAR(MAX);
	DECLARE @limitAndOffsetString NVARCHAR(1000);
	DECLARE @whereClause NVARCHAR(MAX);
	DECLARE @issuedDateRangeCertificates table(User_Certificate_Id INT);
	DECLARE @validityDateRangeCertificates table(User_Certificate_Id INT);
	DECLARE @issuedDatePeriods table(datePeriod INT);
	DECLARE @dateRangeCertificates table(User_Certificate_Id INT);
	DECLARE @validityDatePeriods table(datePeriod INT);
	declare @certCount INT;
	DECLARE @certificateIdsByFilter NVARCHAR(MAX);
	DECLARE @currentDateTime DATETIME;
	DECLARE @ColumnEncrytpionEnabled BIT
	SET @ColumnEncrytpionEnabled = (SELECT JSON_VALUE(Setting_Value,'$.piiDataEncyrpted') From Application_Settings Where Setting_Id = 41)

	SET @limitAndOffsetString = '';
	SET @whereClause =' where 1=1 ';
	SET @certCount =0;
	SET @certificateIdsByFilter ='';

	SELECT @currentDateTime=DATEADD(MINUTE,@timeZoneOffset,GETUTCDATE());
	--Applicable Filters
	CREATE TABLE #applicableFilters
	(
	FilterSection varchar(1000),
	FilterName varchar(1000),
	FilterValueId int,
	FilterValueString varchar(1000),
	FilterCount int
	);

	CREATE TABLE #tblUserIds(User_Id INT);

	INSERT INTO #applicableFilters(FilterSection,FilterName,FilterValueId,FilterCount)
	SELECT 'certificateType',
	CASE WHEN uc.Certificate_Type=1 THEN 'Internal' WHEN uc.Certificate_Type=3 THEN 'Journey' ELSE 'External' END
	,uc.Certificate_Type,COUNT(*)
	FROM User_Certificates as uc GROUP BY uc.Certificate_Type;

	INSERT INTO #applicableFilters(FilterSection,FilterName,FilterValueString,FilterCount)
	SELECT DISTINCT 'issuedBy',
	uc.Issuing_Authority,
	uc.Issuing_Authority,
	COUNT(*)
	FROM User_Certificates as uc
	 GROUP BY uc.Issuing_Authority ;



	--Date Filters
	DECLARE @tmpCount INT
	SET @tmpCount=0;

	--Issued ON
	SELECT @tmpCount=Count(*) from User_Certificates WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,Issued_On),@currentDateTime)=1 
	IF(@tmpCount>0)
	BEGIN
		INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
		VALUES('Yesterday','issuedOn',1,@tmpCount);
		SET @tmpCount=0;
	END

	SELECT @tmpCount=Count(*) from User_Certificates WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,Issued_On),@currentDateTime)=0 
	IF(@tmpCount>0)
	BEGIN
		INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
		VALUES('Today','issuedOn',2,@tmpCount);
		SET @tmpCount=0;
	END

	SELECT @tmpCount=Count(*) from User_Certificates WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,Issued_On),@currentDateTime)<=7 
	IF(@tmpCount>0)
	BEGIN
		INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
		VALUES('Last 7 days','issuedOn',4,@tmpCount);
		SET @tmpCount=0;
	END

	SELECT @tmpCount=Count(*) from User_Certificates WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,Issued_On),@currentDateTime)<=30 
	IF(@tmpCount>0)
	BEGIN
		INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
		VALUES('Last 30 days','issuedOn',5,@tmpCount);
		SET @tmpCount=0;
	END

	SELECT @tmpCount=Count(*) from User_Certificates WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,Issued_On),@currentDateTime)<=90 
	IF(@tmpCount>0)
	BEGIN
		INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
		VALUES('Last 90 days','issuedOn',6,@tmpCount);
		SET @tmpCount=0;
	END

	SELECT @tmpCount=Count(*) from User_Certificates WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,Issued_On),@currentDateTime)<=180 
	IF(@tmpCount>0)
	BEGIN
		INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
		VALUES('Last 180 days','issuedOn',7,@tmpCount);
		SET @tmpCount=0;
	END

	SELECT @tmpCount=Count(*) from User_Certificates WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,Issued_On),@currentDateTime)<=365 
	IF(@tmpCount>0)
	BEGIN
		INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
		VALUES('Last 365 days','issuedOn',8,@tmpCount);
		SET @tmpCount=0;
	END

	SELECT @tmpCount=Count(*) from User_Certificates WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,Issued_On),@currentDateTime)>365 
	IF(@tmpCount>0)
	BEGIN
		INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
		VALUES('> 365 days ago','issuedOn',9,@tmpCount);
		SET @tmpCount=0;
	END
	-- Issued on ends here
	--Valid Until

	SELECT @tmpCount=Count(*) from User_Certificates WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))=0 
	IF(@tmpCount>0)
	BEGIN
		INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
		VALUES('Today','validUntil',2,@tmpCount);
		SET @tmpCount=0;
	END

	SELECT @tmpCount=Count(*) from User_Certificates WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))=1 
	IF(@tmpCount>0)
	BEGIN
		INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
		VALUES('Tomorrow','validUntil',3,@tmpCount);
		SET @tmpCount=0;
	END
	SELECT @tmpCount=Count(*) from User_Certificates WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))<=7 
	IF(@tmpCount>0)
	BEGIN
		INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
		VALUES('Next 7 days','validUntil',10,@tmpCount);
		SET @tmpCount=0;
	END

	SELECT @tmpCount=Count(*) from User_Certificates WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))<=30 
	IF(@tmpCount>0)
	BEGIN
		INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
		VALUES('Next 30 days','validUntil',11,@tmpCount);
		SET @tmpCount=0;
	END

	SELECT @tmpCount=Count(*) from User_Certificates WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))<=90 
	IF(@tmpCount>0)
	BEGIN
		INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
		VALUES('Next 90 days','validUntil',12,@tmpCount);
		SET @tmpCount=0;
	END

	SELECT @tmpCount=Count(*) from User_Certificates WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))<=180 
	IF(@tmpCount>0)
	BEGIN
		INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
		VALUES('Next 180 days','validUntil',13,@tmpCount);
		SET @tmpCount=0;
	END

	SELECT @tmpCount=Count(*) from User_Certificates WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))<=365 
	IF(@tmpCount>0)
	BEGIN
		INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
		VALUES('Next 365 days','validUntil',14,@tmpCount);
		SET @tmpCount=0;
	END

	SELECT @tmpCount=Count(*) from User_Certificates WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))>365 
	IF(@tmpCount>0)
	BEGIN
		INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
		VALUES('> 365 days','validUntil',15,@tmpCount);
		SET @tmpCount=0;
	END

	SELECT @tmpCount=Count(*) from User_Certificates WHERE DATEADD(MINUTE,@timeZoneOffset,Valid_Until) IS NULL; 
	IF(@tmpCount>0)
	BEGIN
		INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
		VALUES('No Expiry','validUntil',0,@tmpCount);
		SET @tmpCount=0;
	END

	DECLARE @searchStr nvarchar(max);	
	DECLARE @emailStr nvarchar(max);
	DECLARE @userIdStr nvarchar(max);	
	DECLARE @firstNameStr nvarchar(max);
	DECLARE @lastNameStr nvarchar(max);
	--Valid until end
	IF (ISNULL(@ColumnEncrytpionEnabled,0) = 1)
	BEGIN
			IF @userNameForEncryption IS NOT NULL OR @emailForEncryption IS NOT NULL OR  @searchStringForEncryption IS NOT NULL 
			BEGIN
				INSERT INTO #tblUserIds
					EXEC FilterUserIdsForEncryptedDB null,null,null,null,null,null,null,null,@userNameForEncryption,@emailForEncryption,null,null,null,null,@searchStringForEncryption,null,null,null
				SET @whereClause=@whereClause + N' AND Users.User_Id  in ( select User_Id from #tblUserIds) ';
			END
	END
	ELSE
	BEGIN
		--Applicable Filters End
		IF(@searchText IS NOT NULL AND LEN(@searchText)>0 )
		BEGIN
			
			SET @searchStr='%'+@searchText+'%';
			SET @searchStr = ''''+@searchStr+'''';
			SET @whereClause=@whereClause + ' AND (Users.User_Name LIKE '+(@searchStr)+' OR Users.First_Name LIKE '+@searchStr+' OR Users.Last_Name LIKE '+@searchStr+  ' OR Users.Email LIKE '+@searchStr+' ) ';
		END

		IF(@emailSearch IS NOT NULL AND LEN(@emailSearch)>0)
		BEGIN
			SET @emailStr='%'+@emailSearch+'%';
			SET @emailStr = ''''+@emailStr+'''';
			SET @whereClause=@whereClause + ' AND Users.Email LIKE '+(@emailStr)+'';
		END

		IF(@userIdSearch IS NOT NULL AND LEN(@userIdSearch)>0)
		BEGIN
			SET @userIdStr='%'+@userIdSearch+'%';
			SET @userIdStr = ''''+@userIdStr+'''';
			SET @whereClause=@whereClause + ' AND Users.User_Name LIKE '+(@userIdStr)+'';
		END

		IF(@firstNameSearch IS NOT NULL AND LEN(@firstNameSearch)>0)
		BEGIN
			SET @firstNameStr='%'+@firstNameSearch+'%';
			SET @firstNameStr = ''''+@firstNameStr+'''';
			SET @whereClause=@whereClause + ' AND Users.First_Name LIKE '+(@firstNameStr)+'';
		END

		IF(@lastNameSearch IS NOT NULL AND LEN(@lastNameSearch)>0)
		BEGIN
			SET @lastNameStr='%'+@lastNameSearch+'%';
			SET @lastNameStr = ''''+@lastNameStr+'''';
			SET @whereClause=@whereClause + ' AND Users.Last_Name LIKE '+(@lastNameStr)+'';
		END
	END
	IF(@uniqueIdSearch IS NOT NULL AND LEN(@uniqueIdSearch)>0)
	BEGIN
		DECLARE @uniqueIdStr nvarchar(max);
		SET @uniqueIdStr = ''''+@uniqueIdSearch+'''';
		SET @whereClause=@whereClause + ' AND ((uc.Certificate_Type = 1 AND CONCAT_WS(''-'' ,uc.User_Id, uc.Certificate_Entity_Id , FORMAT(mad.Completed_On,''yyyy-MM-dd'')) = '+(@uniqueIdStr)+') OR (uc.Certificate_Type = 3 AND CONCAT_WS(''-'',uc.User_Id, uc.Certificate_Entity_Id , FORMAT(uc.Issued_On,''yyyy-MM-dd'')) = '+(@uniqueIdStr)+'))';
	END
	

	CREATE TABLE #tblFilterUserIds(User_Id INT);
	SELECT @ColumnName= ISNULL(@ColumnName + ',','')
       + columnName
	FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' + cast(Field_Id as varchar(10)) + ']' as columnName 
	FROM Organisation_Meta_Data_Definitions) AS columnNames

	IF(@limit>0)
	BEGIN
		DECLARE @nextStatement nvarchar(10);
		SET @nextStatement = ''
		SET @limitAndOffsetString='OFFSET '+CAST(@offset as nvarchar)+ ' ROWS FETCH NEXT '+CAST(@limit as varchar)+' ROWS ONLY';
	END

	IF @udfFilterCriteria is not null
	BEGIN
		SELECT @Query= ISNULL(@Query + ' INTERSECT ','') 
			   + filterQuery
		FROM (
		select 'select distinct User_Id from User_Meta_Data where Field_Id = ' + fieldId + ' and Field_Value IN ( '''  + REPLACE(cast(fieldValue as nvarchar(1000)),',',''',''') +  '''' +  ') ' as filterQuery from OPENJSON(@udfFilterCriteria)
		WITH 
		(   
			fieldId   NVARCHAR(20)   '$.fieldId',  
			fieldValue  NVARCHAR(20)  '$.fieldValue'
		)
		) AS filters


		SET @Query =
		N'insert into #tblFilterUserIds ' + @Query



		EXEC(@Query)
		SET @whereClause=@whereClause+N' AND Users.User_Id  in ( select User_Id from #tblFilterUserIds) ';
						


	END

	IF(@certificateTypes IS NOT NULL AND LEN(@certificateTypes)>0)
	BEGIN
		SET @whereClause=@whereClause+N' AND uc.Certificate_Type in (' +@certificateTypes+ ')';
	END

	IF(@issuedBy IS NOT NULL AND LEN(@issuedBy)>0)
	BEGIN
		DECLARE @issuedByStr nvarchar(max);
		set @issuedByStr = ''''+replace(@issuedBy,',',''',''')+'''';
		SET @whereClause=@whereClause+N' AND uc.Issuing_Authority in (' + @issuedByStr +')';
	END
	IF(@issuedOn IS NOT NULL AND LEN(@issuedOn)>0)
	BEGIN
		insert into @issuedDatePeriods SELECT Item FROM UTIL_SplitString(@issuedOn,',');
	IF(EXISTS(SELECT datePeriod from @issuedDatePeriods WHERE datePeriod=1)) --YESTERDAY
		INSERT INTO @issuedDateRangeCertificates select User_Certificate_ID from User_Certificates  WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,Issued_On),@currentDateTime)=1;		
	IF(EXISTS(SELECT datePeriod from @issuedDatePeriods WHERE datePeriod=2)) --Today
		INSERT INTO @issuedDateRangeCertificates select User_Certificate_ID from User_Certificates  WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,Issued_On),@currentDateTime)=0;		
	IF(EXISTS(SELECT datePeriod from @issuedDatePeriods WHERE datePeriod=4)) --LAST 7 Days
		INSERT INTO @issuedDateRangeCertificates select User_Certificate_ID from User_Certificates  WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,Issued_On),@currentDateTime)<=7;		
	IF(EXISTS(SELECT datePeriod from @issuedDatePeriods WHERE datePeriod=5)) --LAST 30 Days
		INSERT INTO @issuedDateRangeCertificates select User_Certificate_ID from User_Certificates  WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,Issued_On),@currentDateTime)<=30;		
	IF(EXISTS(SELECT datePeriod from @issuedDatePeriods WHERE datePeriod=6)) --LAST 90 Days
		INSERT INTO @issuedDateRangeCertificates select User_Certificate_ID from User_Certificates  WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,Issued_On),@currentDateTime)<=90;
	IF(EXISTS(SELECT datePeriod from @issuedDatePeriods WHERE datePeriod=7)) --LAST 180 Days
		INSERT INTO @issuedDateRangeCertificates select User_Certificate_ID from User_Certificates  WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,Issued_On),@currentDateTime)<=180;
	IF(EXISTS(SELECT datePeriod from @issuedDatePeriods WHERE datePeriod=8)) --LAST 365 Days
		INSERT INTO @issuedDateRangeCertificates select User_Certificate_ID from User_Certificates  WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,Issued_On),@currentDateTime)<=365;
	IF(EXISTS(SELECT datePeriod from @issuedDatePeriods WHERE datePeriod=9)) --Greater than 365 Days ago
		INSERT INTO @issuedDateRangeCertificates select User_Certificate_ID from User_Certificates  WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,Issued_On),@currentDateTime)>365;
	END

	IF(@validUntil IS NOT NULL AND LEN(@validUntil)>0)
	BEGIN
		insert into @validityDatePeriods SELECT Item FROM UTIL_SplitString(@validUntil,',');	
	IF(EXISTS(SELECT * from @validityDatePeriods WHERE datePeriod=2)) --Today
		INSERT INTO @validityDateRangeCertificates SELECT User_Certificate_ID from User_Certificates WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))=0;		
	IF(EXISTS(SELECT * from @validityDatePeriods WHERE datePeriod=3)) --Tomorrow
		INSERT INTO @validityDateRangeCertificates SELECT User_Certificate_ID from User_Certificates WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))=1;
	IF(EXISTS(SELECT * from @validityDatePeriods WHERE datePeriod=10)) --Next 7 days
		INSERT INTO @validityDateRangeCertificates SELECT User_Certificate_ID from User_Certificates WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))<=7;
	IF(EXISTS(SELECT * from @validityDatePeriods WHERE datePeriod=11)) --Next 30 days
		INSERT INTO @validityDateRangeCertificates SELECT User_Certificate_ID from User_Certificates WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))<=30;
	IF(EXISTS(SELECT * from @validityDatePeriods WHERE datePeriod=12)) --Next 90 days
		INSERT INTO @validityDateRangeCertificates SELECT User_Certificate_ID from User_Certificates WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))<=90;
	IF(EXISTS(SELECT * from @validityDatePeriods WHERE datePeriod=13)) --Next 180 days
		INSERT INTO @validityDateRangeCertificates SELECT User_Certificate_ID from User_Certificates WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))<=180;
	IF(EXISTS(SELECT * from @validityDatePeriods WHERE datePeriod=14)) --Next 365 days
		INSERT INTO @validityDateRangeCertificates SELECT User_Certificate_ID from User_Certificates WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))<=365;
	IF(EXISTS(SELECT * from @validityDatePeriods WHERE datePeriod=15)) --Greater than 365 days
		INSERT INTO @validityDateRangeCertificates SELECT User_Certificate_ID from User_Certificates WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))>365;
	IF(EXISTS(SELECT * from @validityDatePeriods WHERE datePeriod=0)) --No Expiry
		INSERT INTO @validityDateRangeCertificates SELECT User_Certificate_ID from User_Certificates WHERE DATEADD(MINUTE,@timeZoneOffset,Valid_Until) IS NULL;
	END
	
	DECLARE @uniqueCertificates table(User_Certificate_ID INT);
	declare @tmp varchar(max);
	 
	IF((@validUntil IS NOT NULL AND LEN(@validUntil)> 0) AND (@issuedOn IS NOT NULL AND LEN(@issuedOn) > 0))
	BEGIN
		INSERT INTO @uniqueCertificates
		SELECT DISTINCT User_Certificate_ID from @issuedDateRangeCertificates INTERSECT
		SELECT DISTINCT User_Certificate_ID from @validityDateRangeCertificates;
	END
	ELSE
		INSERT INTO @uniqueCertificates
		SELECT DISTINCT User_Certificate_ID from @issuedDateRangeCertificates UNION
		SELECT DISTINCT User_Certificate_ID from @validityDateRangeCertificates;
	SET @tmp = '';
	SELECT @certCount=COUNT(DISTINCT User_Certificate_Id) from @uniqueCertificates;
	CREATE TABLE #tblFilteredCertificates
	(
		Certificate_Id NVARCHAR(MAX)
	)
	IF(@certCount>1)
	BEGIN
		INSERT INTO #tblFilteredCertificates
		select CAST( User_Certificate_Id AS VARCHAR) from @uniqueCertificates;
	END
	ELSE IF(@certCount=1)
	BEGIN
		INSERT INTO #tblFilteredCertificates
		SELECT CAST(User_Certificate_Id AS VARCHAR) from @uniqueCertificates;
	END
	
	IF((@validUntil IS NOT NULL AND LEN(@validUntil)> 0) OR (@issuedOn IS NOT NULL AND LEN(@issuedOn) > 0))
	BEGIN
		IF((Select COUNT(*) FROM #tblFilteredCertificates)>0)
			SET @whereClause=@whereClause;
		ELSE
			SET @whereClause = ' where 1 > 1' -- No certificates exists in the given validity or issued within the days
	END

	

	DECLARE @QueryWithoutLimit NVARCHAR(MAX);
	DECLARE @CountQuery NVARCHAR(MAX);
	DECLARE @orderbyClause NVARCHAR(MAX);
	IF (ISNULL(@ColumnEncrytpionEnabled,0) = 1)
	BEGIN
		SET @orderbyClause=N' order by Users.Updated_On ';
	END
	ELSE
	BEGIN
		SET @orderbyClause=N' order by(ISNULL(Display_Name,'''')) ';
	END
	DECLARE @allowedUserIdsForAdminAccessCount INT 
	DECLARE @restrictedAdminQuery VARCHAR(MAX)
	SET @allowedUserIdsForAdminAccessCount = (SELECT COUNT(User_Id) from GetAllowedUserIdsForAdminAccess(@adminUserId));

	IF(@allowedUserIdsForAdminAccessCount > 0)
	BEGIN 
	SET @whereClause = @whereClause + N' AND Users.User_Id IN (SELECT User_Id FROM dbo.GetAllowedUserIdsForAdminAccess('+ cast(@adminUserId as varchar(10)) +'))'
	END


	SET @QueryWithoutLimit=N'
	SELECT
	Users.User_Id as [userId],
	Users.Display_Name as [userFullName],
	Users.User_Name as [userName],
	Users.User_Status as [userStatus],
	Users.Email as [email],
	CASE WHEN uc.Certificate_Type=1 THEN m.Module_Name
	WHEN uc.Certificate_Type = 3 THEN lj.Journey_Name
	ELSE uc.Course_Accreditation_Name END as [courseAccreditationName],
	uc.Issuing_Authority as [issuingAuthority],
	uc.Certificate_Type as [certificateType],
	DATEADD(MINUTE,'+CAST(@timeZoneOffset as varchar)+',uc.Issued_On) as [issuedOn],
	DATEADD(MINUTE,'+CAST(@timeZoneOffset as varchar)+',uc.Valid_Until) as [validUntil],
	uc.User_Certificate_ID as [userCertificateId],
	uc.Certificate_Entity_Id as [certificateEntityId],
	uc.Certificate_Image_URL as [certificateImageUrl],
	uc.Updated_On as [updatedOn],
	uc.MetaData as [metaData],
	CASE WHEN uc.Certificate_Type = 1
	THEN
	CONCAT_WS(''-'',uc.User_Id, uc.Certificate_Entity_Id , FORMAT(mad.Completed_On,''yyyy-MM-dd''))
	WHEN uc.Certificate_Type = 3
	THEN
	CONCAT_WS(''-'',uc.User_Id, uc.Certificate_Entity_Id , FORMAT(uc.Issued_On,''yyyy-MM-dd''))
	ELSE
	NULL
	END as uniqueId,
	uc.Certificate_PDF_URL as [certificatePdfUrl],
	' + @ColumnName + '
	from Users
	left outer join UDF_Summary on Users.User_Id = UDF_Summary.User_Id
	inner join User_Certificates as uc on Users.User_Id = uc.User_Id
	' + IIF((Select COUNT(*) FROM #tblFilteredCertificates) > 0, 'inner join #tblFilteredCertificates ON #tblFilteredCertificates.Certificate_Id = uc.User_Certificate_ID', '') + '
	LEFT OUTER join Module_Audiences as mad on uc.Certificate_Entity_Id = mad.Module_id  AND uc.User_Id = mad.User_Id
	left outer join Modules as m on m.Module_Id=uc.Certificate_Entity_Id 
	left outer join Learner_Journeys as lj on lj.Journey_Id=uc.Certificate_Entity_Id
	' + @whereClause + ' ';
	SET @Query = @QueryWithoutLimit +@orderbyClause + @limitAndOffsetString;
	SET @CountQuery=N'
	SELECT COUNT(1) FROM ( ' + @QueryWithoutLimit + ' ) actualQuery';
	Select * from #applicableFilters;	
	EXEC (@Query);
	CREATE TABLE #countTable (totalCount int);
	INSERT INTO #countTable
	EXEC (@CountQuery);
	SELECT @totalCount=totalCount from #countTable;
END

GO
---- End of Script 73


CREATE OR ALTER PROCEDURE [dbo].[GetVideoAnalyticsDetails]
	@activityId INT,
	@offset INT,
	@fetchCount INT,
	@orderBy NVARCHAR(300),
	@orderByType NVARCHAR(300),
	@activityStatus NVARCHAR(300),
	@timezoneOffsetInMins INT,
	@isReport BIT
AS

BEGIN

--drop table if exists #tblQuestionUserResponses        
--drop table if exists #tblResponseDetails                
--drop table if exists #tblBaseQuestionIds 
--drop table if exists #tblQuestionIds        
--drop table if exists #tblQuestionResponseUserIds        
--drop table if exists #tblInterActiveQuestionDetails
--drop table if exists #tblUserQuestionAnalytics
--drop table if exists #tblActivities
--drop table if exists #tblModuleUsers
--drop table if exists #tblActivityViewDetail
--drop table if exists #tblActivityCompletionDetail
--drop table if exists #tblUserQuestionAttemptAnalytics

DECLARE @interActiveQuestionsAvailable BIT
DECLARE @QuestionColumnHeaders NVARCHAR(MAX)
DECLARE @QuestionTableColumns NVARCHAR(MAX)
DECLARE @Query NVARCHAR(MAX)
DECLARE @ColumnName AS NVARCHAR(MAX)

CREATE TABLE #tblActivities
(
    Activity_Id INT,
    language varchar(10)
)

CREATE TABLE #tblModuleUsers
(
    User_Id INT
)

CREATE TABLE #tblActivityViewDetail
(
    Activity_Id INT,
    User_Id INT,
    No_Of_Views INT,
    Last_Viewed_Date DATETIME,
    Duration INT,
	Completed_On DATETIME
)

CREATE TABLE #tblActivityCompletionDetail
(
    Activity_Id INT,
    User_Id INT,
    Completed_On DATETIME
)

declare @groupId varchar(max) = (select JSON_VALUE(Mapping_Meta_Data,'$.groupId') from Module_Activities_Mapping where Activity_Id = @activityId and Mapping_Meta_Data is not null and Mapping_Meta_Data <> '' and ISJSON(Mapping_Meta_Data) > 0)
SET @timezoneOffsetInMins = @timezoneOffsetInMins * -1

DECLARE @columnEncryptionEnabled BIT = (SELECT JSON_VALUE(Setting_Value,'$.piiDataEncyrpted') from Application_Settings WHERE Setting_Id = 41);

insert into #tblActivities(Activity_Id,language)
select 
Activity_Id as activityId,
JSON_VALUE(Mapping_Meta_Data,'$.contentLanguage') as contentLanguage 
from Module_Activities_Mapping 
where 
JSON_VALUE(Mapping_Meta_Data,'$.groupId') = @groupId 
or Activity_Id = @activityId

select Question_Id, 
dbo.StripHTML(JSON_VALUE(REPLACE(REPLACE(REPLACE(Question_Definition,'\',''),'"{','{'),'}"','}'),'$.questionObject.question.itemText')) as Question_Text,
ROW_NUMBER() OVER(PARTITION BY Question_Context_Id ORDER BY QUESTION_ID,Question_Context_Id) Sl_No 
into #tblBaseQuestionIds 
from Question_Collection 
where 
Question_Context_Id = @activityId
and Question_Context_Type = 1 
and Question_Definition is not null and Question_Definition <> '' and ISJSON(Question_Definition) > 0


select Question_Id, 
Activity_Id,
dbo.StripHTML(JSON_VALUE(REPLACE(REPLACE(REPLACE(Question_Definition,'\',''),'"{','{'),'}"','}'),'$.questionObject.question.itemText')) as Question_Text,
ROW_NUMBER() OVER(PARTITION BY Question_Context_Id ORDER BY QUESTION_ID,Question_Context_Id) Sl_No 
into #tblQuestionIds 
from Question_Collection 
inner join #tblActivities on #tblActivities.Activity_Id = Question_Collection.Question_Context_Id
where 
Question_Context_Type = 1 
and Question_Definition is not null 
and Question_Definition <> '' and ISJSON(Question_Definition) > 0

UPDATE 
    #tblQuestionIds
SET 
    #tblQuestionIds.Question_Text = #tblBaseQuestionIds.Question_Text
FROM 
    #tblBaseQuestionIds
    INNER JOIN #tblQuestionIds ON #tblBaseQuestionIds.Sl_No = #tblQuestionIds.Sl_No


IF EXISTS (select 1 from #tblQuestionIds)
BEGIN
		SET @interActiveQuestionsAvailable = 1

		SELECT @QuestionColumnHeaders= ISNULL(@QuestionColumnHeaders + ',','') 
			   + questionText
		FROM (SELECT QUOTENAME(Question_Text) as questionText FROM #tblBaseQuestionIds) AS columnNames

		SELECT @QuestionTableColumns= ISNULL(@QuestionTableColumns + ', ','') 
			+ columnName 
		FROM (SELECT QUOTENAME(Question_Text) + ' INT' as columnName FROM #tblBaseQuestionIds) AS columnNames

		CREATE TABLE #tblUserQuestionAttemptAnalytics
		(
			Activity_Id INT,
			User_Id INT
		)

		SET @Query = 'ALTER TABLE #tblUserQuestionAttemptAnalytics ADD ' + @QuestionTableColumns

		EXEC(@Query)

		SELECT 
		QUESTION_ID,
		USER_ID,
		USER_RESPONSE,
		UPDATED_ON,
		B.answer,
		B.isCorrect,
		B.isRewatched,
		ROW_NUMBER() OVER(PARTITION BY QUESTION_ID,USER_ID ORDER BY QUESTION_ID,USER_ID) ROW_NUM 
		INTO #tblQuestionUserResponses
		FROM Question_User_Responses A 
		OUTER APPLY OPENJSON(A.USER_RESPONSE_METADATA)
		with
		(
   			answer nvarchar(max) '$.answer',
   			isCorrect BIT '$.isCorrect',
   			isRewatched BIT '$.isRewatched'
		) B
		where User_Response_MetaData is not null and User_Response_MetaData != '' and ISJSON(User_Response_MetaData) > 0
 		and Question_Id IN
		(
   			select Question_Id from #tblQuestionIds --Question_Collection where Question_Context_Id = @activityId
		)
		OPTION (MAXDOP 1)

		select distinct USER_ID into #tblQuestionResponseUserIds from #tblQuestionUserResponses

		select * into #tblResponseDetails from #tblQuestionResponseUserIds 
		cross apply(select * from #tblQuestionIds) AQ

		select 
		#tblResponseDetails.Question_Id,
		#tblResponseDetails.Question_Text,
		#tblResponseDetails.Activity_Id,
		#tblResponseDetails.User_Id,
		USER_RESPONSE,
		UPDATED_ON,
		case when #tblQuestionUserResponses.Question_Id is null then 0 else COUNT(*) end as NoOfAttempts,
		min(CASE WHEN isCorrect=1 and ROW_NUM = 1 THEN 1 ELSE 0 END) IsCorrectedInFirstAttempts,
		case when #tblQuestionUserResponses.Question_Id is null then 0 else min(CASE WHEN isCorrect=1 and ROW_NUM = 1 THEN 0 ELSE 1 END) end as CorrectedInRepeatedAttempts,
		MAX(CASE WHEN isCorrect=1 THEN ROW_NUM ELSE 0 END) CorrectAttempts,
		case when #tblQuestionUserResponses.Question_Id is null then 1 else 0 end as NotAttempted 
		into #tblInterActiveQuestionDetails
		from #tblResponseDetails 
		left outer join #tblQuestionUserResponses on #tblQuestionUserResponses.Question_Id = #tblResponseDetails.Question_Id and #tblQuestionUserResponses.User_Id = #tblResponseDetails.User_Id
		GROUP BY #tblResponseDetails.QUESTION_ID,#tblResponseDetails.Question_Text,#tblResponseDetails.Activity_Id,
		#tblResponseDetails.User_Id,USER_RESPONSE,#tblQuestionUserResponses.UPDATED_ON,
		#tblQuestionUserResponses.Question_Id 
		order by #tblResponseDetails.User_Id

		select 
		User_Id,
		Activity_Id,
		sum(IsCorrectedInFirstAttempts) as CorrectInFirstAttempt,
		sum(CorrectedInRepeatedAttempts) as CorrectInRepeatedAttempt,
		sum(NotAttempted) as NotAttempted
		into #tblUserQuestionAnalytics
		from #tblInterActiveQuestionDetails group by User_Id,Activity_Id

		SET @Query = N'
		SELECT Activity_Id,User_Id, ' + @QuestionColumnHeaders + '
		FROM  
		(
		  SELECT Activity_Id,User_Id,NoOfAttempts,Question_Text
		  FROM #tblInterActiveQuestionDetails
		) AS SourceTable  
		PIVOT  
		(  
		  MAX(NoOfAttempts)  
		  FOR Question_Text IN (' + @QuestionColumnHeaders + ')  
		) AS PivotTable;
		'

		insert into #tblUserQuestionAttemptAnalytics EXEC(@Query)

END

insert into #tblModuleUsers
select
User_Id
from
Module_Activities_Mapping
inner join Module_Audiences on Module_Activities_Mapping.Module_Id =  Module_Audiences.Module_Id
where
Activity_Id = @activityId

insert into #tblActivityViewDetail
select 
Learner_Activity_Analytics.Activity_Id,
User_Id,
COUNT(1),
MAX(Start_Time),
SUM(DATEDIFF(second,Start_Time,End_Time)),
null
from Learner_Activity_Analytics
inner join #tblActivities on Learner_Activity_Analytics.Activity_Id = #tblActivities.Activity_Id
group by 
Learner_Activity_Analytics.Activity_Id,User_Id

insert into #tblActivityCompletionDetail
select
Learner_Activity_Completion.Activity_Id,
User_Id,
MAX(Completed_On)
from
Learner_Activity_Completion
inner join #tblActivities on Learner_Activity_Completion.Activity_Id = #tblActivities.Activity_Id
group by
Learner_Activity_Completion.Activity_Id,User_Id


UPDATE 
    #tblActivityViewDetail
SET 
    #tblActivityViewDetail.Completed_On = #tblActivityCompletionDetail.Completed_On
FROM 
    #tblActivityViewDetail
    INNER JOIN #tblActivityCompletionDetail ON #tblActivityViewDetail.Activity_Id = #tblActivityCompletionDetail.Activity_Id and #tblActivityViewDetail.User_Id = #tblActivityCompletionDetail.User_Id


;with tblActivityViewCleanup
AS
(
	select
	User_Id,
	ROW_NUMBER() OVER(PARTITION BY User_Id ORDER BY Completed_On desc) Row_No
	from
	#tblActivityViewDetail
)
delete from tblActivityViewCleanup where Row_No > 1

set @activityStatus =  case 
when @activityStatus = 'completed' then 'Completed'
when @activityStatus = 'started' then 'In Progress'
when @activityStatus = 'notStarted' then 'Not Started'
end

SELECT @ColumnName= ISNULL(@ColumnName + ',','') 
       + columnName
FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' + Field_Name + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames


SET @Query = N'select 
' + IIF(@isReport = 0,'#tblModuleUsers.User_Id as Id,','') + '
' + IIF(@isReport = 0,'COUNT(1) OVER() as TotalCount,','') + '
Users.User_Name as UserId,
Users.Display_Name as UserName,
case when User_Status = 1 then ''Active'' when User_Status = 2 then ''Inactive'' when User_Status = 3 then ''Locked'' when User_Status = 4 then ''Guest'' else ''Active'' end as UserStatus,
Users.Email as Email,
Language_Name as Language,
case 
when #tblActivityViewDetail.Activity_Id is not null and #tblActivityViewDetail.Completed_On is not null then ''Completed''
when #tblActivityViewDetail.Activity_Id is not null then ''In Progress''
else ''Not Started''
end as ActivityStatus,
CAST(SWITCHOFFSET(Completed_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME) as CompletedOn,
No_Of_Views as NoOfViews,
CAST(SWITCHOFFSET(Last_Viewed_Date,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME) as LastViewedDate,
' + IIF(@isReport = 0,'Duration as Duration,','Duration as DurationInSeconds,') + '
' + + IIF(@interActiveQuestionsAvailable = 1 ,'CorrectInFirstAttempt,CorrectInRepeatedAttempt,NotAttempted,' + @QuestionColumnHeaders + ',','') + '
' + @ColumnName +'
from 
#tblModuleUsers
left join #tblActivityViewDetail on #tblModuleUsers.User_Id = #tblActivityViewDetail.User_Id
' + + IIF(@interActiveQuestionsAvailable = 1 ,'left join #tblUserQuestionAnalytics on #tblActivityViewDetail.User_Id = #tblUserQuestionAnalytics.User_Id and #tblActivityViewDetail.Activity_Id = #tblUserQuestionAnalytics.Activity_Id','') + '
' + + IIF(@interActiveQuestionsAvailable = 1 ,'left join #tblUserQuestionAttemptAnalytics on #tblActivityViewDetail.User_Id = #tblUserQuestionAttemptAnalytics.User_Id and #tblActivityViewDetail.Activity_Id = #tblUserQuestionAttemptAnalytics.Activity_Id','') + '
left join #tblActivities on #tblActivityViewDetail.Activity_Id = #tblActivities.Activity_Id 
left join Constants_Language on #tblActivities.language = Constants_Language.Disprz_Language_Code
left join Users on #tblModuleUsers.User_Id = Users.User_Id
left join UDF_Summary on #tblModuleUsers.User_Id = UDF_Summary.User_Id
' + + IIF(@activityStatus = 'Completed' ,'where #tblActivityViewDetail.Activity_Id is not null and #tblActivityViewDetail.Completed_On is not null','') + '
' + + IIF(@activityStatus = 'In Progress' ,'where #tblActivityViewDetail.Activity_Id is not null and #tblActivityViewDetail.Completed_On is null','') + '
' + + IIF(@activityStatus = 'Not Started' ,'where #tblActivityViewDetail.Activity_Id is null ','') + '
' + +IIF(ISNULL(@columnEncryptionEnabled,0) = 1,'order by #tblActivityViewDetail.Completed_On' + ' ','order by [' + ISNULL(NULLIF (@orderBy, ''), 'UserName') + '] ' ) + 
+ ISNULL(@orderByType, 'Asc') + '
OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS 
FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY'

EXEC (@Query)

END

GO
---- End of Script 74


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
					WHEN Is_Complete = 1 THEN ACT.Recent_Activity_Completed_On
					ELSE NULL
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
---- End of Script 75


SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE or Alter PROCEDURE UpdateCoachingProgress  @coachingIds  NVARCHAR(MAX) = null, @ModuleId int = null,@UserId int = null,@IsDelete bit = 0
AS
BEGIN  
		DECLARE @coachingIdsSet NVARCHAR(MAX) 
		SET @coachingIdsSet = @coachingIds
		IF(@coachingIds is  null)
		BEGIN
			If(@IsDelete = 1)
				BEGIN
					select @coachingIdsSet =  STUFF((SELECT Distinct ',' + Cast(CM.Coaching_Id as nvarchar(max))
																from
																Coaching_Module_Mapping CM
																JOIN Coaching_Sessions CS on CS.Coaching_Id = CM.Coaching_Id 
																Where CM.Module_Id =@ModuleId AND  CS.Is_Completed = 0
																FOR XML PATH(''), TYPE
																).value('.', 'NVARCHAR(MAX)') 
																,1,1,'')
				END
				ELSE
				BEGIN
					select @coachingIdsSet =  STUFF((SELECT Distinct ',' + Cast(CM.Coaching_Id as nvarchar(max))
																from
																Coaching_Module_Mapping CM
																JOIN Coaching_Sessions CS on CS.Coaching_Id = CM.Coaching_Id 
																Where CM.Module_Id =@ModuleId AND  CS.Is_Completed = 0 AND CS.Coachee_User_Id = @userId
																FOR XML PATH(''), TYPE
																).value('.', 'NVARCHAR(MAX)') 
																,1,1,'')
				END


				If(@IsDelete = 1 AND  @ModuleId is not null)
				BEGIN
						Delete From  Coaching_Module_Mapping  where Module_Id = @ModuleId;
						Delete From  KPI_Cohorts_Module_Groups where Module_Id = @ModuleId
				END

		END
CREATE TABLE #tmpCoachingIds
(  
 coachingId int  
)  

CREATE TABLE #tmpCoachingDetails
(  
 coachingId int,  
 modulesCount int,
 modulesCompleted int
)

INSERT INTO #tmpCoachingIds  
Select CAST(value as INT) from string_split(@coachingIdsSet,',')  
  
  INSERT INTO #tmpCoachingDetails
  (coachingId,
  modulesCount,
  modulesCompleted)
  select
  CS.Coaching_Id, 
  COUNT(IsNull(CMM.Module_Id,0)) as moduleCount,
  MIN(IsNull(Cast(MA.Is_Complete as int),0)) as modulesCompleted 
  from Coaching_Sessions CS
  JOIN #tmpCoachingIds tmpCS on CS.Coaching_Id = tmpCS.coachingId
  LEFT Join Coaching_Module_Mapping CMM on CS.Coaching_Id = CMM.Coaching_Id
  Left Join  Module_Audiences MA on MA.Module_ID = CMM.Module_Id AND MA.Is_Complete = 1 AND MA.User_Id = CS.Coachee_User_Id
  Group by CS.Coaching_Id order by CS.Coaching_Id desc


UPDATE Coaching_Sessions Set Is_Completed = 1 FROM Coaching_Sessions CS JOIN #tmpCoachingDetails tmpCS on CS.Coaching_Id = tmpCS.coachingId AND tmpCS.modulesCompleted = 1 AND CS.Is_Completed <> 1

UPDATE Coaching_Sessions Set Is_Completed = 1 FROM Coaching_Sessions CS JOIN #tmpCoachingDetails tmpCS on CS.Coaching_Id = tmpCS.coachingId AND  tmpCS.modulesCount = 0 AND CS.Is_Completed <> 1

END

---- End of Script 76


CREATE OR ALTER TRIGGER [TrgAfterUpdate_Users] ON [dbo].[Users]
FOR UPDATE  
AS  

INSERT INTO Users_Status_Log
(
User_Id,
Old_User_Status,
New_User_Status,
Changed_On,
Updated_On
)
select
inserted.User_Id,
deleted.User_Status,
inserted.User_Status,
GETUTCDATE(),
GETUTCDATE()
from inserted
INNER JOIN deleted on inserted.User_Id = deleted.User_Id
where inserted.User_Status <> deleted.User_Status

DECLARE @ColumnEncrytpionEnabled NVARCHAR(50)
SET @ColumnEncrytpionEnabled = (SELECT JSON_VALUE(Setting_Value,'$.piiDataEncyrpted') From Application_Settings Where Setting_Id = 41)

IF (('true' <> @ColumnEncrytpionEnabled) AND (select cast(JSON_VALUE(Setting_Value,'$.maskInActiveUsers') as BIT) from Application_Settings where Setting_Id = 41) = 1)
BEGIN
	DECLARE @Query NVARCHAR(MAX)
	SET @Query = 'Update
	Users
	SET 
	First_Name = dbo.MaskString(First_Name,''X'', DEFAULT),
	Last_Name = dbo.MaskString(Last_Name,''X'', DEFAULT),
	Email = dbo.MaskString(Email,''X'', DEFAULT),
	Mobile_Number = dbo.MaskString(Mobile_Number,''X'', 1)
	Where User_Id in
	(
		select
		inserted.User_Id
		from inserted
		INNER JOIN deleted on inserted.User_Id = deleted.User_Id
		where inserted.User_Status <> deleted.User_Status
		and inserted.User_Status = 2
	)'
	EXEC(@Query)
END


GO

ALTER TABLE [dbo].[Users] ENABLE TRIGGER [TrgAfterUpdate_Users]
GO
---- End of Script 77


/****** Object:  View [dbo].[FlashCard_Analytics_By_User_Card_View]    Script Date: 1/30/2020 2:44:02 PM ******/
DROP VIEW [dbo].[FlashCard_Analytics_By_User_Card_View]
GO
/****** Object:  View [dbo].[FlashCard_Analytics_By_User_Card_View]    Script Date: 1/30/2020 2:44:02 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE VIEW [dbo].[FlashCard_Analytics_By_User_Card_View] AS      

SELECT	la.S_No + 1 Card_Number,
		Display_Name User_Full_Name,
		la.Time_Spent,
		u.User_Id,
		la.Activity_Id,
		JSON_VALUE(qr.User_Response_MetaData, '$.score') Score,
		ISNULL(JSON_VALUE(qr.User_Response_MetaData, '$.pastAttemptsCount'), 0) + 1 Attempts,
		CASE
		WHEN ISJSON(fp.Page_MetaData) = 1  AND JSON_VALUE(fp.Page_MetaData, '$.isQuizTemplate') = 'true' THEN
			'Question Card'
		ELSE 
			'Flash Card'
		END Card_Type
FROM (
	SELECT (ROW_NUMBER() OVER (PARTITION BY FlashCard_Activity_Id ORDER BY Page_Sequence)) - 1 S_No, *
	FROM FlashCard_Activity_Pages
) fp
INNER JOIN (
	SELECT	[KEY] S_No, 
		MAX(CAST(ISNULL(Value, 0) AS DECIMAL)) Time_Spent,
		a.Activity_Id,
		la.User_Id
	FROM Learner_Activity_Analytics la
	INNER JOIN Activities a on a.Activity_Id = la.Activity_Id
	CROSS APPLY
	OPENJSON(Meta_Data, '$')
	WHERE ISJSON(Meta_Data) = 1
	and a.Activity_Type_Id = 12
	GROUP BY [KEY], a.Activity_Id, la.User_Id
) la on fp.FlashCard_Activity_Id = la.Activity_Id and fp.S_No = la.S_No
INNER JOIN Users u on u.User_Id = la.User_Id
LEFT JOIN Question_Collection qc 
	on	qc.Question_Context_Id = la.Activity_ID 
	and qc.Question_Context_Type = 3
	and JSON_VALUE(IIF(fp.Page_MetaData <> '', fp.Page_MetaData, null), '$.questionId') = qc.Question_Id
LEFT JOIN Question_User_Responses qr on qc.Question_Id = qr.Question_Id and qr.User_Id = u.User_Id


GO
---- End of Script 78


CREATE OR ALTER VIEW [dbo].[FlashCard_Analytics_By_User_View] AS      

SELECT	Display_Name User_Full_Name,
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


---- End of Script 79


ALTER TABLE Content_Provider_Permissions
ADD CONSTRAINT Default_ContentProviderPermissions_Id
DEFAULT NEWSEQUENTIALID() FOR Id;
---- End of Script 80


UPDATE Application_Settings 
SET Setting_Value = JSON_MODIFY(Setting_Value, '$.webEntitlements.isContentPermissionsEnabled', CAST(0 AS BIT)) 
WHERE Setting_Id = 33
---- End of Script 81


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
  LOWER(M.Module_Name) AS Module_Name,    
  Module_Description,    
  LOWER(MT.Type_Name) AS Module_Type,  
  M.Search_Keywords,
  M.Search_Priority,
  M.Target_Competency_Level,
  M.Module_State,
  CASE
  when M.Module_Type=3  THEN     
	   (SELECT  Partner_Name FROM MOOC_PARTNERS     
	   WHERE Partner_Id in (SELECT Partner_Id from MOOC_Course_Catalog    
	   where MOOC_Course_ID = M.Module_LessonId))      
  WHEN M.Module_Type=1 and ltrim(rtrim(isnull(M.Module_Metadata, ''))) != '' THEN     
   isnull((Select Partner_Name from MOOC_Partners where Partner_Id = JSON_VALUE(M.Module_Metadata,'$.moduleCourseType')), isnull(MT.pluralForm, MT.type_name))
  ELSE isnull(MT.pluralForm, MT.type_name)
  END AS Partner_Name,
  cpmv.Provider_Id,
  U.UDF_Associations AS UDF_Associations,
  MF.UDF_Fields_With_Restriction AS UDF_Fields_With_Restriction,
  CASE
  WHEN  ISJSON(Module_Metadata) = 1 AND JSON_VALUE(Module_Metadata, '$.targetAudienceFor') = 2 THEN
		0
	ELSE
		1
	END AS Check_Learner_Discoverability, 
  MTAG.Module_Tags,
  MTAG.Primary_Module_Tags,
  MTAG.Secondary_Module_Tags,
  CASE
  --2. It is either a Live Module or published Live/selfpaced Module having Allow_Self_Enrollment set to true
  WHEN ( M.Module_Type = 2 or (M.Module_State in (2,4))) and M.Allow_Self_Enrollment = 1 THEN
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
  CASE WHEN (M.Module_Type = 1 AND M.Module_State NOT in (2,4)) -- To filter out the re-opened / draft modules for the enrolled users setting this as NULL
  THEN NULL
  ELSE 
  ma.Enrolled_User_Ids END as Enrolled_User_Ids,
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
  END as Estimated_Duration,

  CASE 
  WHEN m.Module_Type = 2 and Module_Metadata is not null and Module_Metadata <> '''' and ISJSON(Module_Metadata) > 0 THEN  -- for Live take the session scheduled date
	cast(JSON_VALUE(m.Module_Metadata, '$.scheduledDate') as datetime2)
  WHEN m.Module_Type = 4 THEN --for ILT module take the latest batch date
	ISNULL(B.Batch_Start_date, B.Batch_End_date)
  ELSE
	m.Module_Publish_Date
  END as Module_Publish_Date,

  CASE
  WHEN m.Module_Type = 1 and Module_Metadata is not null and Module_Metadata <> '''' and ISJSON(Module_Metadata) > 0 THEN
	--check if lock due date is enabled
	IIF((CAST(ISNULL(JSON_VALUE(m.Module_Metadata, '$.isFixedDueDate'), 0) as bit) = 1 AND CAST(ISNULL(JSON_VALUE(m.Module_Metadata,'$.isDueLockNeeded'),0) as bit) = 1), m.Module_Due_date, null)
  ELSE
	null
  END as Fixed_Due_Date

FROM Modules M
inner join Content_Providers_Modules_View cpmv on cpmv.Module_ID = M.Module_ID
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
		max(batch_start_date) Batch_Start_Date,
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
	and Batch_Status in (
		2, --published
		3, --completed
		4 --republished
	)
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
---- End of Script 82


SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE or alter  procedure UpdateCompletionPercentForLiveModules  
@newPercent int ,
@oldPercent int        
as                    
create Table #TobeUpdatedUsers(        
 userId int,        
 moduleId int,
 eventIdentifier varchar(100)
)        
if(@newPercent < @oldPercent)        
begin        
 Insert into #TobeUpdatedUsers        
 select MA.User_Id,MA.Module_ID,
 case when Convert(decimal,JSON_VALUE(MA.Audience_Metadata,'$.sessionDuration')) > 0 AND Convert(decimal,JSON_VALUE(MA.Audience_Metadata,'$.replayAttendedDuration')) > 0 
	then 'onAttendLiveClassAndWatchRecordingReplay'
	when Convert(decimal,JSON_VALUE(MA.Audience_Metadata,'$.replayAttendedDuration')) > 0  then 'onWatchRecordingReplay'
	else 'onAttendLiveClass'end as eventIdentifier 
	from Module_Audiences MA inner join Modules M on M.Module_ID = MA.Module_ID and M.Module_Type = 2 and MA.Completion_Percentage >= @newPercent and MA.Completion_Percentage < @oldPercent and MA.Audience_Metadata <>'' and ISJSON(MA.Audience_Metadata)>0      
        
  UPDATE MA    
  set MA.Completion_Percentage=100 ,        
  MA.Is_Complete = 1,        
  MA.Completed_On=GETDATE(),        
  MA.Updated_On = GETDATE()    
  FROM Module_Audiences MA    
  inner join #TobeUpdatedUsers u on u.userId = MA.User_Id and u.moduleId = MA.Module_ID  
  
end        
else        
 begin               
  create Table #TobeRecomputed(        
   userId int,        
   moduleId int,        
   completionPercentage decimal
  )        
  Insert into #TobeRecomputed        
  select MA.User_Id,MA.Module_ID,
  case when convert(decimal,JSON_VALUE(MA.Audience_Metadata,'$.sessionDuration')) > 0
  then
  ((convert(decimal,JSON_VALUE(MA.Audience_Metadata,'$.sessionAttendedDuration'))+convert(decimal,ISNULL(JSON_VALUE(MA.Audience_Metadata,'$.replayAttendedDuration'),0)))/Convert(decimal,JSON_VALUE(MA.Audience_Metadata,'$.sessionDuration')))*100
  else MA.Completion_Percentage 
  end as newPercentage  from Module_Audiences MA inner join Modules M on M.Module_ID = MA.Module_ID and M.Module_Type = 2 and MA.Completion_Percentage > @newPercent  and MA.Audience_Metadata <>'' and ISJSON(MA.Audience_Metadata) > 0 

  update MA        
  set MA.Completion_Percentage= u.completionPercentage,        
   MA.Is_Complete = 0,        
   MA.Completed_On=null,        
   MA.Updated_On = GETDATE()        
  FROM Module_Audiences MA    
  inner join #TobeRecomputed u on u.userId = MA.User_Id and u.moduleId = MA.Module_ID  and u.completionPercentage < @newPercent  
    
  DELETE fLog FROM Leaderboard_Log  fLog      
  inner join #TobeRecomputed u on u.userId = fLog.User_Id and u.moduleId = fLog.Event_Entity_Id  and u.completionPercentage < @newPercent   
  where Event_Identifier = 'onAttendLiveClass' or Event_Identifier = 'onAttendLiveClassAndWatchRecordingReplay' or Event_Identifier = 'onWatchRecordingReplay' 
                
 end        
select * from #TobeUpdatedUsers  
go
---- End of Script 83


IF OBJECT_ID ('Constants_Email_Types', 'U') IS NOT NULL
BEGIN

	-- Updating the email notification description
	UPDATE Constants_Email_Types set Email_Type_Description = N'{term_learner_1} has to be notified when a {term_skillmaster_1} evaluate his/her response to a Subjective Assessment' where Email_Type_Id = 62

END

GO

IF OBJECT_ID ('Constants_Notification_Types', 'U') IS NOT NULL
BEGIN

	-- Updating the platform notification description
	UPDATE Constants_Notification_Types set Notification_Description = N'Some changes have been made to your {term_journey_1}' where Notification_Type_Id = 41

END

GO
---- End of Script 84


IF (SELECT CAST(JSON_QUERY(Setting_Value, '$.lxpOnboardingConfiguration') AS NVARCHAR(max)) FROM Application_settings WHERE Setting_Id = 42) IS NULL
BEGIN
	PRINT 'Adding new setting for lxp onboarding configuration under Setting_Id = 42';
	UPDATE Application_settings
	SET Setting_Value = JSON_MODIFY(Setting_Value, '$.lxpOnboardingConfiguration', 
			JSON_QUERY('{"enabled": false}')
		)
	WHERE Setting_Id = 42;
END
ELSE 
	PRINT 'Setting for lxp onboarding configuration already present under Setting_Id = 42';
GO
---- End of Script 85


SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

IF OBJECT_ID ('User_Onboarding_Log', 'U') IS NULL
BEGIN
CREATE TABLE [dbo].[User_Onboarding_Log](
	[Global_Row_Id] [timestamp] NOT NULL,
	[User_Id] [int] NOT NULL,
	[Step_Id] [int] NOT NULL,
	[Skip] [bit] NOT NULL,
	[User_Action] [nvarchar](max) NULL,
	[Updated_On] [datetime] NOT NULL,
 CONSTRAINT [PK_User_Onboarding_Log] PRIMARY KEY CLUSTERED 
(
	User_Id, Step_Id
)
) ON [PRIMARY]


ALTER TABLE [dbo].[User_Onboarding_Log] ADD  CONSTRAINT [DF_User_Onboarding_Log_Updated_On]  DEFAULT (getutcdate()) FOR [Updated_On]

ALTER TABLE [dbo].[User_Onboarding_Log]  WITH CHECK ADD CONSTRAINT [FK_User_Onboarding_Log_User_Onboarding_Steps] FOREIGN KEY([Step_Id])
REFERENCES [dbo].[User_Onboarding_Steps] ([Step_Id])

ALTER TABLE [dbo].[User_Onboarding_Log] CHECK CONSTRAINT [FK_User_Onboarding_Log_User_Onboarding_Steps]

END
GO
---- End of Script 86


SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

IF OBJECT_ID ('User_Onboarding_Steps', 'U') IS NULL
BEGIN
CREATE TABLE [dbo].[User_Onboarding_Steps](
	[Step_Id] [int] IDENTITY(1,1) NOT NULL,
	[Step_Name] [nvarchar](1000) NOT NULL,
 CONSTRAINT [PK_User_Onboarding_Steps] PRIMARY KEY CLUSTERED 
(
	[Step_Id] ASC
)
) ON [PRIMARY]

Insert into User_Onboarding_Steps(Step_Name) values('Role Selection')
Insert into User_Onboarding_Steps(Step_Name) values('Skill Selection')
Insert into User_Onboarding_Steps(Step_Name) values('Avatar Selection')

END
GO
---- End of Script 87


/****** Object:  View [dbo].[Content_Providers_Modules_View]    Script Date: 9/21/2020 ******/
DROP VIEW IF EXISTS [dbo].[Content_Providers_Modules_View]
GO
/****** Object:  View [dbo].[Content_Providers_Modules_View]    Script Date: 9/21/2020 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


CREATE VIEW [dbo].[Content_Providers_Modules_View] AS      
	SELECT 
		CASE 
			WHEN m.Module_Type=3 THEN mp.Partner_Id
			WHEN M.Module_Type=1 and ISJSON(Module_Metadata) = 1 AND 
				JSON_VALUE(M.Module_Metadata,'$.moduleCourseType') >= 20000 AND 
				JSON_VALUE(M.Module_Metadata,'$.moduleCourseType') < 30000 THEN 20000
			ELSE 0
		END AS Provider_Id, 
		CASE 
			WHEN m.Module_Type=3 THEN mp.Partner_Name
			WHEN M.Module_Type=1 and ISJSON(Module_Metadata) = 1 AND 
				JSON_VALUE(M.Module_Metadata,'$.moduleCourseType') >= 20000 AND 
				JSON_VALUE(M.Module_Metadata,'$.moduleCourseType') < 30000 THEN 'Go1'
			ELSE 'Self-Paced Modules'
		END AS Provider_Name, m.Module_ID
	FROM Modules m
	LEFT JOIN MOOC_Course_Catalog mcc ON m.Module_LessonId = mcc.MOOC_Course_ID
	LEFT JOIN MOOC_Partners mp ON mp.Partner_Id = mcc.Partner_ID
GO

---- End of Script 88
