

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
	@batchIds nvarchar(max),
	@sortColumn nvarchar(max) = 'batchStartDate',
	@includeCompletedBatch BIT = 1,
	@searchText NVARCHAR(MAX) = NULL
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
--declare	@sortColumn nvarchar(max) = 'batchName'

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
	batchSessionsJson NVARCHAR(MAX),
	batchAttachmentsJson NVARCHAR(MAX)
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

IF(@filter = 2 OR @includeCompletedBatch = 0)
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
	' + IIF(@includeCompletedBatch = 0 AND @filter <> 2, ' LEFT JOIN #userBatches on mb.Batch_Id = #userBatches.batchId ', '') + '
	'+IIF(@isBatchFilter = 1, 'INNER JOIN #tblfilterBatches on mb.Batch_Id = #tblfilterBatches.batchId','')+'
	WHERE mb.Batch_Status <> 1 
	' + IIF(@includeCompletedBatch = 0 AND @filter <> 2, ' AND (mb.Batch_Id = #userBatches.batchId OR mb.Batch_Status <> 3) ', '') + ' 
	AND mb.Module_Id = '+ CAST(@moduleId as NVARCHAR(100))  +
	CASE WHEN @searchText IS NOT NULL OR @searchText <> ''
	THEN
	' and mb.Batch_Name like(''%'+@searchText+'%'')'
	ELSE 
	''
	END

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
	) as batchSessionsJson,
	(
		SELECT fa.Orginal_File_Url as fileUrl, fa.Attachment_Id as attachmentId
			FROM File_Attachments as fa
			WHERE ( fa.Attachment_Context_Id = mb.Module_Id AND fa.Attachment_Context_Type = 8 )
				OR ( fa.Attachment_Context_Id = mb.Batch_Id AND fa.Attachment_Context_Type = 7 )
			FOR JSON PATH
	) as batchAttachmentsJson
	from Module_Batches mb
	JOIN Users u on mb.Created_By = u.User_Id
	'+ IIF((@filter = 2), ' JOIN #userBatches on mb.Batch_Id = #userBatches.batchId ','') +'
	' + IIF(@includeCompletedBatch = 0 AND @filter <> 2, ' LEFT JOIN #userBatches on mb.Batch_Id = #userBatches.batchId ', '') + '
	'+IIF(@isBatchFilter = 1, 'INNER JOIN #tblfilterBatches on mb.Batch_Id = #tblfilterBatches.batchId','')+'
	WHERE mb.Batch_Status <> 1 
	' + IIF(@includeCompletedBatch = 0 AND @filter <> 2, ' AND (mb.Batch_Id = #userBatches.batchId OR mb.Batch_Status <> 3) ', '') + '
	AND mb.Module_Id = '+ CAST(@moduleId as NVARCHAR(100)) +
	+
	CASE WHEN @searchText IS NOT NULL OR @searchText <> ''
	THEN
	' and mb.Batch_Name like(''%'+@searchText+'%'')'
	ELSE 
	''
	END
	+
	' ORDER BY '+	
	  CASE
        WHEN  @sortColumn = 'batchName' THEN 'mb.Batch_Name' 
		WHEN  @sortColumn = 'batchStartDate' THEN 'mb.Batch_Start_Date'
        WHEN @sortColumn = 'batchEndDate' THEN 'mb.Batch_End_Date'
        ELSE 'mb.Batch_Id' 
		END+' 
	   '+ @sortOrder +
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
	batchSessionsJson,
	batchAttachmentsJson from #batchesList INNER JOIN Users ON #batchesList.batchAuthorId = Users.User_Id
EXEC(@audiencesQuery);

END
GO
---- End of Script 1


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

	-- DROP TABLE IF EXISTS #tmpCardAnalytics
	-- DROP TABLE IF EXISTS #tblUserIds
	-- DROP TABLE IF EXISTS #tblActivityIds
	-- DROP TABLE IF EXISTS #tblFlashCardAnalytics	

	CREATE TABLE #tmpCardAnalytics 
	(
		Card_Number int,
		FlashCard_Activity_Id int,
		Card_Type NVARCHAR(max),
		Attempts int,
		questionId int
	)


	CREATE TABLE #tblUserIds
	(
		userId INT
	)

	Create table #tblFlashCardAnalytics	
	(	
		Card_Number int,	
		Time_Spent int,	
		Activity_Id int,	
		User_Id int	
	)

	CREATE TABLE #tblActivityIds
	(
		Activity_ID INT
	);

		INSERT INTO #tblUserIds
			SELECT DISTINCT(ma.USER_ID) from 
				dbo.GetAllowedUserIdsForAdminAccess(@adminUserId) aui
				JOIN Module_Audiences ma 
				ON ma.User_id = aui.user_Id
		

		INSERT INTO #tblActivityIds
	SELECT VALUE from string_split(@activityIds,',');

		IF  EXISTS (SELECT 1 FROM #tblUserIds)
		BEGIN
			SET @userFilterQuery = 'Inner Join #tblUserIds tui on la.user_id = tui.userId'
		END

	SET @Query = N'
		Insert Into #tblFlashCardAnalytics	
		SELECT	[KEY] + 1 Card_Number, 	
		MAX(CAST(ISNULL(Value, 0) AS bigint)) Time_Spent,	
		la.Activity_Id,	
		la.User_Id	
		FROM Learner_Activity_Analytics la		
		INNER JOIN #tblActivityIds on la.Activity_Id = #tblActivityIds.Activity_ID	
		'+ @userFilterQuery+ '
		CROSS APPLY	
		OPENJSON(Meta_Data, ''$'')	
		WHERE ISJSON(Meta_Data) = 1	
		GROUP BY [KEY], la.Activity_Id, la.User_Id'


	EXEC(@Query)

	INSERT into #tmpCardAnalytics
	SELECT  (ROW_NUMBER() OVER (PARTITION BY FlashCard_Activity_Id ORDER BY Page_Sequence)) Card_Number,
			FlashCard_Activity_Id,
			CASE
			WHEN ISJSON(Page_MetaData) = 1  AND JSON_VALUE(Page_MetaData, '$.isQuizTemplate') = 'true' THEN
				'Question Card'
			ELSE 
				'Flash Card'
			END as Card_Type,
			CASE
			WHEN ISJSON(Page_MetaData) = 1  AND JSON_VALUE(Page_MetaData, '$.isQuizTemplate') = 'true' THEN
				ISNULL(JSON_VALUE(Page_MetaData, '$.questionConfig.reattemptCount'), 0) + 1
			ELSE
				null
			END as Attempts,
			JSON_VALUE(IIF(fp.Page_MetaData <> '', fp.Page_MetaData, null), '$.questionId')
		FROM FlashCard_Activity_Pages fp
		join #tblActivityIds ai
		on fp.FlashCard_Activity_Id = ai.Activity_ID


	SET @Query =N'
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
	#tmpCardAnalytics fp
	LEFT JOIN #tblFlashCardAnalytics la on la.Card_Number = fp.Card_Number and la.Activity_ID = fp.FlashCard_Activity_Id 
	LEFT JOIN Question_Collection qc 
		on	qc.Question_Context_Id = la.Activity_ID 
		and qc.Question_Context_Type = 3
		and fp.questionId = qc.Question_Id
	LEFT JOIN Question_User_Responses qr on qc.Question_Id = qr.Question_Id and qr.User_Id = la.User_Id
	INNER JOIN Module_Activities_Mapping mam on fp.FlashCard_Activity_Id = mam.Activity_Id
	INNER JOIN #tblActivityIds on fp.FlashCard_Activity_Id = #tblActivityIds.Activity_ID
	GROUP BY fp.FlashCard_Activity_Id, fp.Card_Number, fp.Card_Type, fp.Attempts,mam.Mapping_Meta_Data
	ORDER BY fp.Card_Number '
	+ IIF(@limit = -1, '' ,'OFFSET '+cast(ISNULL(@offset,0) as nvarchar(max)) +' ROWS FETCH NEXT '+cast(ISNULL(@limit,2000000000)as nvarchar(max))+'  ROWS ONLY')

	EXEC (@Query)

	SET @totalCount  =  (select count(1) from #tmpCardAnalytics)
END
GO
---- End of Script 2


CREATE OR ALTER PROCEDURE [dbo].[GetFlashCardAnalyticsByUserCard]

    @activityIds NVARCHAR(MAX),
    @adminUserId int,
    @searchString NVARCHAR(Max) = null,
    @limit int,
    @offset int,
    @totalCount int = 0 OUTPUT,
    @searchStringForEncryption NVARCHAR (150)=NULL

AS
BEGIN
    DECLARE @udfSummaryColumnWithAlias AS NVARCHAR (MAX) = NULL;
    DECLARE @Query AS NVARCHAR (MAX) = NULL;
    DECLARE @OffSetQuery AS NVARCHAR (MAX) = NULL;
    DECLARE @ColumnEncrytpionEnabled AS BIT = NULL;
    SET @ColumnEncrytpionEnabled = (SELECT JSON_VALUE(Setting_Value, '$.piiDataEncyrpted')
                                    FROM   Application_Settings
                                    WHERE  Setting_Id = 41);

    -- DROP TABLE IF EXISTS #tblUserIds
    -- DROP TABLE IF EXISTS #tblActivityIds
    -- DROP TABLE IF EXISTS #tblUserActivitiesIds
    -- DROP TABLE IF EXISTS #tmpUserCardAnalytics

    CREATE TABLE #tblUserIds
    (
        user_Id int
    )

    CREATE TABLE #tblActivityIds
    (
        Activity_Id int
    )

    CREATE TABLE #tblUserActivitiesIds
    (
        user_Id int,
        Activity_Id int
    )

    CREATE TABLE #tmpUserCardAnalytics (
        User_Id INT,
        analytics NVARCHAR (MAX)
    );

    INSERT INTO #tblActivityIds
        SELECT Value
        FROM string_split (@activityIds, ',')


    IF ISNULL(@columnEncrytpionEnabled, 0) = 1
    BEGIN
        INSERT INTO #tblUserIds
        EXECUTE FilterUserIdsForEncryptedDB NULL, NULL, NULL, NULL, NULL, @adminUserId, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 1, @searchStringForEncryption, NULL, NULL, NULL;
    END
    ELSE
    IF ISNULL(@columnEncrytpionEnabled, 0) = 0
    BEGIN
        INSERT INTO #tblUserIds
        EXECUTE FilterUserIds NULL, NULL, NULL, NULL, NULL, @adminUserId, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 1, @searchString, NULL, NULL, NULL;
    END

    SELECT @udfSummaryColumnWithAlias = ISNULL(@udfSummaryColumnWithAlias + ',', '') + columnName
        FROM (SELECT Field_Id,
                CASE WHEN Field_Type = 'String' THEN 'Field_Value_' + CAST (Field_ID AS VARCHAR (10)) ELSE 'List_Item_Value_' + CAST (Field_ID AS VARCHAR (10)) END + ' as [' + Field_Name + ']' AS columnName
                FROM   Organisation_Meta_Data_Definitions) AS columnNames;

    DECLARE @AnalyticsQuery NVARCHAR(MAX) = N' SELECT 
            tu.user_Id,
            laa.Activity_Id
            FROM #tblUserIds tu
            JOIN Learner_Activity_Analytics laa
            ON tu.user_Id = laa.user_Id
            JOIN #tblActivityIds ta
            ON ta.Activity_Id = laa.Activity_Id
            JOIN users u 
            ON u.User_Id = tu.user_Id
            GROUP BY tu.USER_ID, laa.Activity_Id,u.Display_Name ' 

    SET @query = N'SET @totalCount  = (SELECT count(1) from (' + @AnalyticsQuery + ') a)'

    EXECUTE sp_executesql @Query, N'@totalCount int out', @totalCount OUTPUT;


    IF @limit != -1
            SET @OffSetQuery = ' OFFSET ' + CAST (@offset AS VARCHAR (20)) + ' ROWS FETCH NEXT ' + CAST (@limit AS VARCHAR (20)) + ' ROWS ONLY';
        ELSE
            SET @OffSetQuery = '';

    SET @query = N'INSERT INTO #tblUserActivitiesIds
                '+@AnalyticsQuery+'
                ORDER BY ' + IIF (@columnEncrytpionEnabled = 1, ' u.Updated_On', ' u.Display_Name') 
                + @OffSetQuery

    EXEC(@query)


    INSERT INTO #tmpUserCardAnalytics
    SELECT 
        fauc.User_Id,
        (
            SELECT 
                fau.Card_Number AS cardNumber,
                fau.Time_Spent AS timeSpent,
                fau.Score AS score,
                fau.Attempts AS attempts,
                fau.Card_Type AS cardType,
                JSON_VALUE(mam.Mapping_Meta_Data, '$.contentLanguage') AS language
                FROM FlashCard_Analytics_By_User_Card_View AS fau
                WHERE fau.User_Id = fauc.User_Id AND fau.Activity_Id = fauc.Activity_Id
                for JSON PATH) 
            as analytics
        FROM Learner_Activity_Analytics AS fauc
        JOIN #tblUserActivitiesIds tua
        ON tua.user_Id = fauc.User_Id
        AND tua.Activity_Id = fauc.Activity_Id
        JOIN Module_Activities_Mapping mam 
        ON mam.Activity_ID = fauc.Activity_Id
        WHERE ISJSON(Meta_Data) = 1
        GROUP by fauc.User_Id,fauc.Activity_Id,JSON_VALUE(mam.Mapping_Meta_Data, '$.contentLanguage')


    SET @Query = N'
                SELECT 
                tuca.user_Id as userId,
                u.Display_Name as userFullName,
                u.User_Name as userName,
                u.Email as userEmail,
                case when u.User_Status = 1 then ''Active'' when u.User_Status = 2 then ''Inactive'' when u.User_Status = 3 then ''Locked'' else ''Active'' end as userStatus,
                tuca.analytics as analytics,
                ' + @udfSummaryColumnWithAlias + '
                from
            #tmpUserCardAnalytics as tuca
            INNER JOIN Users u ON u.User_Id = tuca.User_Id
            LEFT JOIN UDF_Summary on tuca.User_Id = UDF_Summary.User_Id 
            ORDER BY ' + IIF (@columnEncrytpionEnabled = 1, ' u.Updated_On', ' u.Display_Name') 
    EXECUTE (@Query);

END
GO
---- End of Script 3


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


	CREATE TABLE #tblEvaluatorScore  
	(  
		Participant_User_Id INT,
		GradedByUserId INT,
		User_Score decimal(18,2) NULL,
	)
	INSERT INTO #tblEvaluatorScore
	SELECT
     	ags.Participant_User_Id,
		ags.GradedByUserId,
		SUM(ags.User_Score) as User_Score
	FROM #tblAssignmentGradingStatus as ags
	Group By ags.Participant_User_Id,ags.GradedByUserId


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
	INNER JOIN #tblEvaluatorScore as taus on taus.Participant_User_Id = tgs.Participant_User_Id and taus.GradedByUserId = tgs.GradedByUserId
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
	INNER JOIN #tblEvaluatorScore as taus on taus.Participant_User_Id = tgs.Participant_User_Id and taus.GradedByUserId = tgs.GradedByUserId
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
	INNER JOIN #tblEvaluatorScore as taus on taus.Participant_User_Id = tgs.Participant_User_Id and taus.GradedByUserId = tgs.GradedByUserId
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


---- End of Script 4

CREATE OR ALTER PROCEDURE Evaluations_GetEvaluationResponsesByUserForEntity
	@entityId INT,
	@runEntityId INT,
	@timezoneOffsetInMins INT,
    @userId INT = 0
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
    FROM     (SELECT DISTINCT CONCAT(QUOTENAME(Evaluation_Question_Id), ' as ', QUOTENAME(CONCAT(ROW_NUMBER() OVER (ORDER BY Question_Order), '. ', CAST (Evaluation_Question AS NVARCHAR (100))))) AS EvaluationQuestion,
                              Evaluation_Question_Id, Question_Order
              FROM   Evaluation_Questions
              WHERE  Evaluation_Id = @evaluationId) AS columnNames
    ORDER BY Question_Order;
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
left join Evaluation_Audiences on Evaluations.Evaluation_Id = Evaluation_Audiences.Evaluation_Id AND Evaluation_Responses.Evaluation_Run_Id = Evaluation_Audiences.Evaluation_Run_Id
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
User_Name as [User Id], Display_Name as [User Name], Email, ' + IIF (ISNULL(@moduleHasBatch, 0) = 1, ' Batch_Name as [Batch Name],CAST(SWITCHOFFSET(Batch_Start_Date,' + CAST (ISNULL(@timezoneOffsetInMins, '330') AS VARCHAR (5)) + ') AS DATETIME) as [Batch Start Date],CAST(SWITCHOFFSET(Batch_End_Date,' + CAST (ISNULL(@timezoneOffsetInMins, '330') AS VARCHAR (5)) + ') AS DATETIME) as [Batch End Date],', '') + IIF (@ColumnEncrytpionEnabled = 0
                                                                                                                                                                                                                                                                                                                                                                                                                                                       AND ISNULL(@moduleHasBatch, 0) = 1, 'Instructors,', '') + '
' + REPLACE(REPLACE(@QuestionsAlias, CHAR(10), ''), CHAR(13), '') + ',
CAST(SWITCHOFFSET(SubmittedOn,' + CAST (ISNULL(@timezoneOffsetInMins, '330') AS VARCHAR (5)) + ') AS DATETIME) as [Submitted On],
case when User_Status = 1 then ''Active'' when User_Status = 2 then ''Inactive'' when User_Status = 3 then ''Locked'' when User_Status = 4 then ''Guest'' else ''Active'' end as [User Status],
' + @UdfSummaryColumnName + '
from
#tblResponses
inner join Users on #tblResponses.User_Id = Users.User_Id and (Users.USER_ID = '+ cast(@userId as nvarchar(max)) +'  or '+ cast(ISNULL(@userId, 0) as nvarchar(max))+' = 0)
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


---- End of Script 5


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
		priority int,
		completedOn datetime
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
		GREATEST(Activity_Score,0),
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
		CASE 
			WHEN lac.User_Id IS NOT NULL THEN JSON_VALUE(mam.Mapping_Meta_Data,'$.contentLanguage')
			WHEN lac.User_Id IS NULL AND laa.User_Id IS NOT NULL THEN JSON_VALUE(mam.Mapping_Meta_Data,'$.contentLanguage')
			WHEN lac.User_Id IS NULL and laa.User_Id IS NULL THEN NULL 
		end as languageCode,
		CASE 
			WHEN lac.User_Id IS NOT NULL THEN 'Completed'
			WHEN lac.User_Id IS NULL AND laa.User_Id IS NOT NULL THEN 'In-Progress'
			WHEN lac.User_Id IS NULL and laa.User_Id IS NULL THEN 'Not Started' 
		end as status,
		CASE
			WHEN lac.User_Id IS NOT NULL THEN 1
			WHEN lac.User_Id IS NULL AND laa.User_Id IS NOT NULL THEN 2
			WHEN lac.User_Id IS NULL and laa.User_Id IS NULL THEN 3 
		end as priority,
		lac.Completed_On as completedOn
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
		select top 1 Activity_Id from #tblActityGroup where User_Id = ta.User_Id and groupId = ta.groupId order by priority,completedOn
		)
		AS Activity_Id,
		(
		select top 1 languageCode from #tblActityGroup where User_Id = ta.User_Id and groupId = ta.groupId order by priority,completedOn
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
		(CASE WHEN Users.User_Status = 1 THEN ''Active'' WHEN Users.User_Status = 2 THEN ''Inactive'' when Users.User_Status = 3 THEN ''Locked'' ELSE ''Active'' END) as [userStatus],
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
                    (select allowedDuration * 60.0 from cteAllowedDurationForActivity where Activity_Id = Module_Activities_Mapping.Activity_Id),
                    dbo.MinOfTwo(
                        ' + @totalTimeSpent + ', 
                        (2 * Estimated_Duration)
                        )
                    ) / 60.0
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
        #tblFilterActivityGroup.languageCode as languageCode,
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

---- End of Script 6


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
where Login_Time >= '''+ cast(@startTime as varchar(100)) + ''' and Login_Time <= ''' + cast(@endTime as varchar(100)) + '''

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

EXEC(@Query)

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
			(select DISTINCT userId,
			'+ @columnName + '[' + ISNULL(@orderBy,'userFullName') + '] 
			from 
			Users
			inner join #tblTempSessionsTable on #tblTempSessionsTable.userId = Users.User_Id)
			union all
			(select DISTINCT userId,
			'+ @columnName + '[' + ISNULL(@orderBy,'userFullName') + '] 
			from 
			Users_deleted
			inner join #tblTempSessionsTable on #tblTempSessionsTable.userId = Users_deleted.User_Id
			)
			
		)a
		ORDER BY [' + ISNULL(@orderBy,'userFullName') + '] '  + ISNULL(@orderByType,'Asc')  + '
			OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS
			FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY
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
---- End of Script 7


SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE OR ALTER PROCEDURE [dbo].[GetBatchListWithCounts]
	@moduleId INT, 
	@userId INT,
	@skillMasterUserContextsId INT,
	@deliverClassroomModulesSkillLevelPermission INT,
	@addClassroomModulesSkillLevelPermission INT,
	@viewClassroomModulesSkillLevelPermission INT,
	@addClassroomBatchesSkillLevelPermission INT, 
	@searchText NVARCHAR (100),
	@offset INT, 
	@fetchFutureBatches BIT, 
	@limit INT, 
	@orderBy NVARCHAR (50), 
	@orderByType NVARCHAR (4), 
	@batchesToExclude NVARCHAR (MAX), 
	@batchName NVARCHAR (MAX)=NULL, 
	@userName NVARCHAR (MAX)=NULL, 
	@email NVARCHAR (150)=NULL,
	@authorName NVARCHAR (MAX)=NULL, 
	@userNameEncrypted NVARCHAR (150)=NULL, 
	@emailEncrypted NVARCHAR (150)=NULL, 
	@authorNameEncrypted NVARCHAR (150)=NULL, 
	@status NVARCHAR (10)=NULL, 
	@startDate DATETIME=NULL, 
	@endDate DATETIME=NULL, 
	@sessionName NVARCHAR (1000)=NULL,
	@timezoneOffsetInMins INT = NULL 	
AS

BEGIN  
   DROP TABLE IF EXISTS #userPermissions,#tblFilteredBatches,#audienceBatchIds,#moduleBatches,#moduleAudiencesParticipationLogDetail,#classroomModuleUsers  
     
	IF(@moduleId = 0)
   BEGIN
    SET @timezoneOffsetInMins = @timezoneOffsetInMins * -1  
   END
   
	DECLARE @isOnlyInstructor AS INT;  
    DECLARE @isBatchCreator AS INT;  
    DECLARE @batchFilterQuery AS NVARCHAR (MAX);  
    DECLARE @requiredJoinsQuery AS NVARCHAR (MAX) = NULL;  
    DECLARE @filteredBatchQueryString AS NVARCHAR (MAX) = NULL;  
    DECLARE @ColumnEncryptionEnabled AS BIT = (SELECT CAST (JSON_VALUE(Setting_Value, '$.piiDataEncyrpted') AS BIT)  
                                               FROM   Application_Settings  
                                               WHERE  Setting_Id = 41);  
    DECLARE @filteredUserId AS INT = NULL;  
    IF (@ColumnEncryptionEnabled = 1  
        AND @userNameEncrypted IS NOT NULL)  
        BEGIN  
            SET @filteredUserId = (SELECT TOP 1 User_Id  
                                   FROM   Users  
                                   WHERE  User_Name = @userNameEncrypted);  
        END  
  IF (1 = ISNULL(@ColumnEncryptionEnabled, 0))  
  BEGIN  
  SET @batchFilterQuery =   
    IIF (@batchName IS NOT NULL AND @batchName <> '', ' batchName = ''' + @batchName + ''' AND ', '') +   
    IIF (@userNameEncrypted is not null, '(mau.User_ID = ' + CAST (ISNULL(@filteredUserId, 0) AS NVARCHAR (10)) + ') AND ','')+  
    IIF (@status IS NOT NULL AND @status <> '', ' batchStatus IN ( ' + CAST (@status AS NVARCHAR (10)) + ')  AND ', '') +   
    IIF (@startDate IS NOT NULL AND @startDate <> '' AND @moduleId <> 0, ' batchStartDate >=''' + CAST (CAST(SWITCHOFFSET(@startDate,ISNULL(@timezoneOffsetInMins,330)) AS datetime) AS VARCHAR (100)) + ''' AND ', '') +   
    IIF (@startDate IS NOT NULL AND @startDate <> '' AND @moduleId = 0, ' CAST(SWITCHOFFSET(batchStartDate,'+CAST(ISNULL(@timezoneOffsetInMins,330) AS VARCHAR (100))+') AS DATE) <=''' + CAST(CAST(@startDate AS DATE) AS VARCHAR (100)) + ''' AND ', '') +   
    IIF (@endDate IS NOT NULL AND @endDate <> ''  AND @moduleId <> 0, ' batchEndDate <=''' + CAST (CAST(SWITCHOFFSET(@endDate,ISNULL(@timezoneOffsetInMins,330)) AS datetime) AS VARCHAR (100)) + '''  AND ', '') +   
    IIF (@endDate IS NOT NULL AND @endDate <> ''  AND @moduleId = 0, ' CAST(SWITCHOFFSET(batchEndDate,'+CAST(ISNULL(@timezoneOffsetInMins,330) AS VARCHAR (100))+') AS DATE) >=''' + CAST (CAST(@endDate AS DATE) AS VARCHAR (100))  + '''  AND ', '') +   
    IIF (@sessionName IS NOT NULL AND @sessionName <> '', ' bs.session_Name = ''' + @sessionName + '''  AND ', '') +   
    IIF (@authorNameEncrypted IS NOT NULL AND @authorNameEncrypted <> '', ' bau.[Display_Name] = ''' + @authorNameEncrypted + '''  AND ', '')+  
	IIF (@moduleId = 0 ,'CAST(JSON_VALUE(Batch_MetaData,''$.isNominationBatch'') as BIT) = 0  AND ','');
  END  
  ELSE  
  BEGIN  
  SET @batchFilterQuery =   
    IIF (@batchName IS NOT NULL  AND @batchName <> '', ' batchName LIKE ''%' + @batchName + '%'' AND ', '') +   
    IIF (@userName IS NOT NULL  AND @userName <> '', '((mau.User_Name LIKE ''%' + @userName + '%'' OR mau.First_Name LIKE ''%' + @userName + '%'' OR mau.Last_Name LIKE ''%' + @userName + '%'') OR (bau.User_Name LIKE ''%' + @userName + '%'' OR bau.First_Name LIKE ''%' + @userName + '%'' OR miu.Last_Name LIKE ''%' + @userName + '%'' OR miu.Last_Name LIKE ''%' + @userName + '%'') OR (miu.User_Name LIKE ''%' + @userName + '%'' OR miu.First_Name LIKE ''%' + @userName + '%'' OR miu.Last_Name LIKE ''%' + @userName + '%''))  AND ', '') +   
    IIF (@email IS NOT NULL  AND @email <> '', ' (mau.Email LIKE ''%' + @email + '%'' OR bau.Email LIKE ''%' + @email + '%'' OR miu.Email LIKE ''%' + @email + '%'')  AND ', '') +   
    IIF (@status IS NOT NULL AND @status <> '', ' batchStatus IN (' + CAST (@status AS NVARCHAR (10)) + ')  AND ', '') +   
    IIF (@startDate IS NOT NULL  AND @startDate <> '' AND @moduleId <> 0, ' batchStartDate >=''' + CAST (CAST(SWITCHOFFSET(@startDate,ISNULL(@timezoneOffsetInMins,330)) AS datetime) AS VARCHAR (100)) + ''' AND ', '') +   
    IIF (@startDate IS NOT NULL AND @startDate <> '' AND @moduleId = 0, ' CAST(SWITCHOFFSET(batchStartDate,'+CAST(ISNULL(@timezoneOffsetInMins,330) AS VARCHAR (100))+') AS DATE) <=''' + CAST(CAST(@startDate AS DATE) AS VARCHAR (100))  + ''' AND ', '') +  
 
    IIF (@endDate IS NOT NULL AND @endDate <> '' AND @moduleId <> 0, ' batchEndDate <=''' + CAST (CAST(SWITCHOFFSET(@endDate,ISNULL(@timezoneOffsetInMins,330)) AS datetime) AS VARCHAR (100)) + '''  AND ', '') +   
    IIF (@endDate IS NOT NULL AND @endDate <> ''  AND @moduleId = 0, ' CAST(SWITCHOFFSET(batchEndDate,'+CAST(ISNULL(@timezoneOffsetInMins,330) AS VARCHAR (100))+') AS DATE) >=''' + CAST (CAST(@endDate AS DATE)AS VARCHAR (100)) + '''  AND ', '') +   
    IIF (@sessionName IS NOT NULL AND @sessionName <> '', ' bs.session_Name LIKE ''%' + @sessionName + '%''  AND ', '') +   
    IIF (@authorName IS NOT NULL AND @authorName <> '', 'bau.User_Name LIKE ''%'+ @authorName +'%'' OR bau.First_Name LIKE ''%' + @authorName + '%'' OR bau.Last_Name LIKE ''%' + @authorName + '%'' OR bau.[Display_Name] LIKE ''%' + @authorName + '%''  AND ', '') +
	IIF (@moduleId = 0 ,'CAST(JSON_VALUE(batchMetaData,''$.isNominationBatch'') as BIT) = 0  AND ','');

  END  
  IF @batchFilterQuery IS NOT NULL  
  AND @batchFilterQuery <> ''  
  BEGIN  
    SET @batchFilterQuery = TRIM('and ' FROM Concat('where ', @batchFilterQuery));  
    SET @requiredJoinsQuery = IIF (((@userName IS NOT NULL)  
    OR (@email IS NOT NULL)  
    OR (@filteredUserId > 0)), ' JOIN #audienceBatchIds ma on  ma.batchId = mb.batchId    
    LEFT JOIN Users mau on ma.userId = mau.User_Id   
    LEFT JOIN Module_Batch_Instructors mbi on mb.batchId = mbi.Batch_Id  
    LEFT JOIN Users miu on mbi.Instructor_User_Id = miu.User_Id', '') + IIF ((@sessionName IS NOT NULL  
    AND @sessionName <> ''), ' JOIN Batch_Sessions bs on mb.batchId = bs.Batch_id ', '');  
        END  
    IF (@orderBy IS NULL  
        OR @orderBy = '')  
        BEGIN  
            SET @orderBy = 'batchId';  
            SET @orderByType = 'desc';  
        END  
    SELECT DISTINCT [permission].User_Role_Permission_Id  
    INTO   #userPermissions  
    FROM   User_Roles AS permission  
           INNER JOIN  
           Skill_Users_Mapping AS [skillUser]  
           ON permission.User_Role_Name = skillUser.Skill_User_Role_Name  
           INNER JOIN  
           Modules AS [module]  
           ON skillUser.Skill_ID = module.Skill_ID  
    WHERE  ([module].Module_Id = @moduleId OR @moduleId = 0)  
           AND [skillUser].User_Id = @userId  
           AND [skillUser].User_Context_Id = @skillMasterUserContextsId;  
    SET @isOnlyInstructor = (SELECT 1  
                             WHERE  EXISTS (SELECT User_Role_Permission_Id  
                                            FROM   #userPermissions  
                                            WHERE  User_Role_Permission_Id = @deliverClassroomModulesSkillLevelPermission)  
                                    AND NOT EXISTS (SELECT User_Role_Permission_Id  
                                                    FROM   #userPermissions  
                                                    WHERE  User_Role_Permission_Id = @addClassroomModulesSkillLevelPermission  
                                                           OR User_Role_Permission_Id = @viewClassroomModulesSkillLevelPermission  
                                                           OR User_Role_Permission_Id = @addClassroomBatchesSkillLevelPermission));  
    SET @isBatchCreator = (SELECT 1  
                           WHERE  EXISTS (SELECT User_Role_Permission_Id  
                                          FROM   #userPermissions  
                                          WHERE  User_Role_Permission_Id = @addClassroomBatchesSkillLevelPermission)  
                                  AND NOT EXISTS (SELECT User_Role_Permission_Id  
                                                  FROM   #userPermissions  
                                                  WHERE  User_Role_Permission_Id = @addClassroomModulesSkillLevelPermission  
                                                         OR User_Role_Permission_Id = @viewClassroomModulesSkillLevelPermission));  
    SET @isOnlyInstructor = ISNULL(@isOnlyInstructor, 0);  
    SET @isBatchCreator = ISNULL(@isBatchCreator, 0);  
  
 IF(@moduleId = 0)  
 BEGIN  
  SET @isBatchCreator = 1  
  SET @isOnlyInstructor = 1  
 END  
  
      
    CREATE TABLE #tblFilteredBatches (  
        batchId        INT           ,  
        batchName      NVARCHAR (MAX),  
        batchStartDate DATETIME      ,  
        batchEndDate   DATETIME      ,  
        batchMetaData  NVARCHAR (MAX),  
        batchStatus    INT           ,  
        batchAuthorId  INT           ,  
        moduleId       INT             
    );  
    CREATE TABLE #audienceBatchIds (  
        userId  INT,  
        batchId INT  
    );  
    IF ((@userName IS NOT NULL  
         AND @userName <> '')  
        OR (@email IS NOT NULL  
            AND @email <> ''))  
        BEGIN  
            INSERT INTO #audienceBatchIds  
    SELECT User_Id,  
                   audmeta.batchId  
    FROM   Module_Audiences   
    CROSS APPLY (SELECT   
    JSON_VALUE(Audience_Metadata, '$.participantMode') AS participantMode,  
    JSON_VALUE(Audience_Metadata, '$.batchId') AS batchId  
  
    UNION ALL  
    SELECT participantMode,  
     batchId  
    FROM   OPENJSON (Audience_Metadata, '$.additionalBatches') WITH (participantMode INT '$.participantMode', batchId INT '$.batchId')) AS audMeta  
    WHERE  (Module_ID = @moduleId OR @moduleId = 0)  
  
    UNION ALL  
  
    SELECT Instructor_User_Id,Batch_Id from Module_Batch_Instructors WHERE ( Module_Id = @moduleId OR @moduleId = 0)  
  
        END  
    SELECT [batch].[Batch_Id] AS batchId,  
           [batch].[Batch_Name] AS batchName,  
           [batch].[Batch_Start_Date] AS batchStartDate,  
           [batch].[Batch_End_Date] AS batchEndDate,  
           [batch].[Batch_MetaData] AS batchMetaData,  
           [batch].[Batch_Status] AS batchStatus,  
           [batch].[Created_By] AS batchAuthorId,  
           [batch].[Module_Id] AS moduleId  
    INTO   #moduleBatches  
    FROM   Module_Batches AS [batch]  
    WHERE  (Module_Id = @moduleId OR @moduleId = 0)  
           AND ([batch].[Batch_Name] IS NOT NULL  
                AND [batch].[Batch_Name] LIKE CONCAT('%', @searchText, '%'))  
           AND 1 = CASE WHEN @fetchFutureBatches = 1 THEN CASE WHEN [batch].[Batch_End_Date] > GETDATE() THEN 1 ELSE 0 END ELSE 1 END  
           AND [batch].[Batch_Id] NOT IN (SELECT value  
                                          FROM   OPENJSON (@batchesToExclude))  
           AND ((@isBatchCreator = 1  
                 AND ([batch].Created_By = @userId  
                      OR EXISTS (SELECT Instructor_User_Id  
                                 FROM   Module_Batch_Instructors AS [moduleBatchInstructor]  
                                 WHERE  [moduleBatchInstructor].Module_Id = [batch].Module_Id  
                                        AND [moduleBatchInstructor].Batch_Id = [batch].Batch_Id  
                                        AND [moduleBatchInstructor].Instructor_User_Id = @userId)))  
                OR (@isOnlyInstructor = 1  
                    AND EXISTS (SELECT Instructor_User_Id  
                                FROM   Module_Batch_Instructors AS [moduleBatchInstructor]  
                                WHERE  [moduleBatchInstructor].Module_Id = [batch].Module_Id  
                                       AND [moduleBatchInstructor].Batch_Id = [batch].Batch_Id  
                                       AND [moduleBatchInstructor].Instructor_User_Id = @userId))  
                OR (@isOnlyInstructor = 0  
                    AND @isBatchCreator = 0));  
  
  
    IF(@moduleId <> 0)  
 BEGIN  
  SELECT COUNT([batch].[Batch_Id])  
    FROM   Module_Batches AS [batch]  
    WHERE  ( Module_Id = @moduleId)  
           AND ([batch].[Batch_Name] IS NOT NULL  
                AND [batch].[Batch_Name] LIKE CONCAT('%', @searchText, '%'))  
           AND 1 = CASE WHEN @fetchFutureBatches = 1 THEN CASE WHEN [batch].[Batch_End_Date] > GETDATE() THEN 1 ELSE 0 END ELSE 1 END  
           AND [batch].[Batch_Id] NOT IN (SELECT value  
                                          FROM   OPENJSON (@batchesToExclude))  
           AND ((@isBatchCreator = 1  
                 AND ([batch].Created_By = @userId  
                      OR EXISTS (SELECT Instructor_User_Id  
                                 FROM   Module_Batch_Instructors AS [moduleBatchInstructor]  
                                 WHERE  [moduleBatchInstructor].Module_Id = [batch].Module_Id  
                                        AND [moduleBatchInstructor].Batch_Id = [batch].Batch_Id  
                                        AND [moduleBatchInstructor].Instructor_User_Id = @userId)))  
                OR (@isOnlyInstructor = 1  
                    AND EXISTS (SELECT Instructor_User_Id  
                                FROM   Module_Batch_Instructors AS [moduleBatchInstructor]  
                                WHERE  [moduleBatchInstructor].Module_Id = [batch].Module_Id  
                                       AND [moduleBatchInstructor].Batch_Id = [batch].Batch_Id  
                                       AND [moduleBatchInstructor].Instructor_User_Id = @userId))  
                OR (@isOnlyInstructor = 0  
                    AND @isBatchCreator = 0));  
 END  
 ELSE  
 BEGIN  
   DECLARE @QueryCount AS NVARCHAR (MAX) = NULL;  
     SET @QueryCount =' SELECT  Count(distinct mb.batchId) from #moduleBatches mb
						 INNER JOIN Users bau On bau.User_Id =  mb.batchAuthorId  
						 LEFT JOIN Batch_Sessions BS on BS.Batch_id = mb.batchId'
						 + ISNULL(@requiredJoinsQuery, '') + ' ' + ISNULL(@batchFilterQuery, '') + ''  
						 +IIF(@requiredJoinsQuery is not null OR @batchFilterQuery is not null,' AND ', ' WHERE ' )
						 +'(CAST(SWITCHOFFSET(Session_Start_Date,'+CAST(ISNULL(@timezoneOffsetInMins,330) AS VARCHAR (100))+') AS DATE) <= '''+CAST(CAST(@startDate AS DATE) as nvarchar(max))+''' AND CAST(SWITCHOFFSET(Session_End_Date ,'+CAST(ISNULL(@timezoneOffsetInMins,330) AS VARCHAR (100))+') AS DATE) >= '''+CAST(CAST(@endDate AS DATE) as nvarchar(max))+''''
						 +'  OR (BS.Module_SessionRecord_Id is null)) '
  EXECUTE (@QueryCount);  
 END  
  
    DECLARE @Query AS NVARCHAR (MAX) = NULL;  
    SET @Query = 'INSERT INTO #tblFilteredBatches  
    SELECT distinct mb.* from #moduleBatches mb  
 INNER JOIN Users bau On bau.User_Id =  mb.batchAuthorId  
 ' + ISNULL(@requiredJoinsQuery, '') + ' ' + ISNULL(@batchFilterQuery, '') + '  
 ORDER BY ' + @orderBy + ' ' + @orderByType + '  
 OFFSET ' + CAST (@offset AS NVARCHAR (100)) + ' ROWS FETCH NEXT ' + CAST (@limit AS NVARCHAR (100)) + ' ROWS ONLY';  
    EXECUTE (@Query);  
  
  
      IF(@moduleId <> 0)
  BEGIN
	SELECT #tblFilteredBatches.*,  
	 Users.Display_Name AS batchAuthorName,  
     M.Module_Name as moduleName,  
     S.Skill_ID as skillId,  
     S.Skill_Name as skillName,  
     P.Program_Id as programId,  
     P.Program_Name as programName  
    FROM   #tblFilteredBatches  
           INNER JOIN  
           USERS  
           ON Users.User_Id = batchAuthorId  
     JOIN Modules M on M.Module_ID = #tblFilteredBatches.moduleId  
     JOIN Skills S on S.Skill_ID = M.Skill_ID  
     JOIN Programs P on P.Program_Id = S.Program_Id;  
  END
  ELSE
   BEGIN
		SELECT #tblFilteredBatches.*,  
		 Users.Display_Name AS batchAuthorName,  
		 M.Module_Name as moduleName,  
		 S.Skill_ID as skillId,  
		 S.Skill_Name as skillName,  
		 P.Program_Id as programId,  
		 P.Program_Name as programName  
		FROM   #tblFilteredBatches  
			   INNER JOIN  
			   USERS  
			   ON Users.User_Id = batchAuthorId  
		 JOIN Modules M on M.Module_ID = #tblFilteredBatches.moduleId  
		 JOIN Skills S on S.Skill_ID = M.Skill_ID  
		 JOIN Programs P on P.Program_Id = S.Program_Id
		 LEFT JOIN Batch_Sessions BS on BS.Batch_id = #tblFilteredBatches.batchId
		 WHERE
			(@moduleId = 0 AND CAST(SWITCHOFFSET(Session_Start_Date,ISNULL(@timezoneOffsetInMins,330)) AS DATE) <= CAST(@startDate AS DATE) AND CAST(SWITCHOFFSET(Session_End_Date , ISNULL(@timezoneOffsetInMins,330)) AS DATE) >= CAST(@endDate AS DATE))
			OR (BS.Module_SessionRecord_Id is null)
		GROUP BY #tblFilteredBatches.batchId,#tblFilteredBatches.moduleId,#tblFilteredBatches.batchAuthorId,#tblFilteredBatches.batchEndDate,#tblFilteredBatches.batchMetaData,#tblFilteredBatches.batchStartDate,#tblFilteredBatches.batchName,#tblFilteredBatches.batchStatus, 
		Users.Display_Name,M.Module_Name,S.Skill_ID,S.Skill_Name,P.Program_Id,P.Program_Name;
	END 
  
    SELECT Batch_id AS batchId,  
           Module_Id AS moduleId,  
           Module_SessionRecord_Id AS moduleSessionRecordId,  
           Session_Start_Date AS sessionStartDate,  
           Session_End_Date AS sessionEndDate,  
           Session_Name AS sessionName,  
           Session_metadata AS iltBatchSessionMeta,  
     Module_SessionRecord_Id as sessionId  
  
    FROM   Batch_Sessions  
           INNER JOIN  
           #tblFilteredBatches AS mb  
           ON mb.moduleId = Module_Id AND mb.batchId = Batch_id  
    WHERE   
    (@moduleId = 0 AND CAST(SWITCHOFFSET(Session_Start_Date,ISNULL(@timezoneOffsetInMins,330)) AS DATE) <= CAST(@startDate AS DATE) AND CAST(SWITCHOFFSET(Session_End_Date , ISNULL(@timezoneOffsetInMins,330)) AS DATE) >= CAST(@endDate AS DATE)) OR  
    (@moduleId <> 0);  
  
    SELECT Module_ID,  
           User_Id,  
           participantMode,  
           (SELECT attendance,  
                   sessionParticipationLog,  
                   participation.batchId  
            FOR    JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Participation_Log  
    INTO   #moduleAudiencesParticipationLogDetail  
FROM   module_audiences CROSS APPLY (SELECT JSON_VALUE(Participation_Log, '$.attendance') AS attendance,  
                JSON_Query(Participation_Log, '$.sessionParticipationLog') AS sessionParticipationLog,  
                JSON_VALUE(Participation_Log, '$.batchId') AS batchId  
            UNION  
            SELECT attendance,  
                sessionParticipationLog,  
                batchId  
            FROM   OPENJSON (Participation_Log, '$.additionalParticipationLogs')   
   WITH (  
   attendance INT '$.attendance',   
   sessionParticipationLog NVARCHAR (MAX) '$.sessionParticipationLog' AS JSON,  
   batchId INT '$.batchId'  
   )) AS participation   
   CROSS APPLY (SELECT JSON_VALUE(Audience_Metadata, '$.participantMode') AS participantMode,  
   JSON_VALUE(Audience_Metadata, '$.batchId') AS batchId  
   UNION  
   SELECT participantMode, batchId                                             FROM   OPENJSON (Audience_Metadata, '$.additionalBatches') WITH (participantMode INT '$.participantMode', batchId INT '$.batchId')) AS audMeta  
           INNER JOIN  
           #tblFilteredBatches AS moduleBatch  
           ON audMeta.batchId = moduleBatch.batchId  
    WHERE  (module_audiences.Module_ID = @moduleId OR @moduleId = 0)  
           AND audMeta.batchId = participation.batchId and ISJSON(Audience_Metadata) = 1;  
    SELECT  ma.Module_Id,  
   ma.User_Id,  
   mb.Batch_Id,  
   CAST (ma.participantMode AS INT) AS Batch_user_status,  
   CASE WHEN ISJSON(ma.participation_log) > 0  
   AND (JSON_VALUE(ma.Participation_log, '$.sessionParticipationLog') IS NULL  
   OR JSON_VALUE(ISNULL(NULLIF (ma.Participation_log, ''), '{}'), '$.sessionParticipationLog') = '[]')  
   AND JSON_VALUE(ISNULL(NULLIF (ma.Participation_log, ''), '{}'), '$.attendance') = 0 THEN 'present' WHEN ISJSON(ma.participation_log) > 0  
   AND (SELECT CAST (JSON_VALUE(Setting_Value, '$.classroomModuleConfig.considerAllSessionAttendanceForBatchCompletion') AS BIT)  
   FROM   Application_Settings  
   WHERE  Setting_Id = 44) = 0  
   AND EXISTS (SELECT attendance  
   FROM   OPENJSON (JSON_VALUE(ISNULL(NULLIF (ma.Participation_log, ''), '{}'), '$.sessionParticipationLog')) WITH (attendance INT '$.attendance')  
   WHERE  attendance = 0) THEN 'present' WHEN ISJSON(ma.participation_log) > 0  
   AND (SELECT CAST (JSON_VALUE(Setting_Value, '$.classroomModuleConfig.considerAllSessionAttendanceForBatchCompletion') AS BIT)  
   FROM   Application_Settings  
   WHERE  Setting_Id = 44) = 1  
   AND (0 = ALL (SELECT attendance FROM   OPENJSON (JSON_VALUE(ISNULL(NULLIF (ma.Participation_log, ''), '{}'), '$.sessionParticipationLog')) WITH (attendance INT '$.attendance'))) THEN 'present' ELSE 'absent' END AS Attendance_status,  
           mb.Batch_Status AS batchStatus  
    INTO   #classroomModuleUsers  
    FROM   #moduleAudiencesParticipationLogDetail AS ma  
           LEFT OUTER JOIN  
           Module_Batches AS mb  
           ON CAST (JSON_VALUE(ISNULL(NULLIF (ma.Participation_Log, ''), '{}'), '$.batchId') AS INT) = mb.batch_id  
    WHERE  ( ma.Module_ID = @moduleId OR @moduleId = 0)  
    SELECT *  
    FROM   #classroomModuleUsers;  
    SELECT invite.*  
    FROM   Module_Nomination_Invitees AS invite  
           INNER JOIN  
           #tblFilteredBatches AS mb  
           ON mb.moduleId = invite.Module_Id  
     AND mb.batchId = invite.batch_id  
           LEFT OUTER JOIN  
           #classroomModuleUsers AS clUsers  
        ON invite.Module_Id = clUsers.Module_Id  
              AND invite.Batch_Id = clUsers.Batch_Id  
              AND invite.User_Id = clUsers.User_Id  
    WHERE  ( invite.Module_ID = @moduleId OR @moduleId = 0);  
  
 SELECT  
 Batch_Id AS batchId,  
 Instructor_User_Id AS UserId,  
 Instructor_User_Id AS instructorId,  
 U.User_Name AS UserName,  
 U.Display_Name AS instructorName  
 FROM Module_Batch_Instructors MBI  
 INNER JOIN  
           #tblFilteredBatches AS mb  
           ON mb.moduleId = MBI.Module_Id  
     AND mb.batchId = MBI.Batch_Id   
 JOIN Users U ON MBI.Instructor_User_Id = U.User_Id  
 WHERE  ( MBI.Module_ID = @moduleId OR @moduleId = 0);  
  
 SELECT FA.Attachment_Context_Id AS attachmentContextId,  
 FA.Attachment_Context_Type AS attachmentContextType,  
 FA.Attachment_Id AS attachmentId,  
 FA.Orginal_File_Url AS fileUrl  
 from File_Attachments FA  
 INNER JOIN #tblFilteredBatches ON FA.Attachment_Context_Id = #tblFilteredBatches.batchId  
 AND FA.Attachment_Context_Type = 7 -- Batch attachment  
  
END  
GO
---- End of Script 8


CREATE OR ALTER TRIGGER TrgAfterDelete_Evaluation_Audiences ON Evaluation_Audiences
FOR DELETE
AS  

DECLARE @evaluatorUserId INT;
DECLARE @evaluteeUserId INT;
DECLARE @evaluationId INT;
DECLARE @evaluationRunId INT;
DECLARE @evaluationStatus INT

DECLARE evaluation_audiences_delete_trg_cursor CURSOR LOCAL FOR select Evaluation_Id,Evaluation_Run_Id,Evaluator_User_Id,Evaluatee_User_Id,Evaluation_Status from DELETED

OPEN evaluation_audiences_delete_trg_cursor  
FETCH NEXT FROM evaluation_audiences_delete_trg_cursor INTO @evaluationId,@evaluationRunId,@evaluatorUserId,@evaluteeUserId,@evaluationStatus

WHILE @@FETCH_STATUS = 0  
BEGIN
	DELETE FROM Evaluation_Responses where Evaluation_Id = @evaluationId and Evaluation_Run_Id = @evaluationRunId and Evaluator_User_Id = @evaluatorUserId and Evaluatee_User_Id = @evaluteeUserId
	UPDATE Evaluation_Runs SET Audience_Count = Audience_Count - 1 WHERE Evaluation_Run_Id = @evaluationRunId and Audience_Count is not null
	IF @evaluationStatus = 1
	BEGIN
		UPDATE Evaluation_Runs SET Audience_Completed = Audience_Completed - 1 WHERE Evaluation_Run_Id = @evaluationRunId and Audience_Completed is not null
	END
	UPDATE E 
	SET E.Target_Criteria = JSON_MODIFY(E.Target_Criteria, '$.selectedUserList', SU.userList)
	FROM Evaluations E 
	OUTER APPLY (
	  SELECT 
		JSON_QUERY('['+STRING_AGG(value, ',')+']') AS userList
	  FROM OPENJSON(JSON_QUERY(E.Target_Criteria, '$.selectedUserList'))
	  WHERE value <> @evaluatorUserId
	) SU
	WHERE 
		E.Evaluation_Id = @evaluationId
		AND ISJSON(E.Target_Criteria) = 1
		AND CAST(JSON_VALUE(E.Target_Criteria, '$.selectedUsers') AS BIT) = 1	
	FETCH NEXT FROM evaluation_audiences_delete_trg_cursor INTO @evaluationId,@evaluationRunId,@evaluatorUserId,@evaluteeUserId,@evaluationStatus
END

CLOSE evaluation_audiences_delete_trg_cursor  
DEALLOCATE evaluation_audiences_delete_trg_cursor 

GO
---- End of Script 9


CREATE OR ALTER VIEW [dbo].[Classroom_Module_Users]
AS

select ma.Module_Id, 
ma.User_Id, 
mb.Batch_Id, 
CASE When ISJSON (ma.Audience_metadata) > 0  
THEN CAST(JSON_VALUE(ISNULL(NULLIF(ma.Audience_metadata,''),'{}'),'$.participantMode') as int) ELSE 0 END as Batch_user_status,  
CASE  
WHEN ISJSON (ma.participation_log) > 0 AND (JSON_VALUE(ma.Participation_log,'$.sessionParticipationLog') IS NULL OR JSON_VALUE(ISNULL(NULLIF(ma.Participation_log,''),'{}'),'$.sessionParticipationLog') = '[]') AND JSON_VALUE(ISNULL(NULLIF(ma.Participation_log,''),'{}'),'$.attendance') = 0 then 'present' 
WHEN ISJSON (ma.participation_log) > 0 AND (select cast(JSON_VALUE(Setting_Value,'$.classroomModuleConfig.considerAllSessionAttendanceForBatchCompletion') as bit) from Application_Settings where Setting_Id = 44) = 0 
AND JSON_VALUE(ma.Participation_log,'$.sessionParticipationLog') IS NOT NULL AND JSON_VALUE(ISNULL(NULLIF(ma.Participation_log,''),'{}'),'$.sessionParticipationLog') <> '[]' AND 
EXISTS 
( 
	select  
	attendance 
	from OPENJSON(JSON_VALUE(ISNULL(NULLIF(ma.Participation_log,''),'{}'),'$.sessionParticipationLog')) 
	with  
	( 
		attendance int '$.attendance' 
	) 
	where attendance = 0 
) 

THEN 'present' 
WHEN ISJSON (ma.participation_log) > 0 AND (select cast(JSON_VALUE(Setting_Value,'$.classroomModuleConfig.considerAllSessionAttendanceForBatchCompletion') as bit) from Application_Settings where Setting_Id = 44) = 1  
AND JSON_VALUE(ma.Participation_log,'$.sessionParticipationLog') IS NOT NULL AND JSON_VALUE(ISNULL(NULLIF(ma.Participation_log,''),'{}'),'$.sessionParticipationLog') <> '[]' AND 
( 
	0 
	= 
	ALL 
	( 
		select  
		attendance 
		from OPENJSON(JSON_VALUE(ISNULL(NULLIF(ma.Participation_log,''),'{}'),'$.sessionParticipationLog')) 
		with  
		( 
			attendance int '$.attendance' 
		) 
	) 
) 
THEN 'present' ELSE 'absent' end as Attendance_status, 
CASE  
WHEN ISJSON (ma.participation_log) > 0 AND (JSON_VALUE(ma.Participation_log,'$.sessionParticipationLog') IS NULL OR JSON_VALUE(ISNULL(NULLIF(ma.Participation_log,''),'{}'),'$.sessionParticipationLog') = '[]') THEN JSON_VALUE(ISNULL(NULLIF(ma.Participation_log,''),'{}'),'$.comments') 
WHEN ISJSON (ma.participation_log) > 0 AND ISJSON(JSON_VALUE(ISNULL(NULLIF(ma.Participation_log,''),'{}'),'$.sessionParticipationLog')) > 0 
THEN  
( 
	select  
	STRING_AGG(NULLIF(comments,''),',') 
	from OPENJSON(JSON_VALUE(ISNULL(NULLIF(ma.Participation_log,''),'{}'),'$.sessionParticipationLog')) 
	with  
	( 
		comments NVARCHAR(MAX) '$.comments' 
	) 
) 
ELSE null END as Comments, 
( 
	select 
	COUNT(1) as TotalSessions 
	from Batch_Sessions 
	where  
	Module_Id = ma.Module_Id and Batch_Id = mb.batch_id 
	group by Module_Id,Batch_Id 
	union 
	select null as TotalSessions 
	where not exists 
	( 
		select 
		COUNT(1) as TotalSessions 
		from Batch_Sessions 
		where  
		Module_Id = ma.Module_Id and Batch_Id = mb.batch_id 
		group by Module_Id,Batch_Id 
	) 
) as TotalSessions, 
CASE  
WHEN ISJSON (ma.participation_log) > 0 AND (JSON_VALUE(ma.Participation_log,'$.sessionParticipationLog') IS NOT NULL  
AND JSON_VALUE(ISNULL(NULLIF(ma.Participation_log,''),'{}'),'$.sessionParticipationLog') <> '[]') 
THEN 
( 
	select  
	COUNT(1) 
	from OPENJSON(JSON_VALUE(ISNULL(NULLIF(ma.Participation_log,''),'{}'),'$.sessionParticipationLog')) 
	with  
	( 
	attendance int '$.attendance' 
	) 
	where attendance = 0 
) 
ELSE 
null 
END as SessionsAttended, 
CASE WHEN (ISJSON (ma.participation_log) > 0 ) THEN JSON_VALUE(ISNULL(NULLIF(ma.Participation_log,''),'{}'),'$.sessionParticipationLog') ELSE null END as SessionParticipationLog, 
ma.Published_On as EnrolledOn, 
CASE WHEN  
EXISTS(SELECT TOP 1 * FROM Evaluations WHERE Evaluation_Entity_Id = ma.Module_Id) 
THEN 
1 ELSE 0 END AS isSurveyAvailable, 

CASE WHEN exists 
( 
	SELECT TOP 1 * FROM Evaluation_Audiences 
	JOIN Evaluation_Runs ON Evaluation_Audiences.Evaluation_Id = Evaluation_Runs.Evaluation_Id
	AND Evaluation_Audiences.Evaluation_Run_Id = Evaluation_Runs.Evaluation_Run_Id WHERE 
	Evaluation_Audiences.Evaluation_Id = (SELECT TOP 1 Evaluation_Id FROM Evaluations WHERE Evaluation_Entity_Id = ma.Module_Id)
	AND Evaluation_Runs.Evaluation_Run_Entity_Id = mb.Batch_Id AND Evaluator_User_Id = ma.User_Id AND Evaluation_Status = 1
) 
THEN 
1 ELSE 0 END AS isSurveyAttended, 

mb.Batch_Status as batchStatus 

from   
( 

	select  
	Module_ID, 
	User_Id, 
	Completion_Due_Date, 
	Published_On, 
	Is_complete, 
	Completed_On, 
	Updated_On, 
	Is_Replay_Accessible, 
	Participant_Duration, 
	( 
		select attendance,comments,sessionParticipationLog,participation.batchId  for json path,WITHOUT_ARRAY_WRAPPER 
	) as Participation_Log, 
	( 
		select enrollmentType,participantMode,audMeta.batchId,webhookResponse  for json path,WITHOUT_ARRAY_WRAPPER 
	) as Audience_Metadata, 
	Completion_Percentage, 
	Cumulative_Time_Spent, 
	Enrollment_Type 
	from module_audiences 
	cross apply 
	( 
		select JSON_VALUE(Participation_Log,'$.attendance') as attendance,JSON_VALUE(Participation_Log,'$.comments') as 		comments,JSON_Query(Participation_Log,'$.sessionParticipationLog') as sessionParticipationLog,JSON_VALUE(Participation_Log,'$.batchId') as batchId 
		union  
		select  
		attendance,comments,sessionParticipationLog,batchId 
		from OPENJSON(Participation_Log,'$.additionalParticipationLogs') 
		with 
		( 
			attendance int '$.attendance', 
			comments NVARCHAR(MAX) '$.comments', 
			sessionParticipationLog NVARCHAR(MAX)  '$.sessionParticipationLog'  AS JSON,  
			batchId int '$.batchId' 
		) 
	)as participation 
	cross apply
	(
		select JSON_MODIFY(Audience_Metadata,'$.webhookResponse',SUBSTRING(JSON_VALUE(Audience_Metadata,'$.webhookResponse'),1,3))  as audienceMetaData
	) audienceMeta
	cross apply 
	( 
		select 
		JSON_VALUE(audienceMetaData,'$.enrollmentType') as enrollmentType,
		JSON_VALUE(audienceMetaData,'$.participantMode') as participantMode,
		JSON_VALUE(audienceMetaData,'$.batchId') as batchId,
		(
			select value from openjson(audienceMetaData) where [key] = 'webhookResponse'
		)  as webhookResponse 
		union  
		select  
		enrollmentType,participantMode,batchId,SUBSTRING(webhookResponse,1,3)
		from OPENJSON(audienceMetaData,'$.additionalBatches') 
		with 
		( 
			enrollmentType int '$.enrollmentType', 
			participantMode int '$.participantMode', 
			batchId int '$.batchId', 
			webhookResponse NVARCHAR(MAX) '$.webhookResponse' 
		) 
	)as audMeta 
	where module_id in (select Module_ID from modules where Module_Type = 4) and audMeta.batchId = participation.batchId 
) as ma  

left join Module_Batches mb on CAST(JSON_VALUE(ISNULL(NULLIF(ma.Audience_metadata,''),'{}'),'$.batchId') as int) = mb.batch_id  

inner join Modules MODULE ON MODULE.Module_ID = ma.Module_ID 

GO


---- End of Script 10


CREATE OR ALTER VIEW [dbo].[Classroom_Module_Session_Users]
AS

select ma.Module_Id,
ma.User_Id,
mb.Batch_Id,
CASE When ISJSON (ma.Audience_metadata) > 0
THEN CAST(JSON_VALUE(ISNULL(NULLIF(ma.Audience_metadata,''),'{}'),'$.participantMode') as int) ELSE 0 END as Batch_user_status,
attendance as Attendance_status,
comments as Comments,
SessionId,
bs.Session_Name,
bs.Session_Start_Date,
bs.Session_End_Date,
ma.Published_On as EnrolledOn,
CASE WHEN
EXISTS(SELECT TOP 1 * FROM Evaluations WHERE Evaluation_Entity_Id = ma.Module_Id) 
THEN
1 ELSE 0 END AS isSurveyAvailable,

CASE WHEN exists 
( 
	SELECT TOP 1 * FROM Evaluation_Audiences 
	JOIN Evaluation_Runs ON Evaluation_Audiences.Evaluation_Id = Evaluation_Runs.Evaluation_Id
	AND Evaluation_Audiences.Evaluation_Run_Id = Evaluation_Runs.Evaluation_Run_Id WHERE 
	Evaluation_Audiences.Evaluation_Id = (SELECT TOP 1 Evaluation_Id FROM Evaluations WHERE Evaluation_Entity_Id = ma.Module_Id)
	AND Evaluation_Runs.Evaluation_Run_Entity_Id = mb.Batch_Id AND Evaluator_User_Id = ma.User_Id AND Evaluation_Status = 1
)
THEN
1 ELSE 0 END AS isSurveyAttended,

mb.Batch_Status as batchStatus

from  
(

select
Module_ID,
User_Id,
Completion_Due_Date,
Published_On,
Is_complete,
Completed_On,
Updated_On,
Is_Replay_Accessible,
Participant_Duration,
attendance,comments,sessionId,participation.batchId,
(
select enrollmentType,participantMode,audMeta.batchId,webhookResponse  for json path,WITHOUT_ARRAY_WRAPPER
) as Audience_Metadata,
Completion_Percentage,
Cumulative_Time_Spent,
Enrollment_Type
from module_audiences
cross apply
(
select
JSON_VALUE(Participation_Log,'$.attendance') as attendance,
JSON_VALUE(Participation_Log,'$.comments') as comments,
null as sessionId,
JSON_VALUE(Participation_Log,'$.batchId') as batchId
where JSON_Query(Participation_Log,'$.sessionParticipationLog') = '[]' or JSON_Query(Participation_Log,'$.sessionParticipationLog') is null
union
select
attendance,
comments,
sessionId,
JSON_VALUE(Participation_Log,'$.batchId') as batchId
from
OPENJSON(JSON_Query(Participation_Log,'$.sessionParticipationLog'))
WITH
(
attendance int '$.attendance',
comments NVARCHAR(MAX) '$.comments',
sessionId NVARCHAR(MAX) '$.sessionId'
)
where JSON_Query(Participation_Log,'$.sessionParticipationLog') is not null and JSON_Query(Participation_Log,'$.sessionParticipationLog') <> '' and JSON_Query(Participation_Log,'$.sessionParticipationLog') <> '[]'
union
select
attendance,comments,null as sessionId,batchId
from OPENJSON(Participation_Log,'$.additionalParticipationLogs')
with (
attendance int '$.attendance',
comments NVARCHAR(MAX) '$.comments',
sessionParticipationLog NVARCHAR(MAX)  '$.sessionParticipationLog'  AS JSON,
batchId int '$.batchId'
)
where sessionParticipationLog is null or sessionParticipationLog = '[]'
union
select
attendance,comments,sessionId,batchId
from OPENJSON(Participation_Log,'$.additionalParticipationLogs')
with (
sessionParticipationLog NVARCHAR(MAX)  '$.sessionParticipationLog'  AS JSON,
batchId int '$.batchId'
)
OUTER APPLY
(
select
attendance,
comments,
sessionId
from
OPENJSON(sessionParticipationLog)
WITH
(
attendance int '$.attendance',
comments NVARCHAR(MAX) '$.comments',
sessionId NVARCHAR(MAX) '$.sessionId'
)
) spl
where sessionParticipationLog is not null and sessionParticipationLog <> '' and  sessionParticipationLog <> '[]'
)as participation
cross apply
(
select JSON_VALUE(Audience_Metadata,'$.enrollmentType') as enrollmentType,JSON_VALUE(Audience_Metadata,'$.participantMode') as participantMode,JSON_VALUE(Audience_Metadata,'$.batchId') as batchId,JSON_VALUE(Audience_metadata,'$.webhookResponse') as webhookResponse
union
select
enrollmentType,participantMode,batchId,webhookResponse
from OPENJSON(Audience_Metadata,'$.additionalBatches')
with (
enrollmentType int '$.enrollmentType',
participantMode int '$.participantMode',
batchId int '$.batchId',
webhookResponse NVARCHAR(MAX) '$.webhookResponse'
)
)as audMeta
 where module_id in (select Module_ID from modules where Module_Type = 4) and audMeta.batchId = participation.batchId
) as ma

left join Module_Batches mb on ma.batchId = mb.batch_id

inner join Modules MODULE ON MODULE.Module_ID = ma.Module_ID

left join Batch_Sessions as bs on SessionId = bs.Module_SessionRecord_Id

GO


---- End of Script 11


CREATE OR ALTER   PROCEDURE [dbo].[GetDefaultSkillMappingDetails]
	@skillId INT = null,@userId INT = null
AS
BEGIN

--IF OBJECT_ID('tempdb..#tblMappingIds') IS NOT NULL
--    DROP TABLE #tblMappingIds

--IF OBJECT_ID('tempdb..#tblFieldIds') IS NOT NULL
--    DROP TABLE #tblFieldIds

--IF OBJECT_ID('tempdb..#tblEligibleUserIdsForMappingIds') IS NOT NULL
--    DROP TABLE #tblEligibleUserIdsForMappingIds


CREATE TABLE #tblMappingIds (Id INT identity(1,1),Mapping_Id INT NOT NULL)  
CREATE TABLE #tblFieldIds (Id INT identity(1,1),Field_Id INT NOT NULL)  
CREATE TABLE #tblEligibleUserIdsForMappingIds (Mapping_Id INT,User_Id INT)  
DECLARE @query NVARCHAR(MAX) = ''  
DECLARE @fieldIdCount INT  
DECLARE @mappingIdCount INT  
DECLARE @fieldLoopCounter INT = 1  
DECLARE @mappingLoopCounter INT = 1  
DECLARE @fieldId INT  
DECLARE @userCount INT  
DECLARE @mappingId INT  
DECLARE @userFilterQuery NVARCHAR(MAX) = '';

  IF @userId IS NOT NULL
  BEGIN
	SET @userFilterQuery = N'  AND Users.USER_id = '+CAST(@userId as varchar(20))
  END

INSERT INTO #tblMappingIds select Mapping_Id from User_Defined_Fields_Skills_Mapping   
SET @mappingIdCount = (SELECT COUNT(Id) from #tblMappingIds)  
  
WHILE(@mappingLoopCounter <= @mappingIdCount)  
BEGIN   
  SET @mappingId = (SELECT Mapping_Id from #tblMappingIds WHERE Id = @mappingLoopCounter)  
  INSERT INTO #tblFieldIds select distinct Field_Id from UDFS_Mapping_Field_Value_Associations where Mapping_Id=@mappingId  
  SET @fieldIdCount = (SELECT COUNT(Id) from #tblFieldIds)  
  SET @query = ''  
  WHILE(@fieldLoopCounter <= @fieldIdCount)  
  BEGIN  
   SET @fieldId = (SELECT Field_Id from #tblFieldIds WHERE Id = @fieldLoopCounter)  
   IF @query != ''  
   BEGIN  
    SET @query = @query + ' INTERSECT '  
   END  
   SET @query = @query + 'select distinct User_Meta_Data.User_Id from User_Meta_Data 
   inner join Users on User_Meta_Data.User_Id = Users.User_Id 
   where Users.User_Status <> 2 and Field_Id = ' + cast(@fieldId as varchar(20)) + ' and Field_Value in (' +   
    STUFF((SELECT ',''' + cast(List_Item_Id as varchar(20)) + ''''  
     FROM UDFS_Mapping_Field_Value_Associations  
     WHERE Field_Id = @fieldId and Mapping_Id = @mappingId  
     FOR XML PATH('')  
     ), 1, 1, '')  
     + ') AND User_Contexts LIKE ''%2%'''+@userFilterQuery -- Include only users with LEARNER context
   SET @fieldLoopCounter = @fieldLoopCounter + 1        
  END  
  
  IF @query != ''  
  BEGIN  
   SET @query = '
       INSERT INTO #tblEligibleUserIdsForMappingIds select @mappingId,User_Id from  
      (' + @query  
      + ')a   
      '  
  END  
  --INSERT INTO #tblEligibleUserIdsForMappingIds EXEC sp_executesql @query, N'@mappingId INT',@mappingId = @mappingId  
   EXEC sp_executesql @query, N'@mappingId INT',@mappingId = @mappingId  
  
SET @mappingLoopCounter = @mappingLoopCounter + 1  
END  


  
select   
Mapping_Id as mappingId,  
(  
  select count(distinct User_Id)  
  from  #tblEligibleUserIdsForMappingIds  
  where Mapping_Id = udfSkillsMapping.Mapping_Id  
) as userCount,  
(  
  select   
  Target_Competency_Level as competencyLevel,  
  Is_Mandatory as isMandatory,  
  Skills.Skill_Id as skillId,  
  skill_Name as name,  
  skill_Description as description,  
  Skill_Image_Url as imageUrl,  
  Programs.Program_Id as programId,  
  Program_Name as programName,  
  Program_Description as programDescription,  
  (  
  select count(distinct User_Id) from Skill_Users_Mapping where Skill_Id = Skills.Skill_Id and User_Context_Id  = 2  
  and User_Id in   
  (  
  select User_Id  
  from  #tblEligibleUserIdsForMappingIds  
  where Mapping_Id =  udfSkillsMapping.Mapping_Id   
  )  
  ) as userCount  
  from UDFS_Mapping_Skill_Associations  
  inner join Skills on UDFS_Mapping_Skill_Associations.Skill_Id = Skills.Skill_Id  
  inner join Programs on Skills.Program_Id = Programs.Program_Id  
  where Mapping_Id =  udfSkillsMapping.Mapping_Id 
  FOR JSON PATH   
) as defaultSkillsJson,  
(  
  select   
  Field_Id as fieldId,  
  Field_Name as fieldName,  
  Field_Type as fieldType,  
  null as fieldValue,  
  null as fieldCondition,  
  Is_Mandatory as isMandatory,  
  JSON_QUERY('[' +    
   STUFF((SELECT ',' + cast(List_Item_Id as varchar(20))  
   FROM UDFS_Mapping_Field_Value_Associations  
   WHERE Mapping_Id = udfSkillsMapping.Mapping_Id and Field_Id = orgMetaDataDefinitions.Field_ID
   FOR XML PATH('')  
   ), 1, 1, '')  
  + ']') as [values],  
  (  
  select   
  List_Item_Id as listItemId,  
  List_Item_Value as listItemValue,  
  List_Item_Condition as listItemCondition,  
  cast(0 as bit) as isAssignedToUsers  
  from User_Defined_Fields_List_Master where Field_Id = orgMetaDataDefinitions.Field_Id  
  FOR JSON PATH   
  ) as allowedValues  
  from Organisation_Meta_Data_Definitions orgMetaDataDefinitions  
  where Field_Id in (select Field_Id from UDFS_Mapping_Field_Value_Associations where Mapping_Id = udfSkillsMapping.Mapping_Id )  
  ORDER BY Field_Name  
  FOR JSON PATH ,INCLUDE_NULL_VALUES      
) as qualifyingFieldsJson  
from User_Defined_Fields_Skills_Mapping udfSkillsMapping  
where 
(
	(
		@skillId is null 
		or  
		Mapping_Id in
		(
			select Mapping_Id from UDFS_Mapping_Skill_Associations where Skill_Id = @skillId
		)
	)  and 
	( 
		( 
			@userId is null
			or
			(	  
				select count(distinct User_Id)  
				from  #tblEligibleUserIdsForMappingIds  
				where Mapping_Id = udfSkillsMapping.Mapping_Id  
			) > 0
		)
	)
)

END

GO
---- End of Script 12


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
	WITH (difficultyLevelId int '$.difficultyLevelId',positivePoints decimal(18,1) '$.positivePoints',negativePoints decimal(18,1) '$.negativePoints')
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
CASE WHEN SUM(isnull(Score,0)) > 0
THEN
	CASE WHEN SUM(isnull(QuestionScore,0)) > 0
	THEN
		CAST(isnull(SUM(isnull(Score,0))/SUM(QuestionScore)*100,0) AS decimal(18,0))
	ELSE
		CAST(isnull(SUM(isnull(Score,0)),0) AS decimal(18,0))
	END
ELSE
	0
END AS UserScorePercentage,
CASE WHEN 0<(select passCriteria from ctePassCriteriaForActivity where Activity_Id = baseTable.Activity_Id)
THEN
	(CASE WHEN SUM(QuestionScore) > 0
	THEN
	(
		CASE WHEN ROUND(SUM(Score)/SUM(QuestionScore)*100,0) >=
		(
			select passCriteria from ctePassCriteriaForActivity where Activity_Id = baseTable.Activity_Id
		)
		THEN 'Pass' ELSE 'Fail' END 
	)
	ELSE
		'Pass'
	END)
ELSE
	'Pass'
END
as Result,
SUM(cast(Is_Correct as int)) as CorrectCount,
(
	select Count(Question_No) from Quiz_Question_Objects where Quiz_Id = baseTable.Activity_Id
) as QuestionCount,
Attempt_Number as AttemptNumber
	FROM
		(
			SELECT Activity_ID,User_Id,Question_No,QuestionScore,Attempt_Number,Max(Score) As Score,Max(CAST(ISNULL(Is_Correct,0) AS INT)) as Is_Correct
			FROM
			cteQuizDetails 
			group by Activity_ID,User_Id,Question_No,QuestionScore,Attempt_Number
		) AS baseTable
group by Activity_Id,User_Id,Attempt_Number




GO
---- End of Script 13


/****** Object:  View [dbo].[QuizScore_View]    Script Date: 1/30/2020 2:44:02 PM ******/
DROP VIEW [dbo].[QuizScore_View]
GO
/****** Object:  View [dbo].[QuizScore_View]    Script Date: 1/30/2020 2:44:02 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

-- Performance improvement after seeing issue in MNM Dealership DB

CREATE VIEW [dbo].[QuizScore_View] AS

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
	WITH (difficultyLevelId int '$.difficultyLevelId',positivePoints decimal(18,1) '$.positivePoints',negativePoints decimal(18,1) '$.negativePoints')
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
	Quiz_Participant_Answers.Question_No,
	positivePoints as QuestionScore,
	CASE WHEN Is_Correct = 1
	THEN 
	positivePoints
	ELSE
	negativePoints
	END as score,
	Is_Correct

	FROM Activities  
	INNER JOIN Quiz_Question_Objects ON Activities.Activity_ID = Quiz_Question_Objects.Quiz_Id
	INNER JOIN Quiz_Participant_Answers ON Activities.Activity_ID = Quiz_Participant_Answers.Quiz_Id and Quiz_Question_Objects.Question_No = Quiz_Participant_Answers.Question_No 
	INNER JOIN cteQuizPointsForDifficultyLevel ON cteQuizPointsForDifficultyLevel.Activity_Id = Activities.Activity_Id and difficultyLevelId = Quiz_Question_Objects.Difficulty_Level
	WHERE Activities.Activity_Type_ID = 3
)
SELECT Activity_Id  as ActivityId,
	User_Id as UserId,
	SUM(Score) as UserScore,
	SUM(QuestionScore) as QuestionTotalScore,
	CASE WHEN SUM(isnull(Score,0)) > 0
	THEN
		CASE WHEN SUM(isnull(QuestionScore,0)) > 0
		THEN
			CAST(isnull(SUM(isnull(Score,0))/SUM(QuestionScore)*100,0) AS decimal(18,0))
		ELSE
			CAST(isnull(SUM(isnull(Score,0)),0) AS decimal(18,0))
		END
	ELSE
		0
	END AS UserScorePercentage,
	CASE WHEN 0<(select cPc.passCriteria from ctePassCriteriaForActivity as cPc where cPc.Activity_Id = baseTable.Activity_Id)
	THEN
		(CASE WHEN SUM(QuestionScore) > 0
		THEN
		(
			CASE WHEN ROUND(SUM(Score)/SUM(QuestionScore)*100,0) >=
			(
				select cPc.passCriteria from ctePassCriteriaForActivity as cPc where cPc.Activity_Id = baseTable.Activity_Id
			)
			THEN 'Pass' ELSE 'Fail' END 
		)
		ELSE
			'Pass'
		END)
	ELSE
		'Pass'
		END
	as Result,
	SUM(cast(Is_Correct as int)) as CorrectCount,
	(
		select Count(QQO.Question_No) from Quiz_Question_Objects QQO where QQO.Quiz_Id = baseTable.Activity_Id
	) as QuestionCount

	FROM
	(
		SELECT Activity_ID,User_Id,Question_No,QuestionScore,Max(Score) As Score,Max(CAST(ISNULL(Is_Correct,0) AS INT)) as Is_Correct
		FROM
		cteQuizDetails 
		group by Activity_ID,User_Id,Question_No,QuestionScore
	) as baseTable
	group by Activity_Id,User_Id 
GO
---- End of Script 14


IF (SELECT CAST(JSON_QUERY(Setting_Value, '$.ojtConfiguration') AS NVARCHAR(500)) FROM Application_settings WHERE Setting_Id = 42) IS NOT NULL
BEGIN
    UPDATE Application_Settings
	SET Setting_Value = JSON_MODIFY(Setting_Value, '$.ojtConfiguration.isBeta',CAST(1 as BIT) )
	WHERE Setting_Id = 42;
END
GO
---- End of Script 15


Update Constants_Email_Types
SET 
	Template_File_Path = 'https://disprzblobindia.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/SurveyReminder.html',
	Email_Header_Text = N'Hi {{evaluatorName}},

A gentle reminder to complete the survey - <b>{{evaluationName}}</b> which is due on <b>{{evaluationDueDate}}</b>. Request you to complete it at the earliest possible time.',
	Email_Footer_Text = N'For questions or clarifications, please reach out to <a href="mailto:support@disprz.com">support@disprz.com</a>. You can also reach out to your Customer Success PoC or your HR for more details. Have a great day ahead!

Regards, 
Customer Success Team 
The Disprz Team'
WHERE Email_Type_Id = 74
---- End of Script 16


IF COL_LENGTH('Programs', 'Created_On') IS NULL
BEGIN
	ALTER TABLE [dbo].[Programs]
		ADD [Created_On] [datetime] NOT NULL DEFAULT getutcdate();
END
GO

UPDATE [dbo].[Programs]
	SET [Created_On] = [Updated_On]
GO

IF COL_LENGTH('Programs_DELETED', 'Created_On') IS NULL
BEGIN
	ALTER TABLE [dbo].[Programs_DELETED]
		ADD [Created_On] [datetime] NOT NULL DEFAULT getutcdate();
END
GO

UPDATE [dbo].[Programs_DELETED]
	SET [Created_On] = [Updated_On]
GO
---- End of Script 17


IF COL_LENGTH('Skills', 'Created_On') IS NULL
BEGIN
	ALTER TABLE [dbo].[Skills]
		ADD [Created_On] [DATETIME] NOT NULL DEFAULT GETUTCDATE();
END
GO

UPDATE [dbo].[Skills]
	SET [Created_On] = [Updated_On]
GO

IF COL_LENGTH('Skills_DELETED', 'Created_On') IS NULL
BEGIN
	ALTER TABLE [dbo].[Skills_DELETED]
		ADD [Created_On] [DATETIME] NOT NULL DEFAULT GETUTCDATE();
END
GO

UPDATE [dbo].[Skills_DELETED]
	SET [Created_On] = [Updated_On]
GO
---- End of Script 18


UPDATE mooc_partners SET meta_data = JSON_MODIFY(meta_data, '$.isMigrated ', cast(0 as bit)) where partner_id = 50001
GO
---- End of Script 19


WITH cteAdmReport as
(
 SELECT * FROM Application_Settings
 CROSS APPLY OPENJSON(Setting_Value,'$.adminReportItems') r
 WHERE Setting_Id = 48
 AND JSON_VALUE(r.value, '$.name') = 'Supervised OJT Report'
)
 Update cteAdmReport SET 
 Setting_Value = JSON_MODIFY(Setting_Value , '$.adminReportItems[' + cteAdmReport.[key] + '].name', 'Skydive Report') where Setting_Id = 48
 GO
---- End of Script 20


EXEC UTIL_CheckAndAddNewTerminology @TermIdentifier = 'term_ojt', @TermConfig = '{"itemIdentifier": "term_ojt","itemName": "Skydive","singularForm": "Skydive","pluralForm": "Skydives","examples": ["On-The-Job-Training"]}'
GO
---- End of Script 21


IF COL_LENGTH('Modules', 'Created_On') IS NULL
BEGIN
	ALTER TABLE [dbo].[Modules]
		ADD [Created_On] [DATETIME] NOT NULL DEFAULT GETUTCDATE();
END
GO

UPDATE [dbo].[Modules]
	SET [Created_On] = [Updated_On]
GO

IF COL_LENGTH('Modules_DELETED', 'Created_On') IS NULL
BEGIN
	ALTER TABLE [dbo].[Modules_DELETED]
		ADD [Created_On] [DATETIME] NOT NULL DEFAULT GETUTCDATE();
END
GO

UPDATE [dbo].[Modules_DELETED]
	SET [Created_On] = [Updated_On]
GO
---- End of Script 22


UPDATE oldEQ
	SET 
		oldEQ.Question_Order = newEQ.newQuestionOrder
    FROM Evaluation_Questions oldEQ 
    INNER JOIN evaluations eval ON eval.evaluation_id = oldEQ.evaluation_id
    JOIN 
        (
            SELECT 
                eq.evaluation_id,
                eq.Evaluation_Question_Id, 
                ROW_NUMBER() OVER (PARTITION BY eq.evaluation_id ORDER by id, Question_Order) AS newQuestionOrder 
            FROM Evaluation_Questions eq
            INNER JOIN 
                (
                    SELECT evaluation_id,
                        ROW_NUMBER() OVER (PARTITION BY evaluation_id ORDER BY MIN(Evaluation_Question_Id)) AS id, group_Name AS sectionName 
                    FROM Evaluation_Questions 
                    GROUP BY Evaluation_Id, Group_Name
                ) tmpSections  
            ON tmpSections.sectionName = Group_Name
            AND eq.evaluation_id = tmpSections.evaluation_id
        ) newEQ 
    ON oldEQ.Evaluation_Id = newEQ.Evaluation_Id 
        AND oldEQ.Evaluation_Question_Id = newEQ.Evaluation_Question_Id
---- End of Script 23

SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER FUNCTION dbo.CheckIfUserPartOfCohort(@userId INT, @udfJson NVARCHAR(MAX))         
RETURNS BIT          
AS          
BEGIN   

    DECLARE @tblUdfs TABLE (
        Field_Id INT,
        List_Item_Id INT
    )

    INSERT INTO @tblUdfs
    SELECT 
        Field_Id,
        List_Item_Id
    FROM OPENJSON(@udfJson)
    WITH 
    (   
        Field_Id INT '$.fieldId',  
        List_Item_Id INT '$.listItemId'
    )

    DECLARE @uniqueFieldIdsCount INT = (SELECT COUNT(DISTINCT Field_Id) FROM @tblUdfs);

	RETURN (
        CASE 
            WHEN 
                EXISTS (
                    SELECT 
                        1
                    FROM @tblUdfs AS udfs
                    INNER JOIN Organisation_Meta_Data_Definitions AS omdd
                        ON omdd.Field_ID = udfs.Field_Id AND omdd.Field_Type = 'List'
                    INNER JOIN User_Meta_Data AS umd 
                        ON umd.Field_Id = udfs.Field_Id AND umd.Field_Value = udfs.List_Item_Id
                    WHERE umd.User_Id = @userId
                    HAVING (STRING_AGG(concat(cast(udfs.Field_Id as nvarchar(50)), ':', cast(udfs.List_Item_Id as nvarchar(50))), '#') within group (order by udfs.Field_Id, udfs.List_Item_Id)) =
                        (STRING_AGG(concat(cast(umd.Field_Id as nvarchar(50)), ':', cast(umd.Field_Value as nvarchar(50))), '#') within group (order by udfs.Field_Id, udfs.List_Item_Id))
                        AND (Count(DISTINCT udfs.Field_Id) = @uniqueFieldIdsCount)
            )
            THEN 1
            ELSE 0
        END
    );

END
GO

---- End of Script 24

IF NOT EXISTS (
    SELECT 1
FROM application_settings 
    CROSS APPLY OPENJSON(JSON_QUERY(Setting_Value, '$.webEntitlements'))
WHERE setting_id = 33 AND [key] = 'ContentCollectionConfiguration')
BEGIN
    UPDATE application_settings
    SET Setting_Value = JSON_MODIFY(Setting_Value, '$.webEntitlements.ContentCollectionConfiguration', JSON_QUERY(N'{"isEnabled": false, "minContentCount": 3, "maxContentCount":12}'))
    WHERE setting_id = 33
END 
GO

---- End of Script 24

IF COL_LENGTH('Entity_Context_Tags', 'Context_Type') IS NULL
BEGIN
	ALTER TABLE Entity_Context_Tags 
    ADD Context_Type INT NOT NULL CONSTRAINT Default_ContextType DEFAULT 2
END
GO

IF COL_LENGTH('Entity_Context_Tags', 'Context_Type') IS NOT NULL
BEGIN
    DECLARE @ContentCollectionTags NVARCHAR(MAX) = N'["Personal development and Wellness","Technology","Business","Finance","Language"]';
    INSERT INTO Entity_Context_Tags (Tag_Name, Updated_On, Context_Type)
    SELECT [value], GETUTCDATE(), 3
    FROM OPENJSON(@ContentCollectionTags) tags
    LEFT JOIN Entity_Context_Tags ect 
        ON ect.Tag_Name = tags.[value]
    WHERE ect.Tag_Id IS NULL
END
GO

---- End of Script 25

/****** Object:  View [dbo].[Content_Collections_View]    Script Date: 17/04/2023 ******/
DROP VIEW IF EXISTS [dbo].[Content_Collections_View]
GO
/****** Object:  View [dbo].[Content_Collections_View]    Script Date: 17/04/2023 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO



CREATE VIEW [dbo].[Content_Collections_View] AS

    WITH Content_Collection_Audience_For_Modules AS
    (
        SELECT 
            lj.Journey_Id as Content_Collection_Id,
            m.Module_ID as Content_Id,
            ma.User_Id as User_Id,
            ISNULL(ma.Is_Complete, 0) as Is_User_Completed,
            ma.Last_Accessed_On as Last_Accessed_On,
            1 as Learning_Item_Type
        FROM Learner_Journeys lj
        LEFT JOIN Journey_Mandatory_Learning jml
            ON lj.Journey_Id = jml.Journey_Id AND
                jml.Learning_Item_Type = 1
        LEFT JOIN Modules m
            ON m.Module_ID = jml.Learning_Item_Id
        LEFT JOIN Module_Audiences ma 
            ON m.Module_ID = ma.Module_id
                AND 
                (
                    (JSON_VALUE(lj.Journey_MetaData, '$.audienceType') = 1)
                    OR
                    (ma.User_Id IS NULL OR dbo.CheckIfUserPartOfCohort(ma.User_Id, 
                        (
                            SELECT 
                                Field_Id as fieldId,
                                List_Item_Id as listItemId
                            FROM Entity_User_Defined_Field_Associations
                            WHERE context_Id = lj.Journey_Id AND context_Type = 5 
                            FOR JSON PATH
                        )
                    ) = 1)
                )
                AND EXISTS (SELECT 1 FROM Users WHERE User_Id = ma.User_Id AND User_Status = 1)
        WHERE lj.Journey_Type = 3
    ),
    
    Is_Artifact_Enabled AS 
    (
        SELECT
            1 as Is_Enabled
        FROM Application_Settings 
        WHERE setting_Id = 44 AND 
            JSON_VALUE(Setting_Value, ISNULL('$.artifactModuleConfig.enabled', '{}')) =  CAST (1 AS BIT)
    ),

    Content_Collection_Audience_For_Artifacts AS
    (
        SELECT 
            lj.Journey_Id as Content_Collection_Id,
            a.Id as Content_Id,
            aa.User_Id as User_Id,
            ISNULL(aa.Is_Complete, 0) as Is_User_Completed,
            aa.Updated_On as Last_Accessed_On,
            2 as Learning_Item_Type
        FROM Learner_Journeys lj
        LEFT JOIN Journey_Mandatory_Learning jml
            ON lj.Journey_Id = jml.Journey_Id AND jml.Learning_Item_Type = 2
        LEFT JOIN Artifacts a
            ON a.Id = jml.Learning_Item_Id
        LEFT JOIN Artifact_Audiences aa
            ON a.Artifact_Id = aa.Artifact_Id
                AND 
                (
                    (JSON_VALUE(lj.Journey_MetaData, '$.audienceType') = 1)
                    OR
                    (aa.User_Id IS NULL OR dbo.CheckIfUserPartOfCohort(aa.User_Id, 
                        (
                            SELECT 
                                Field_Id as fieldId,
                                List_Item_Id as listItemId
                            FROM Entity_User_Defined_Field_Associations
                            WHERE context_Id = lj.Journey_Id AND context_Type = 5 
                            FOR JSON PATH
                        )
                    ) = 1)
                )
                AND EXISTS (SELECT 1 FROM Users WHERE User_Id = aa.User_Id AND User_Status = 1)
        WHERE 
            lj.Journey_Type = 3 AND 
            EXISTS (SELECT 1 FROM Is_Artifact_Enabled)
            
    ) 

    SELECT 
        * 
    FROM Content_Collection_Audience_For_Modules

    UNION 

    SELECT 
        * 
    FROM Content_Collection_Audience_For_Artifacts    

GO

---- End of Script 26

UPDATE Constants_Notification_Types 
SET Notification_Description = 'OTP for starting {term_ojt_n}' 
WHERE Notification_Type_Id = 68 AND Notification_Type_Name ='OJT_START'

UPDATE Constants_Notification_Types 
SET Notification_Description = 'OTP for concluding {term_ojt_n}' 
WHERE Notification_Type_Id = 69 AND Notification_Type_Name ='OJT_CONCLUDE'

UPDATE Constants_Notification_Types 
SET Notification_Text = 'You have attended an {term_ojt_1} session and your mentor has updated the details. Click here to view the status.', 
    Notification_Description = 'When users complete an {term_ojt_1}' 
WHERE Notification_Type_Id = 70 AND Notification_Type_Name ='OJT_COMPLETE'

UPDATE Constants_Notification_Types 
SET Notification_Text = 'One or more learners in the {0} {term_journey_1} do not have reporting managers/mentors assigned for {term_ojt_n}. Assign mentors for the {term_ojt_n} from the {term_ojt_1} audience section.', 
    Notification_Description = 'Notification for {term_ojt_1} mentor allocation' 
WHERE Notification_Type_Id = 73 AND Notification_Type_Name ='OJT_MENTOR_ALLOCATION'

UPDATE Constants_Email_Types 
SET Email_Type_Description = 'Assign {term_ojt_1} Mentors for the learners in the {term_journey_1}',
    Email_Subject = 'Assign {{ojtTerminology}} Mentors for the learners in the {{journeyTerminology}}',
	Email_Placeholders = 'learnerName,joureyTerminology,journeyName,OJTList,ojtName,ojtTerminology,ojtsTerminology'
WHERE Email_Type_Id = 93

GO

---- End of Script 27

WITH cteAdmReport as
(
 SELECT * FROM Application_Settings
 CROSS APPLY OPENJSON(Setting_Value,'$.adminReportItems') r
 WHERE Setting_Id = 48
 AND JSON_VALUE(r.value, '$.name') = 'Supervised OJT Report'
)
 Update cteAdmReport SET 
 Setting_Value = JSON_MODIFY(Setting_Value , '$.adminReportItems[' + cteAdmReport.[key] + '].name', 'Skydive Report') where Setting_Id = 48
 GO

---- End of Script 28
