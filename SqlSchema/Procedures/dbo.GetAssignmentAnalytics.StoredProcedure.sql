CREATE OR ALTER PROCEDURE [dbo].[GetAssignmentAnalytics]
	@assignmentIds NVARCHAR(MAX),
	@isPaginated bit = 0,
	@adminUserId INT,
	@offSet INT = 0,
	@rowCount INT = 100,
	@isUDFFilterToBeApplied bit = 0,
	@udfFilterJson NVARCHAR(MAX) = null,
	@totalUserCount INT = 0 OUTPUT,
	@participantStatus INT = 10,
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

DECLARE @ParticipantStatus_NotStarted INT = 0;
DECLARE @ParticipantStatus_InProgress INT = 1;
DECLARE @ParticipantStatus_Submitted INT = 2;
DECLARE @ParticipantStatus_SubmittedAndNotGraded INT = 3;
DECLARE @ParticipantStatus_SubmittedAndGraded INT = 4;
DECLARE @ParticipantStatus_SubmittedAndGradedByManager INT = 7;
DECLARE @ParticipantStatus_AllLearners INT = 10;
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
	DECLARE @isSubAdmin BIT = 0;
	DECLARE @isFilterApplied BIT = 0;

	
	IF EXISTS(SELECT * FROM Admin_User_Data_Access_Restrictions WHERE Admin_User_Id  = @adminUserId)
	BEGIN
		SET @isSubAdmin = 1
	END

	IF (@isSubAdmin = 1 OR 
		(@firstName IS NOT NULL OR 
		@lastName IS NOT NULL OR 
		@userNameForEncryption IS NOT NULL OR 
		@emailForEncryption IS NOT NULL OR 
		@searchStringForEncryption IS NOT NULL OR 
		@userName IS NOT NULL OR 
		@email IS NOT NULL OR 
		@searchText IS NOT NULL OR 
		@udfFilterJson IS NOT NULL)
		)
	BEGIN
		SET @isFilterApplied = 1
	END


	IF (@isFilterApplied = 1)
		BEGIN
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
	END

	CREATE TABLE #tblUserIds ( UserId INT, DisplayName NVARCHAR(MAX), UpdatedOn Datetime )

	Declare @participationStatusFilter nvarchar(max)
	SET @participationStatusFilter= ''
	IF @participantStatus <> @ParticipantStatus_AllLearners AND @participantStatus <> @ParticipantStatus_NotStarted 
	BEGIN
        SET @participationStatusFilter ='INNER Join 
										(SELECT Participant_User_Id as User_Id  FROM Assignment_Participants a 
										JOIN #tblActivityIds t ON a.Assignment_Id = t.Activity_ID
										LEFT JOIN Learner_Activity_Completion lac ON lac.Activity_ID = t.Activity_ID
										WHERE Participant_Status =  '+ cast(@participantStatus as nvarchar(20)) +
										CASE 
											WHEN @participantStatus = @ParticipantStatus_SubmittedAndGraded THEN 
    											' OR Participant_Status = ' + CAST(@ParticipantStatus_SubmittedAndGradedByManager AS NVARCHAR)
											ELSE ''
										END + '
										) as US
										ON Module_Audiences.User_Id = US.User_Id
										' 						
	END

	Declare @paginatedQuery nvarchar(max)
	Set @paginatedQuery = '	INSERT INTO #tblUserIds  
							SELECT DISTINCT Module_Audiences.User_Id,' + IIF ('true' = @ColumnEncrytpionEnabled, 'null', ' U.Display_Name') + ',U.Updated_On
							FROM Module_Audiences 
							'+@participationStatusFilter +'
							'+IIF((@isFilterApplied = 1), 'INNER JOIN #tblFilteredUserIds ON #tblFilteredUserIds.User_Id = Module_Audiences.User_Id','') +'
							Inner Join Users U on Module_Audiences.User_Id= U.User_Id
							WHERE Module_ID = ' + cast(@moduleId as nvarchar(20)) +''
							+case when @isPaginated = 1
							then
							+' ORDER BY '+IIF('true' = @ColumnEncrytpionEnabled,' U.Updated_On',' U.Display_Name') 
							+' OFFSET '+cast(@offSet as nvarchar(20))+' ROWS 
							FETCH NEXT '+cast(@rowCount as nvarchar(20))+' ROWS ONLY
							'
							else ' ORDER BY '+IIF('true' = @ColumnEncrytpionEnabled,' U.Updated_On',' U.Display_Name') end
							+
							'
	'

	EXEC(@paginatedQuery)

	CREATE TABLE #tblTotalUserInModule
	(
		User_Id INT
	)
	DECLARE @totalUserQuery nvarchar(max)
	SET @totalUserQuery='	INSERT INTO #tblTotalUserInModule
							SELECT DISTINCT m.User_Id AS User_Id
							FROM Module_Audiences m
							'+IIF((@isFilterApplied = 1),'INNER JOIN #tblFilteredUserIds f  ON m.User_Id = f.User_Id' ,'')+'
							WHERE Module_ID=  '+cast(@moduleId as nvarchar(20)) +''


	EXEC(@totalUserQuery)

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
	INNER JOIN #tblUserIds USER_IDS ON USER_IDS.UserId = Users.User_Id
	left join User_Meta_Data on Users.User_Id = User_Meta_Data.User_Id
	left join Organisation_Meta_Data_Definitions on User_Meta_Data.Field_Id = Organisation_Meta_Data_Definitions.Field_Id
	left join User_Defined_Fields_List_Master on User_Meta_Data.Field_Id = User_Defined_Fields_List_Master.Field_Id and User_Meta_Data.Field_Value = cast(User_Defined_Fields_List_Master.List_Item_Id as nvarchar(300))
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

	CREATE TABLE #tblTotalParticipants
	(
	User_Id int,
	Participant_Status int
	)

	INSERT INTO #tblTotalParticipants
	SELECT 
	distinct Participant_User_Id as User_Id,
	CASE WHEN Activity_Score IS NOT NULL THEN 4 ELSE Participant_Status END as Participant_Status
	from Assignment_Participants ap
	JOIN #tblActivityIds ac on ap.Assignment_Id = ac.Activity_ID
	LEFT JOIN Learner_Activity_Completion lac on lac.User_Id = ap.Participant_User_Id and lac.Activity_Id =  ac.Activity_ID

	INSERT INTO #tblTotalParticipants
	SELECT 
	u.User_Id as User_Id,
	0 as Participant_Status
	FROM #tblTotalUserInModule u
	left join #tblTotalParticipants tp ON u.User_Id = tp.User_Id
	WHERE tp.User_Id IS NULL

	DECLARE @filterQuery NVARCHAR(MAX) 
	SET @filterQuery = '';
	IF @participantStatus = @ParticipantStatus_AllLearners
	Begin
		SET @totalUserCount =  (SELECT COUNT(User_Id) FROM #tblTotalUserInModule)
	End
	ELSE 
	Begin
		SET @totalUserCount =  (SELECT COUNT(User_Id) FROM #tblTotalParticipants where Participant_Status =  @participantStatus)
		SET @filterQuery = ' where Participant_Status = '+cast(@participantStatus as varchar(10))+' '
	END

	DECLARE @aliasForUserFullName NVARCHAR(100) 
	SET @aliasForUserFullName = case when @isReport = 1 then '[User Name]' else '[User Full Name]' end
	DECLARE @aliasForUserName NVARCHAR(100) 
	SET @aliasForUserName = case when @isReport = 1 then '[User Id]' else '[User Name]' end

	--Mark Score as NULL if not completed--
	DECLARE @activityId int = (select top 1 Activity_ID from #tblActivityIds)
	DECLARE @minEvaluators INT = 1;
	DECLARE @passPercentage INT = 0;
	DECLARE @isPassNeeded BIT = 0;
	DECLARE @evaluatorType INT = 0;

	;WITH activityMetaInformation AS
	(
		SELECT 
			ami.passPercentage AS passPercentage,
			ami.isPassNeeded AS isPassNeeded,
			ami.minEvaluatorCount AS minEvaluators,
			ami.evaluatorType AS evaluatorType
		FROM Activities
		CROSS APPLY OPENJSON(Activity_Meta_Information) 
		WITH (
			passPercentage INT,
			isPassNeeded BIT,
			minEvaluatorCount INT,
			evaluatorType INT
		) ami
		WHERE Activity_ID = @activityId
		AND ISJSON(Activity_Meta_Information) = 1
	)
	SELECT 
		@minEvaluators = minEvaluators,
		@passPercentage = passPercentage,
		@isPassNeeded = isPassNeeded,
		@evaluatorType = evaluatorType
	FROM activityMetaInformation;


	IF (@isPassNeeded=1)
	BEGIN
		CREATE TABLE #gradedByEvaluators (User_Id int, Total_Evaluations INT, Graded_Evaluations INT)
		
		INSERT INTO #gradedByEvaluators
		SELECT 
			ap.Participant_User_Id,
			COUNT(apm.Evaluator_Id) AS Total_Evaluations,
			SUM(CASE WHEN apm.Is_Evaluated = 1 THEN 1 ELSE 0 END) AS Graded_Evaluations
		FROM Assignment_Participants ap
		LEFT JOIN Assignment_Participants_Metadata apm ON ap.Assignment_Id = apm.Assignment_Id AND ap.Participant_User_Id = apm.Participant_User_Id
		WHERE ap.Assignment_Id = @activityId
		GROUP BY ap.Participant_User_Id;

		UPDATE A
			SET A.User_Score = NULL
		FROM #tblAssignmentUserScores A
		JOIN #gradedByEvaluators G ON A.User_Id = G.User_Id
		WHERE (G.Graded_Evaluations < @minEvaluators AND G.Graded_Evaluations <> G.Total_Evaluations)
		AND @evaluatorType = 0 -- specific people

	END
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
	case when Participant_Status = '+CAST(@ParticipantStatus_SubmittedAndNotGraded AS NVARCHAR)+' then null else User_Score end as [User Score],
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
	case when Participant_Status = '+CAST(@ParticipantStatus_NotStarted AS NVARCHAR)+' then
	''Not Started''
	when Participant_Status = '+CAST(@ParticipantStatus_InProgress AS NVARCHAR)+' then
	''In Progress''
	when Participant_Status IN('+CAST(@ParticipantStatus_Submitted AS NVARCHAR)+','+CAST(@ParticipantStatus_SubmittedAndNotGraded AS NVARCHAR)+') then
	''Submitted and Not Graded''
	when Participant_Status = '+CAST(@ParticipantStatus_SubmittedAndGraded AS NVARCHAR)+' then
	''Submitted and Graded'' else
		null
	end as [Participant Status],
	Module_Audiences.Published_On as [Enrolled On],
	case when Participant_Status != '+CAST(@ParticipantStatus_NotStarted AS NVARCHAR)+' then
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
	'+@filterQuery + 
	''

	EXEC(@Query)

END
GO
