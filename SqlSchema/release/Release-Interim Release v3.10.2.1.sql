

CREATE OR ALTER PROCEDURE Evaluations_AddEvaluationResponseFromTypeFormResponse
	@entityId INT,
	@runEntityId INT,
	@userId INT,
	@evaluationType INT,
	@answerJSON NVARCHAR(MAX)
AS
BEGIN
DECLARE @evaluationId INT = (select Evaluation_Id from Evaluations where Evaluation_Entity_Id = @entityId and Evaluation_Type = @evaluationType)
DECLARE @evaluationRunId INT = (select Evaluation_Run_Id from Evaluation_Runs where Evaluation_Id = @evaluationId and (Evaluation_Run_Entity_Id = @runEntityId or Evaluation_Run_Entity_Id is null))

IF @evaluationId is not null and @evaluationRunId is not null
BEGIN
	DELETE FROM Evaluation_Responses where Evaluation_Id = @evaluationId and Evaluation_Run_Id = @evaluationRunId and Evaluator_User_Id = @userId;

	IF NOT EXISTS (select Evaluation_Audience_Id from Evaluation_Audiences where Evaluation_Id = @evaluationId and Evaluation_Run_Id = @evaluationRunId and Evaluator_User_Id = @userId)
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
		VALUES
		(
			@evaluationId,
			@evaluationRunId,
			@userId,
			@userId,
			1,
			0,
			GETUTCDATE()
		)
	END

	INSERT INTO Evaluation_Responses
	(
		Evaluation_Id,
		Evaluation_Run_Id,
		Evaluator_User_Id,
		Evaluatee_User_Id,
		Evaluation_Question_Id,
		External_Question_Id,
		Points,
		Yes_Or_No,
		Choice,
		Response_Text,
		Updated_On
	)
	select
	@evaluationId,
	@evaluationRunId,
	@userId,
	@userId,
	null,
	id,
	points,
	YesOrNo,
	choice,
	text,
	GETUTCDATE()
	FROM OPENJSON (@answerJSON)  
	WITH    
	(   
		id VARCHAR(200) '$.field.id',  
		type VARCHAR(100) '$.field.type',
		points INT '$.number',
		YesOrNo BIT '$.boolean',
		choice NVARCHAR(100) '$.choice.label',
		text NVARCHAR(MAX) '$.text'
	);

	UPDATE Evaluation_Responses SET Evaluation_Question_Id = 
	(
		select Evaluation_Question_Id from Evaluation_Questions 
		where Evaluation_Id = @evaluationId and External_Question_Id = Evaluation_Responses.External_Question_Id
	)
	where
	Evaluation_Id = @evaluationId and
	Evaluation_Run_Id = @evaluationRunId and
	Evaluator_User_Id = @userId
                            
	UPDATE Evaluation_Audiences SET Evaluation_Status = 1, Updated_On = GETUTCDATE()
	where Evaluator_User_Id = @userId and Evaluation_Run_Id = @evaluationRunId and Evaluation_Status = 0
	select @evaluationId as EvaluationId,@evaluationRunId as EvaluationRunId
END

END
GO
---- End of Script 1


CREATE OR ALTER TRIGGER [dbo].[TrgAfterInsertAndUpdate_User_Meta_Data] ON [dbo].[User_Meta_Data]
FOR INSERT,UPDATE  
AS  

DECLARE @userId INT;  
DECLARE @fieldId INT; 
DECLARE @fieldType NVARCHAR(5); 
DECLARE @fieldValue NVARCHAR(300); 
DECLARE @Query AS NVARCHAR(MAX);
--The [User_Meta_Data] Trigger is not be triggered for the insertion of new User. So added the context_info to avoid performance issue of triggering for all users.
DECLARE @cntx VARCHAR(14)
SET @cntx = CAST(CONTEXT_INFO() AS  VARCHAR(14))
IF  @cntx = 'ExcludeTrigger'
BEGIN 
 SET CONTEXT_INFO 0x0; 
 RETURN
END

DECLARE umd_trg_cursor CURSOR LOCAL FOR 
SELECT User_Id,INSERTED.Field_Id,Field_Type,Field_Value from Organisation_Meta_Data_Definitions inner join INSERTED  on Organisation_Meta_Data_Definitions.Field_ID = INSERTED.Field_Id

OPEN umd_trg_cursor  
FETCH NEXT FROM umd_trg_cursor INTO @userId,@fieldId,@fieldType,@fieldValue

WHILE @@FETCH_STATUS = 0  
BEGIN
	IF NOT EXISTS (select User_Id from UDF_Summary where User_Id = @userId)
	BEGIN
	
		SET @Query = 'INSERT INTO UDF_Summary(User_Id) values (' + cast(@userId as varchar(10)) + ')'
		EXEC(@Query)
	END

	IF @fieldValue <> ''
	BEGIN
		SET @Query = 'update UDF_Summary set Field_Value_' + cast(@fieldId as varchar(10)) + 
			  ' = N''' + REPLACE(@fieldValue,'''','''''') + ''' where User_Id = ' + cast(@userId as varchar(10)) 

		EXEC(@Query)

		IF @fieldType = 'List'
		BEGIN
			SET @Query = 'update UDF_Summary set List_Item_Value_' + cast(@fieldId as varchar(10)) + 
			' = (
					select NULLIF(User_Defined_Fields_List_Master.List_Item_Value,'''') from User_Defined_Fields_List_Master
					where Field_Id = ' + cast(@fieldId as varchar(10)) + 
					' and List_Item_Id = ' + @fieldValue + '
				) where User_Id = ' + cast(@userId as varchar(10)) 
	  
			EXEC(@Query)
		END
	END
	ELSE
	BEGIN
		SET @Query = 'update UDF_Summary set Field_Value_' + cast(@fieldId as varchar(10)) + 
			  ' = null where User_Id = ' + cast(@userId as varchar(10)) 

		EXEC(@Query)

		IF @fieldType = 'List'
		BEGIN
			SET @Query = 'update UDF_Summary set List_Item_Value_' + cast(@fieldId as varchar(10)) + 
			' = null where User_Id = ' + cast(@userId as varchar(10)) 
	  
			EXEC(@Query)
		END
	END

	FETCH NEXT FROM umd_trg_cursor INTO @userId,@fieldId,@fieldType,@fieldValue
END

CLOSE umd_trg_cursor  
DEALLOCATE umd_trg_cursor 

GO

ALTER TABLE [dbo].[User_Meta_Data] ENABLE TRIGGER [TrgAfterInsertAndUpdate_User_Meta_Data]
GO


---- End of Script 2


CREATE OR ALTER PROCEDURE Evaluations_GetEvaluationResponsesByUserForEntity
	@entityId INT,
	@runEntityId INT,
	@timezoneOffsetInMins INT,
    @userId INT = 0,
    @evaluationType INT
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
                         WHERE  Evaluation_Entity_Id = @entityId
                         AND Evaluation_Type = @evaluationType);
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
Evaluations.Evaluation_Id = ' + CAST (@evaluationId AS VARCHAR (50)) + ' 
AND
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
---- End of Script 3


CREATE OR ALTER PROCEDURE [dbo].[GetIltParticipantsAttendanceDetails]
(
    @batchId INT,
    @moduleId INT,
    @userId INT,
    @offset INT,
    @fetchCount INT,
    @orderBy NVARCHAR(100),
    @orderByType NVARCHAR(10),
    @isReport BIT = 0,
    @totalCount INT OUTPUT
)
AS
BEGIN

	DECLARE @Query NVARCHAR(MAX) 
	DECLARE @allowedUserIdsForAdminAccessCount INT 
	DECLARE @UdfSummaryColumnName AS NVARCHAR(MAX) = null
	DECLARE @isSessionAvailable BIT = 0
	DECLARE @isSurveyAvailable BIT = 0

    DECLARE @securitySettingId INT = 41
	DECLARE @systemConfig INT = 42
    DECLARE @preReadType INT = 1
    DECLARE @materialTrainingType INT = 2
    DECLARE @postReadType INT = 3
	DECLARE @moduleFeedbackType INT = 1
	DECLARE @buzzSpecificShareType INT = 6
	DECLARE @buzzPost INT = 1
	DECLARE @clientTimeZoneSetting INT =13
	DECLARE @fullDayHours INT = 8
	DECLARE @msteamD INT = 50004
	DECLARE @gameinar INT = 50002
	DECLARE @timeZone NVARCHAR(MAX)
	DECLARE @isStrictSchedule BIT
	DECLARE @ModuleAttributeColumns AS NVARCHAR(MAX) = NULL;
	DECLARE @TableAttributeColumns AS NVARCHAR(MAX) = NULL;

	--DROP TABLE IF EXISTS #iltParticipants,
	--					#allowedUserIds,
	--					#participantActivityCount, 
	--					#iltBuzzDetails,
	--					#iltParticipantLogs,
	--					#sessionParticipantDetails,
	--					#batchDetails,
	--					#liveSessionTimeSpent
	--					#tblModuleAttributes


	CREATE TABLE #iltParticipants
	(
		user_Id INT,
		batch_Id INT,
		module_Id INT,
		moduleName nvarchar(max),
		moduleDescription nvarchar(max),
		isSurveyTaken INT
	)

	CREATE TABLE #allowedUserIds
	(
		user_Id INT
	)

	CREATE TABLE #participantActivityCount
	(
		user_Id INT, 
		preModuleCompletionCount INT,
		materialCompletionCount INT,
		postModuleCompletionCount INT
	)

	create table #iltBuzzDetails
	(
		user_Id INT,
		batch_Id INT,
		buzzPostId INT
	)

	CREATE TABLE #iltParticipantLogs
	(
		user_Id INT,
		batch_Id INT,
		metaInfo NVARCHAR(MAX),
		participationLog NVARCHAR(MAX),
		session_start DATETIME,
		session_end DATETIME,
	)

	CREATE TABLE #sessionParticipantDetails
	(
		user_Id INT, 
		batch_Id INT,
		module_Id INT,
		session_Id INT,
		session_name NVARCHAR(MAX),
		session_start DATETIME,
		session_end DATETIME,
		participationLog NVARCHAR(MAX)
	)

	CREATE TABLE #batchDetails
	(
		batch_Id INT,
		batch_name NVARCHAR(MAX),
		batch_cost INT,
		batch_venue NVARCHAR(MAX),
		start_Date DATETIME,
		end_date DATETIME,
		batch_Instructor_Ids NVARCHAR(300)
	)

	CREATE TABLE #liveSessionTimeSpent
	(
		userId INT,
		liveSessionId INT,
		timeSpent INT
	)

	CREATE TABLE #tblModuleAttributes
	(
		Module_Id INT
	);

	DECLARE @ColumnEncrytpionEnabled AS BIT;
	SET @ColumnEncrytpionEnabled = (SELECT JSON_VALUE(Setting_Value, '$.piiDataEncyrpted')
										FROM   Application_Settings
										WHERE  Setting_Id = @securitySettingId);
    
    SET @timeZone  = (select Setting_Value from Application_Settings where Setting_Id = @clientTimeZoneSetting)
	SET @isStrictSchedule = (select JSON_VALUE(Setting_Value, '$.clientDefaults.isStrictSchedule') FROM Application_Settings WHERE setting_ID = @systemConfig)

	INSERT INTO #allowedUserIds
		SELECT User_Id FROM GetAllowedUserIdsForAdminAccess(@userId)

	SET @allowedUserIdsForAdminAccessCount = (SELECT TOP 1 1 FROM #allowedUserIds)

	SET @Query = N'INSERT INTO #iltParticipants
                    SELECT u.user_Id as userId,
						b.batchId, 
						ma.Module_Id,
						m.module_Name as moduleName,
						m.module_Description as moduleDescription,
						ISNULL(ea.evaluation_status, 0) as isSurveyTaken
						FROM module_Audiences ma 
						CROSS APPLY
						(
							SELECT 
								JSON_VALUE(Audience_Metadata, ''$.batchId'') AS batchId,
								JSON_VALUE(Audience_Metadata, ''$.participantMode'') as ParticipantMode
							UNION ALL
							SELECT
								batchId,
								participantMode
								FROM OPENJSON (Audience_Metadata, ''$.additionalBatches'') 
								WITH (
									batchId INT ''$.batchId'',
									participantMode  INT ''$.participantMode''
								)
						) AS b
						INNER JOIN USERS u on u.user_id = ma.user_id 
						INNER JOIN Modules m on m.module_Id =  '+cast(@moduleId as nvarchar(max)) +'
						INNER JOIN module_batches mb on mb.batch_Id = b.batchId and mb.module_ID = '+ cast(@moduleId as nvarchar(max)) 
						+ IIF(@allowedUserIdsForAdminAccessCount = 1, ' INNER JOIN #allowedUserIds au ON au.user_Id = u.user_Id', '') +'
						LEFT JOIN Evaluations e ON e.Evaluation_Entity_Id = ' + cast(@moduleId as nvarchar(max)) + ' and Evaluation_Type = 1
						LEFT JOIN Evaluation_Runs er ON er.evaluation_run_entity_Id = b.batchId and e.Evaluation_Id = er.Evaluation_Id
						LEFT JOIN Evaluation_Audiences ea ON ea.evaluation_Id = er.evaluation_Id AND ea.evaluation_run_Id = er.evaluation_run_Id AND ea.Evaluatee_User_Id = ma.user_Id
						WHERE ma.module_Id = ' + cast(@moduleId as nvarchar(max)) + '
						AND ISJSON(mb.Batch_metaData) = 1 
						AND CAST(ISNULL(JSON_VALUE(mb.Batch_metaData, ''$.isNominationBatch''), 0) AS BIT) = 0 
						AND b.participantMode = 1
						AND (b.batchId = ' + cast(@batchId as nvarchar(max)) + '
						OR ' + cast(@batchId as nvarchar(max)) + ' = 0)   
						ORDER BY '+ CAST(ISNULL(@orderBy, IIF(@ColumnEncrytpionEnabled = 1, 'u.updated_on', 'u.user_name ')) as nvarchar(100)) + ' ' +CAST(ISNULL(@orderByType, ' ASC ') as nvarchar(10)) + '
						OFFSET '+ CAST(ISNULL(@offset, 0) as nvarchar(10)) +' ROWS 
						FETCH NEXT '+ CAST(ISNULL(@fetchCount, '2000000000') as nvarchar(20))+' ROWS ONLY'
	EXEC(@Query)


	INSERT INTO #participantActivityCount
		select 
			a.user_Id, 
			SUM(preModuleCompletionCount) AS preModuleCompletionCount, 
			SUM(materialCompletionCount) AS materialCompletionCount, 
			SUM(postModuleCompletionCount) AS postModuleCompletionCount
		from 
		(
			select 
				iltp.user_Id, JSON_VALUE(mam.Mapping_Meta_Data, '$.groupId') as groupId, 
				ISNULL(IIF(Mapping_Type = 1, MAX(CAST(Is_Complete as int)), 0), 0) AS preModuleCompletionCount,
				ISNULL(IIF(Mapping_Type = 2, MAX(CAST(Is_Complete as int)), 0), 0) AS materialCompletionCount,
				ISNULL(IIF(Mapping_Type = 3, MAX(CAST(Is_Complete as int)), 0), 0) AS postModuleCompletionCount
			from 
			(
				SELECT DISTINCT 
					user_id, module_Id 
				FROM #iltParticipants
			) iltp
			LEFT JOIN module_activities_mapping mam ON mam.module_Id = iltp.module_Id
			LEFT JOIN Learner_Activity_Completion lac ON lac.user_id = iltp.user_Id AND mam.activity_Id =lac.activity_Id
			GROUP BY iltp.user_Id, JSON_VALUE(mam.Mapping_Meta_Data, '$.groupId'), mam.Mapping_Type
		) a
		group by a.user_ID
 
	INSERT INTO #iltBuzzDetails
	SELECT
    iltp.user_Id,
    iltp.batch_Id,
    bpa.buzzPost_Id
	FROM #iltParticipants iltp
	JOIN BuzzPosts bp ON iltp.batch_Id = TRY_CAST(JSON_VALUE(ISNULL(NULLIF(bp.BuzzPost_MetaData,''),'{}'),'$.batchId') AS INT)
	JOIN BuzzPost_Audience bpa ON iltp.user_Id = bpa.User_Id  AND bpa.buzzpost_Id = bp.buzzPost_Id
	WHERE
		bp.BuzzPost_Type = @buzzPost
		AND bp.BuzzPost_Share_Type = @buzzSpecificShareType
		AND ISNULL(bp.BuzzPost_MetaData, '') <> ''
		AND ISJSON(bp.BuzzPost_MetaData) = 1
        AND TRY_CAST(JSON_VALUE(ISNULL(NULLIF(bp.BuzzPost_MetaData,''),'{}'), '$.batchId') AS INT) IS NOT NULL

	INSERT INTO #iltParticipantLogs
		SELECT iltp.user_ID, iltp.batch_Id,
			(SELECT
				amd.enrollmentType,
				amd.participantMode,
				amd.batchId,
				amd.viewSource
					FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES
				) AS metaInfo,
			(SELECT 
				pl.batchId,
				pl.attendance,
				pl.comments,
				ISNULL(JSON_QUERY(sessionParticipationLog, '$'), '[]') as sessionParticipationLog,
				ISNULL(pl.isByQrCode, 0) as isByQrCode,
				pl.scannedOn
					FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES
				) AS participationLog,
				null, null
				FROM #iltParticipants iltp
				JOIN module_audiences ma ON iltp.user_Id = ma.user_Id AND iltp.module_Id = ma.module_Id
				OUTER APPLY (
					SELECT * FROM OPENJSON(ma.audience_metaData) WITH 
						(
							enrollmentType INT,
							participantMode INT, 
							batchId INT,
							viewSource NVARCHAR(MAX)
						)
						WHERE batchId = iltp.batch_Id
					UNION
					SELECT * FROM OPENJSON(JSON_QUERY(ma.audience_metaData, '$.additionalBatches')) WITH 
						(
							enrollmentType INT,
							participantMode INT, 
							batchId INT,
							viewSource NVARCHAR(MAX)
						)
						WHERE batchId = iltp.batch_Id
				) amd
				OUTER APPLY (
					SELECT * FROM OPENJSON(ma.participation_Log) WITH 
						(
							batchId INT,
							attendance INT,
							comments NVARCHAR(MAX),
							sessionParticipationLog NVARCHAR(MAX) AS JSON,
							isByQrCode BIT,
							scannedOn  NVARCHAR(MAX)
						)
						WHERE batchId = iltp.batch_Id
					UNION
					SELECT * FROM OPENJSON(JSON_Query(ma.participation_Log, '$.additionalParticipationLogs')) WITH 
						(
							batchId INT,
							attendance INT,
							comments NVARCHAR(MAX),
							sessionParticipationLog NVARCHAR(MAX) AS JSON,
							isByQrCode BIT,
							scannedOn  NVARCHAR(MAX)
						)
						WHERE batchId = iltp.batch_Id
				) pl

	IF @isReport = 0
	BEGIN

        IF @offset = 0
		BEGIN
			SET @Query = N'SET @totalCount = 
							(SELECT count(1)
										FROM module_Audiences ma 
										CROSS APPLY
										(
											SELECT 
												JSON_VALUE(Audience_Metadata, ''$.batchId'') AS batchId
											UNION ALL
											SELECT
												batchId
												FROM OPENJSON (Audience_Metadata, ''$.additionalBatches'') WITH (batchId INT ''$.batchId'')
										) AS b
										INNER JOIN USERS u on u.user_id = ma.user_id '
										+ IIF(@allowedUserIdsForAdminAccessCount = 1, ' INNER JOIN #allowedUserIds au ON au.user_Id = u.user_Id', '') +'
										WHERE ma.module_Id = ' + cast(@moduleId as nvarchar(max)) + '
										AND (b.batchId = ' + cast(@batchId as nvarchar(max)) + '
										OR ' + cast(@batchId as nvarchar(max)) + ' = 0))'
										
			EXEC sp_executesql @Query, N'@totalCount int out', @totalCount = @totalCount OUTPUT;

		END

        SET @Query = N'SELECT u.user_Name as userName,
            u.display_name as participantName,
            iltp.user_Id as participantId,
            u.User_Status as userStatus,
            iltp.module_Id as moduleId,
            iltp.batch_Id as batchId,
            ISNULL(pac.preModuleCompletionCount, 0) as preModuleCompletionCount,
            ISNULL(pac.materialCompletionCount, 0) as materialCompletionCount,
            ISNULL(pac.postModuleCompletionCount, 0) as postModuleCompletionCount,
            iltpl.metaInfo as metaInfo,
            iltpl.participationLog as participationLog,
            iltp.isSurveyTaken,
            ibd.buzzPostId
            FROM #iltParticipants iltp
			INNER JOIN Users u on u.user_Id = iltp.user_Id
            JOIN Module_Audiences ma ON ma.user_Id = iltp.user_Id and ma.module_Id = iltp.module_Id
            JOIN #iltParticipantLogs iltpl ON iltp.user_Id = iltpl.user_Id and iltpl.batch_Id = iltp.batch_Id
            LEFT JOIN #participantActivityCount pac ON pac.user_Id = iltp.user_ID
            LEFT JOIN #iltBuzzDetails ibd on ibd.user_Id = iltp.user_Id and ibd.batch_Id = iltp.batch_Id
            ORDER BY '+ CAST(ISNULL(@orderBy, IIF(@ColumnEncrytpionEnabled = 1, 'u.updated_on', 'u.user_name ')) as nvarchar(100)) + ' ' +CAST(ISNULL(@orderByType, ' ASC ') as nvarchar(10))
        
        EXEC(@Query)
	END
	ELSE
	BEGIN

		SELECT @UdfSummaryColumnName = ISNULL(@UdfSummaryColumnName + ', ','') 
				+ columnName
		FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' +  REPLACE(Field_Name,' ','_') + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames

		SELECT @ModuleAttributeColumns   =	COALESCE(@ModuleAttributeColumns + ', ','') + QUOTENAME(Attribute_Name)
												FROM
													(SELECT DISTINCT mad.Attribute_Name
													 FROM Module_Attribute_Definitions AS mad 
													 JOIN Module_Attribute_Values AS mav 
													 ON mad.Attribute_Id = mav.Attribute_Id
													 WHERE mav.Module_Id = @moduleId
													) AS mod_attributes
		IF @ModuleAttributeColumns <> '' AND @ModuleAttributeColumns IS NOT NULL
			BEGIN
				SELECT @TableAttributeColumns =	ISNULL(@TableAttributeColumns + ', ','') + columnName
												FROM 
												(SELECT DISTINCT QUOTENAME(Attribute_Name) + ' NVARCHAR(300)' AS columnName 
												FROM Module_Attribute_Definitions AS mad 
												JOIN Module_Attribute_Values AS mav ON mad.Attribute_Id = mav.Attribute_Id
												WHERE mav.Module_Id = @moduleId) AS columnNames
										
				SET @Query = 'ALTER TABLE #tblModuleAttributes ADD ' + @TableAttributeColumns
				EXEC(@Query)

				SET @Query = 'INSERT INTO #tblModuleAttributes
								SELECT *
								FROM 
									(
									SELECT 
									mav.Module_Id,
									mad.Attribute_Name,
									mav.Attribute_Value
									FROM 
									Module_Attribute_Definitions mad
									JOIN 
									Module_Attribute_Values mav on mav.Attribute_Id = mad.Attribute_Id
									WHERE 
									mav.Module_Id = ' + CAST(@moduleId AS VARCHAR(10)) + ' 
									) AS PivotData
							PIVOT(
								MIN(Attribute_Value)
								FOR Attribute_Name IN (' + @ModuleAttributeColumns + ')
							) AS PivotResult
							'
				EXEC(@Query)
			END

		INSERT INTO #sessionParticipantDetails
			SELECT 
			iltp.user_Id,
			iltp.batch_Id,
			iltp.module_Id,
			bs.module_sessionRecord_Id,
			bs.session_name,
			bs.session_start_date,
			bs.session_end_date,
			(SELECT 
					attendance,
					comments,
					scannedOn
					FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES
			) as participationLog
			FROM 
			#iltParticipants iltp
			JOIN Batch_Sessions bs on iltp.batch_Id = bs.batch_Id and iltp.module_Id = bs.module_Id
			JOIN #iltParticipantLogs iltpl on iltp.batch_Id = iltpl.batch_Id and iltp.user_ID = iltpl.user_Id
			OUTER APPLY(
				select * from OPENJSON(JSON_QUERY(iltpl.participationLog, '$.sessionParticipationLog')) with
				(
					sessionId int,
					attendance int,
					comments nvarchar(max),
					scannedOn  nvarchar(max)
				) s
				where s.sessionId = bs.Module_SessionRecord_Id or s.sessionId is null
			) a

		SET @isSessionAvailable = (select top 1 1 from #sessionParticipantDetails)
		SET @isSurveyAvailable = (SELECT top 1 1 from Evaluations where Evaluation_Entity_Id = @moduleId and Evaluation_Type = @moduleFeedbackType)
			
		IF @isSessionAvailable = 1
		BEGIN
			INSERT INTO #sessionParticipantDetails
			SELECT 
				user_Id,
				iltpl.batch_Id,
				@moduleId,
				0,null, null,null,
				participationLog
				FROM #iltParticipantLogs iltpl
				LEFT JOIN Batch_Sessions bs on iltpl.batch_Id = bs.batch_Id 
				WHERE @batchId = 0 
				AND bs.Module_SessionRecord_Id IS NULL
				AND (JSON_Query(iltpl.participationLog, '$.sessionParticipationLog') IS NULL OR JSON_Query(iltpl.participationLog, '$.sessionParticipationLog') = '[]')
		
		END

		INSERT INTO #batchDetails
			SELECT 
			mb.batch_Id,
			mb.batch_name,
			JSON_VALUE(mb.batch_metaData, '$.costperlearner') as cost,
			JSON_VALUE(mb.batch_metaData, '$.venue') as batch_venue,
			batch_start_date,
			batch_End_Date,
			'[' + STRING_AGG(u.User_Id, ',') + ']'
			FROM
			module_batches mb
			LEFT JOIN Module_Batch_Instructors mbi ON mbi.module_Id = mb.module_Id AND mbi.batch_Id = mb.batch_Id
			LEFT JOIN Users u on u.user_Id = mbi.Instructor_User_Id
			WHERE mb.module_ID = @moduleId
			GROUP BY mb.batch_Id, mb.batch_name, JSON_VALUE(mb.batch_metaData, '$.costperlearner'), JSON_VALUE(mb.batch_metaData, '$.venue'), batch_start_date, batch_End_Date
	

		

		IF @isSessionAvailable = 1 AND (select CAST(JSON_VALUE(Setting_Value, '$.clientDefaults.enableHybridClassroom') AS BIT)  FROM application_settings WHERE setting_Id  = 42) = 1
		BEGIN
			INSERT INTO #liveSessionTimeSpent
				SELECT User_Id AS userId,
					Entity_Id As liveSessionId,
					IIF((Live_Session_Provider_Type = @msteamD AND @isStrictSchedule = 1) OR Live_Session_Provider_Type = @gameinar, 
						CAST(CAST(JSON_VALUE(a.Audience_Metadata, '$.sessionAttendedDuration') AS FLOAT)AS INT), 
						SUM(duration)) 
						AS timeSpent
					FROM
					(
						SELECT DISTINCT 
							lsema.User_Id, 
							lsema.Entity_Id,
							pl.startTime, 
							pl.endTime, 
							pl.duration,
							lsema.Audience_Metadata,
							lsem.Live_Session_Provider_Type
							FROM Live_Session_To_Entity_Module_Audiences lsema 
							JOIN Live_Session_To_Entity_Mappings lsem ON lsem.Entity_Id = lsema.Entity_ID
							JOIN #iltParticipants iltp ON iltp.user_Id = lsema.user_ID 
							JOIN Batch_Sessions bs ON bs.Module_SessionRecord_Id = lsem.Entity_Id AND iltp.batch_Id = bs.batch_Id
							OUTER APPLY OPENJSON(JSON_QUERY(Audience_Metadata, '$.patricipationLogs'))
							WITH (
								startTime nvarchar(max) '$.startTime',
								endTime nvarchar(max) '$.endTime',
								duration INT
							) pl
							WHERE lsem.Entity_Type = 1 
							AND ISJSON(Audience_Metadata) = 1
					) a
				GROUP BY  a.User_Id, a.Entity_Id, a.Audience_Metadata, a.Live_Session_Provider_Type
		END

		DECLARE @preModuleCount INT = (SELECT COUNT(DISTINCT JSON_VALUE(mapping_meta_data, '$.groupId')) FROM module_activities_mapping WHERE module_Id = @moduleId AND mapping_type = @preReadType)
		DECLARE @materialCount INT = (SELECT COUNT(DISTINCT JSON_VALUE(mapping_meta_data, '$.groupId')) FROM module_activities_mapping WHERE module_Id = @moduleId AND mapping_type = @materialTrainingType)
		DECLARE @postModuleCount INT = (SELECT COUNT(DISTINCT JSON_VALUE(mapping_meta_data, '$.groupId')) FROM module_activities_mapping WHERE module_Id = @moduleId AND mapping_type = @postReadType)
	
	
		SET @Query = N'SELECT 
			u.user_Name AS [User ID],
			u.display_name AS [Name],
			iltp.moduleName AS [Classroom Module Name],
			iltp.moduleDescription AS [Classroom Module Description],
			CASE WHEN u.User_Status = 1 THEN ''Active'' 
				WHEN u.User_Status = 2 THEN ''Inactive'' 
				WHEN u.User_Status = 3 THEN ''Locked'' 
				WHEN u.User_Status = 4 THEN ''Guest'' 
				ELSE ''Active'' 
			END AS [User Status], '
			+ IIF(@isSessionAvailable = 1,
				'iltpl.session_name as [Session Name], 
				 iltpl.session_start as [Session Start Date],
				 iltpl.session_end as [Session End Date], ',
				'')+
			'CASE WHEN lst.timeSpent is not null 
					THEN cast(lst.timeSpent as nvarchar(10))
				WHEN JSON_VALUE(iltpl.participationLog,''$.attendance'') = 0 AND ' + cast(ISNULL(@isSessionAvailable, 0) as nvarchar(10)) + ' = 1
					THEN cast(dbo.GetCumulativeTimeSpentForClassroom(iltp.module_Id, iltp.batch_Id, iltp.user_Id,''' + @timeZone+''', ' +CAST(@fullDayHours as nvarchar(10))+',iltpl.session_start, iltpl.session_end,1,1) as nvarchar(10))
				WHEN JSON_VALUE(iltpl.participationLog,''$.attendance'') = 0
					THEN cast(dbo.GetCumulativeTimeSpentForClassroom(iltp.module_Id, iltp.batch_Id, iltp.user_Id,''' + @timeZone+''', ' +CAST(@fullDayHours as nvarchar(10))+',bd.start_Date, bd.end_date,1,1) as nvarchar(10))
				ELSE ''-'' END AS [Time Spent (mins)],
			CASE WHEN JSON_VALUE(iltpl.participationLog,''$.attendance'') = 0 THEN ''Present'' 
				WHEN JSON_VALUE(iltpl.participationLog,''$.attendance'') = 1 THEN ''Absent'' 
				ELSE ''Unmarked'' 
			END AS [Attendance],
			JSON_VALUE(iltpl.participationLog,''$.comments'') AS [Comments],
			JSON_VALUE(iltpl.participationLog,''$.scannedOn'') AS [QR Code Scanned On],'
			+IIF(@preModuleCount > 0, 'CASE WHEN pac.preModuleCompletionCount = 0 THEN ''Not completed'' WHEN pac.preModuleCompletionCount = '+cast(@preModuleCount as nvarchar(10))+' THEN ''Completed'' ELSE ''In Progress'' END AS [Pre-Read], ', '')+
			+IIF(@materialCount > 0, 'CASE WHEN pac.materialCompletionCount = 0 THEN ''Not completed'' WHEN pac.materialCompletionCount = '+cast(@materialCount as nvarchar(10))+' THEN ''Completed'' ELSE ''In Progress'' END AS [Training Material], ', '')+
			+IIF(@postModuleCount > 0, 'CASE WHEN pac.postModuleCompletionCount = 0 THEN ''Not completed'' WHEN pac.postModuleCompletionCount = '+cast(@postModuleCount as nvarchar(10))+' THEN ''Completed'' ELSE ''In Progress'' END AS [Post-Read], ', '')+
			+IIF(@isSurveyAvailable = 1, 'CASE WHEN iltp.isSurveyTaken > 0 THEN ''Completed'' ELSE ''Not completed'' END AS [Survey], ', '')+ 
			'CONCAT(
                bd.batch_name,
                CASE
                  WHEN bd.batch_venue <> '''' AND bd.batch_venue IS NOT NULL THEN '' - '' + bd.batch_venue
                ELSE ''''
                END
             ) AS [Batch Name],
             bd.batch_cost AS [Batch Cost],
             bd.start_Date AS [Start Date],
             bd.end_date AS [End Date],
             bd.batch_Id AS [Batch Id],
             '''' AS [Batch Instructors],
             '''' AS [Batch Instructor Ids],
			' + @UdfSummaryColumnName + '
			' + IIF((@ModuleAttributeColumns <> '' AND @ModuleAttributeColumns IS NOT NULL AND @isReport = 1), ',' + @ModuleAttributeColumns,'') + '
			FROM 
			#iltParticipants iltp
			JOIN Users u on u.user_Id = iltp.user_Id
			JOIN Module_Audiences ma ON ma.user_Id = iltp.user_Id AND ma.module_Id = iltp.module_Id '
			+ IIF(@isSessionAvailable = 1, 
				' LEFT JOIN #sessionParticipantDetails ', 
				' LEFT JOIN #iltParticipantLogs ') 
			+' iltpl ON iltp.user_Id = iltpl.user_Id AND iltpl.batch_Id = iltp.batch_Id 
			LEFT JOIN #liveSessionTimeSpent lst ON lst.liveSessionId = '+IIF(@isSessionAvailable = 1, 'iltpl.session_Id' , '0') +' AND lst.userId = iltpl.user_Id 
			JOIN #batchDetails bd ON bd.batch_ID = iltp.batch_Id 
			LEFT JOIN #participantActivityCount pac ON pac.user_Id = iltp.user_ID

			LEFT JOIN UDF_Summary us ON iltp.User_Id = us.User_Id
			' + IIF((@ModuleAttributeColumns <> '' AND @ModuleAttributeColumns IS NOT NULL AND @isReport = 1), 'LEFT JOIN #tblModuleAttributes ON ma.Module_Id = #tblModuleAttributes.Module_Id','') + '
			ORDER BY bd.batch_name asc, '+ IIF(@ColumnEncrytpionEnabled = 1, 'u.updated_on', 'u.user_name') + ' ASC'

			EXEC(@Query)
	END
END
GO
---- End of Script 4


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
    DECLARE @quizQuestionsCount AS NVARCHAR (MAX);
	SET @quizQuestionsCount = (SELECT top 1 JSON_VALUE(Quiz_MetaData, '$.questionCount') FROM quizzes q join #tblQuizIds tq 
                            on tq.quizId = q.quiz_Id
                            WHERE Quiz_MetaData <> '' AND ISJSON(ISNULL(Quiz_MetaData,'{}')) = 1)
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
                     ON mb.Module_Id = mam.Module_ID AND TRY_CAST(JSON_VALUE(ISNULL(NULLIF(Batch_MetaData,''''),''{}''),''$.isNominationBatch'') AS BIT) = 0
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
                     ON mb.Module_Id = mam.Module_ID AND TRY_CAST(JSON_VALUE(ISNULL(NULLIF(Batch_MetaData,''''),''{}''),''$.isNominationBatch'') AS BIT) = 0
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
		

--'IIF(qp.Timespent is NULL,(qsv.QuestionCount * 120000),qp.Timespent)' add for handling null value in Quiz_Participants timeSpent 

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
		IIF(qp.Timespent is NULL,(qsv.QuestionCount * 120000),qp.Timespent) as timeSpent, 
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
        '+IIF(@quizQuestionsCount is null ,'qsv.QuestionCount',@quizQuestionsCount)+' as totalQuestionCount,
        JSON_VALUE(mam.Mapping_Meta_Data,''$.contentLanguage'') as contentLanguage,
		CASE WHEN qsv.AttemptNumber = 0
        THEN
        (
        select top 1 Number from 
        Numbers_View
        left join Quiz_Participants_Past_Attempts on Number = Quiz_Participants_Past_Attempts.Attempt_Number and quiz_id = #tblQuizIds.quizId  and Participant_User_Id = us.user_id 
        where Attempt_Number is null 
        order by Number
        ) ELSE
        qsv.AttemptNumber
        END as attemptCount,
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
        --JOIN #tblAllowedUserIds on qsv.UserId = #tblAllowedUserIds.userId
        ' + IIF (ISNULL(@isIltQuizActivity, 0) = 0, '', 'join #tblIltBatchDetails ilt on ilt.UserId = qsv.UserId') + '
        left join UDF_Summary on us.User_Id = UDF_Summary.User_Id
        left join Users as u on qp.Identity_Updated_By = u.User_Id and qp.Identity_Updated_By IS NOT NULL
        where qp.Participant_Status = 2 

        order by ' + IIF (1 = @ColumnEncrytpionEnabled, ' completionDate', ' tblUsers.user_name') + ',attemptCount
        ';
    EXECUTE (@Query);
END

GO
---- End of Script 5


CREATE OR ALTER TRIGGER [dbo].[TrgAfterDelete_Leaderboard_Log] ON [dbo].[Leaderboard_Log]
FOR DELETE
AS  

DECLARE @userId INT;  
DECLARE @eventDate DATETIME;
DECLARE @pointsEarned DECIMAL(18,2);
DECLARE @skillId INT;

DECLARE leaderboard_log_trg_cursor CURSOR LOCAL FOR select User_Id,Points_Earned,Event_Date,Skill_Id from DELETED

OPEN leaderboard_log_trg_cursor  
FETCH NEXT FROM leaderboard_log_trg_cursor INTO @userId,@pointsEarned,@eventDate,@skillId

--- logic to convert eventDate from utc date into local time zone
DECLARE @timezoneOffset bigint
DECLARE @TimezoneName varchar(max) =  (select Setting_Value from Application_Settings where Setting_Id = 13)

IF NOT EXISTS (SELECT 1 FROM SYS.time_zone_info WHERE name = @TimezoneName)
 SET @timezoneOffset = Datediff( MINUTE, GETUTCDATE() , GETUTCDATE() )
ELSE 
 SET @timezoneOffset = Datediff( MINUTE, GETUTCDATE() at time zone @TimezoneName, GETUTCDATE() )


SET @eventDate =  SWITCHOFFSET(@eventDate, @timezoneOffset)
---

WHILE @@FETCH_STATUS = 0  
BEGIN

	UPDATE Leaderboard_Monthly_Summary set Points_Earned = ISNULL(Points_Earned,0.0) - ISNULL(@pointsEarned,0.0),Updated_On = GETUTCDATE(),
	Skill_Aggregates = 
	(
		case 
		when @skillId is not null then
		(
			case when Skill_Aggregates is null then
				null
			when exists
			(
				select 
				skillId
				from
				OPENJSON(Skill_Aggregates)
				WITH
				(
					skillId int '$.skillId',
					pointsEarned DECIMAL(18,2) '$.pointsEarned'
				)
				where skillId = @skillId
			) then
			(
				select 
				skillId,
				case when skillId = @skillId then ISNULL(pointsEarned,0.0) - ISNULL(@pointsEarned,0.0) else ISNULL(pointsEarned,0.0) end as pointsEarned
				from
				OPENJSON(Skill_Aggregates)
				WITH
				(
					skillId int '$.skillId',
					pointsEarned DECIMAL(18,2) '$.pointsEarned'
				)
				FOR JSON PATH
			)
			else
				Skill_Aggregates
			end
		)
		else
			Skill_Aggregates
		end
	)
	
	WHERE User_Id = @userId AND YEAR =  DATEPART(YEAR, @eventDate) AND MONTH = DATEPART(MONTH, @eventDate) 
		
	FETCH NEXT FROM leaderboard_log_trg_cursor INTO @userId,@pointsEarned,@eventDate,@skillId
END

CLOSE leaderboard_log_trg_cursor  
DEALLOCATE leaderboard_log_trg_cursor 

GO


---- End of Script 6


CREATE OR ALTER  TRIGGER [dbo].[TrgAfterInsert_Leaderboard_Log] ON [dbo].[Leaderboard_Log]
FOR INSERT
AS  

DECLARE @userId INT;  
DECLARE @eventDate DATETIME;
DECLARE @pointsEarned DECIMAL(18,2);
DECLARE @skillId INT;

DECLARE leaderboard_log_trg_cursor CURSOR LOCAL FOR select User_Id,Points_Earned,Event_Date,Skill_Id from INSERTED

OPEN leaderboard_log_trg_cursor  
FETCH NEXT FROM leaderboard_log_trg_cursor INTO @userId,@pointsEarned,@eventDate,@skillId

--- logic to convert eventDate from utc date into local time zone
DECLARE @timezoneOffset bigint
DECLARE @TimezoneName varchar(max) =  (select Setting_Value from Application_Settings where Setting_Id = 13)

IF NOT EXISTS (SELECT 1 FROM SYS.time_zone_info WHERE name = @TimezoneName)
 SET @timezoneOffset = Datediff( MINUTE, GETUTCDATE() , GETUTCDATE() )
ELSE 
 SET @timezoneOffset = Datediff( MINUTE, GETUTCDATE() at time zone @TimezoneName, GETUTCDATE() )


SET @eventDate =  SWITCHOFFSET(@eventDate, @timezoneOffset)
---

WHILE @@FETCH_STATUS = 0  
BEGIN

	DECLARE @skillAggregatesJson VARCHAR(MAX)
	IF NOT EXISTS (select User_Id from Leaderboard_Monthly_Summary where User_Id = @userId AND YEAR =  DATEPART(YEAR, @eventDate) AND MONTH = DATEPART(MONTH, @eventDate))
	BEGIN
		IF @skillId is not null
		BEGIN
			SET @skillAggregatesJson = (select @skillId as skillId,ISNULL(@pointsEarned,0.0) as pointsEarned FOR JSON PATH)
		END
		INSERT INTO Leaderboard_Monthly_Summary(User_Id,Year,Month,Points_Earned,Skill_Aggregates,Updated_On) values (@userId,DATEPART(YEAR, @eventDate),DATEPART(MONTH, @eventDate),ISNULL(@pointsEarned,0.0),@skillAggregatesJson,GETUTCDATE())
	END
	ELSE
	BEGIN
		UPDATE Leaderboard_Monthly_Summary set Points_Earned = ISNULL(Points_Earned,0.0) + ISNULL(@pointsEarned,0.0),Updated_On = GETUTCDATE(),
		Skill_Aggregates = 
		(
			case 
			when @skillId is not null then
			(
				case when Skill_Aggregates is null then
				(
					(select @skillId as skillId,ISNULL(@pointsEarned,0.0) as pointsEarned FOR JSON PATH)
				)
				when exists
				(
					select 
					skillId
					from
					OPENJSON(Skill_Aggregates)
					WITH
					(
						skillId int '$.skillId',
						pointsEarned DECIMAL(18,2) '$.pointsEarned'
					)
					where skillId = @skillId
				) then
				(
					select 
					skillId,
					case when skillId = @skillId then ISNULL(pointsEarned,0.0) + ISNULL(@pointsEarned,0.0) else ISNULL(pointsEarned,0.0) end as pointsEarned
					from
					OPENJSON(Skill_Aggregates)
					WITH
					(
						skillId int '$.skillId',
						pointsEarned DECIMAL(18,2) '$.pointsEarned'
					)
					FOR JSON PATH
				)
				else
					JSON_MODIFY(Skill_Aggregates,'append $', JSON_QUERY((select @skillId as skillId,ISNULL(@pointsEarned,0.0) as pointsEarned FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)))
				end
			)
			else
				Skill_Aggregates
			end
		)

		WHERE User_Id = @userId AND YEAR =  DATEPART(YEAR, @eventDate) AND MONTH = DATEPART(MONTH, @eventDate) 
	END
		
	FETCH NEXT FROM leaderboard_log_trg_cursor INTO @userId,@pointsEarned,@eventDate,@skillId
END

CLOSE leaderboard_log_trg_cursor  
DEALLOCATE leaderboard_log_trg_cursor 

GO


---- End of Script 7


CREATE OR ALTER  TRIGGER [dbo].[TrgAfterUpdate_Leaderboard_Log] ON [dbo].[Leaderboard_Log]
FOR UPDATE
AS  

DECLARE @userId INT;  
DECLARE @eventIdentifier NVARCHAR(400);
DECLARE @eventDate DATETIME;
DECLARE @pointsEarned DECIMAL(18,2);
DECLARE @eventEntityId INT;
DECLARE @deletedPointsEarned DECIMAL(18,2);
DECLARE @skillId INT;

DECLARE leaderboard_log_trg_cursor CURSOR LOCAL FOR select User_Id,Event_Identifier,Event_Date,Points_Earned,Event_Entity_Id,Skill_Id from INSERTED

OPEN leaderboard_log_trg_cursor  
FETCH NEXT FROM leaderboard_log_trg_cursor INTO @userId,@eventIdentifier,@eventDate,@pointsEarned,@eventEntityId,@skillId

--- logic to convert eventDate from utc date into local time zone
DECLARE @timezoneOffset bigint
DECLARE @TimezoneName varchar(max) =  (select Setting_Value from Application_Settings where Setting_Id = 13)

IF NOT EXISTS (SELECT 1 FROM SYS.time_zone_info WHERE name = @TimezoneName)
 SET @timezoneOffset = Datediff( MINUTE, GETUTCDATE() , GETUTCDATE() )
ELSE 
 SET @timezoneOffset = Datediff( MINUTE, GETUTCDATE() at time zone @TimezoneName, GETUTCDATE() )


SET @eventDate =  SWITCHOFFSET(@eventDate, @timezoneOffset)
---

WHILE @@FETCH_STATUS = 0  
BEGIN
	
	DECLARE @skillAggregatesJson VARCHAR(MAX)
	IF NOT EXISTS (select User_Id from Leaderboard_Monthly_Summary where User_Id = @userId AND YEAR =  DATEPART(YEAR, @eventDate) AND MONTH = DATEPART(MONTH, @eventDate))
	BEGIN
		IF @skillId is not null
		BEGIN
			SET @skillAggregatesJson = (select @skillId as skillId,ISNULL(@pointsEarned,0.0) as pointsEarned FOR JSON PATH)
		END
		INSERT INTO Leaderboard_Monthly_Summary(User_Id,Year,Month,Points_Earned,Skill_Aggregates,Updated_On) values (@userId,DATEPART(YEAR, @eventDate),DATEPART(MONTH, @eventDate),ISNULL(@pointsEarned,0.0),@skillAggregatesJson,GETUTCDATE())
	END
	ELSE
	BEGIN
		SET @deletedPointsEarned =  (select Points_Earned from Deleted where User_Id = @userId and Event_Identifier = @eventIdentifier and Event_Date = @eventDate and Event_Entity_Id = @eventEntityId)
		UPDATE Leaderboard_Monthly_Summary set Points_Earned = ISNULL(Points_Earned,0.0) + (ISNULL(@pointsEarned,0.0) - ISNULL(@deletedPointsEarned,0.0)),Updated_On = GETUTCDATE(),
		Skill_Aggregates = 
		(
			case 
			when @skillId is not null then
			(
				case when Skill_Aggregates is null then
				(
					(select @skillId as skillId,ISNULL(@pointsEarned,0.0) as pointsEarned FOR JSON PATH)
				)
				when exists
				(
					select 
					skillId
					from
					OPENJSON(Skill_Aggregates)
					WITH
					(
						skillId int '$.skillId',
						pointsEarned DECIMAL(18,2) '$.pointsEarned'
					)
					where skillId = @skillId
				) then
				(
					select 
					skillId,
					case when skillId = @skillId then ISNULL(pointsEarned,0.0) + (ISNULL(@pointsEarned,0.0) - ISNULL(@deletedPointsEarned,0.0)) else ISNULL(pointsEarned,0.0) end as pointsEarned
					from
					OPENJSON(Skill_Aggregates)
					WITH
					(
						skillId int '$.skillId',
						pointsEarned DECIMAL(18,2) '$.pointsEarned'
					)
					FOR JSON PATH
				)
				else
					JSON_MODIFY(Skill_Aggregates,'append $', JSON_QUERY((select @skillId as skillId,ISNULL(@pointsEarned,0.0) as pointsEarned FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)))
				end
			)
			else
				Skill_Aggregates
			end
		)
		
		WHERE User_Id = @userId AND YEAR =  DATEPART(YEAR, @eventDate) AND MONTH = DATEPART(MONTH, @eventDate) 
	END
		
	FETCH NEXT FROM leaderboard_log_trg_cursor INTO @userId,@eventIdentifier,@eventDate,@pointsEarned,@eventEntityId,@skillId
END

CLOSE leaderboard_log_trg_cursor  
DEALLOCATE leaderboard_log_trg_cursor 

GO

---- End of Script 8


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
    DECLARE @allowedDuration INT = NULL;
    DECLARE @quizQuestionsCount AS NVARCHAR (MAX);
	SET @quizQuestionsCount = (SELECT top 1 JSON_VALUE(Quiz_MetaData, '$.questionCount') FROM quizzes q join #tblQuizIds tq 
                            on tq.quizId = q.quiz_Id
                            WHERE Quiz_MetaData <> '' AND ISJSON(ISNULL(Quiz_MetaData,'{}')) = 1)
    SET @ColumnEncrytpionEnabled = (SELECT JSON_VALUE(Setting_Value, '$.piiDataEncyrpted')
                                    FROM   Application_Settings
                                    WHERE  Setting_Id = 41);
    DECLARE @totalCountQuery AS NVARCHAR (MAX);
    DECLARE @isIltQuizActivity AS INT;

    SET @allowedDuration = (SELECT  top 1 JSON_VALUE(Quiz_Metadata, '$.allowedDuration') * 60 * 1000 FROM quizzes q 
                            join #tblQuizIds tq 
                            on tq.quizId = q.quiz_Id
                            WHERE ISJSON(Quiz_Metadata) = 1 
                            and Quiz_Metadata is not null
                            and JSON_VALUE(Quiz_Metadata, '$.allowedDuration') > 0)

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
                     AND TRY_CAST(JSON_VALUE(ISNULL(NULLIF(mb.Batch_MetaData,''''),''{}''),''$.isNominationBatch'') AS BIT) = 0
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
                     AND TRY_CAST(JSON_VALUE(ISNULL(NULLIF(mb.Batch_MetaData,''''),''{}''),''$.isNominationBatch'') AS BIT) = 0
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
                )' + @FilterQuery 
    EXECUTE (@Query);
--'IIF(qp.Timespent is NULL,(qsv.QuestionCount * 120000),qp.Timespent)' add for handling null value in Quiz_Participants timeSpent 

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
                '+IIF(@allowedDuration is null, 'ISNULL(qp.Timespent, qsv.QuestionCount * 120000)', 'IIF('+cast(@allowedDuration as varchar(100))  +' < ISNULL(qp.Timespent, qsv.QuestionCount * 120000), '+ cast(@allowedDuration as varchar(100)) +', ISNULL(qp.Timespent, qsv.QuestionCount * 120000))') +' as timeSpent,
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
                '+IIF(@quizQuestionsCount is null ,'qsv.QuestionCount',@quizQuestionsCount)+' as totalQuestionCount,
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
where qp.Participant_Status = 2 ' + @IdentityResultRange + @AssessmentResultRange + +' ORDER BY ' + IIF (1 = @ColumnEncrytpionEnabled, ' qp.Quiz_ID', ' users.Display_Name')
 + CASE WHEN @isPaginated = 1 THEN  ' OFFSET ' + CAST (@offSet AS VARCHAR (20)) + ' ROWS FETCH NEXT ' + CAST (@rowCount AS VARCHAR (20)) + ' ROWS ONLY ' ELSE '' END + ''; 
EXECUTE (@Query);
END
GO
---- End of Script 9


-- -- BEGIN TRANSACTION; 
-- DECLARE @timezoneOffset bigint
-- DECLARE @TimezoneName varchar(max) =  (select Setting_Value from Application_Settings where Setting_Id = 13)

-- IF NOT EXISTS (SELECT * FROM SYS.time_zone_info WHERE name = @TimezoneName)
--  SET @timezoneOffset = Datediff( MINUTE, GETUTCDATE() , GETUTCDATE() )
-- ELSE 
--  SET @timezoneOffset = Datediff( MINUTE, GETUTCDATE() at time zone @TimezoneName, GETUTCDATE() )


-- -- Updating Leaderboard_Monthly_Summary table with the latest leaderboard log values based on local time zone
-- UPDATE Leaderboard_Monthly_Summary SET
-- Points_Earned = 
-- (
-- 	select 
-- 	SUM(Points_Earned) 
-- 	from 
-- 	Leaderboard_Log 
-- 	where
-- 	DATEPART(YEAR, SWITCHOFFSET(Event_Date, @timezoneOffset)) = Year
-- 	and DATEPART(MONTH, SWITCHOFFSET(Event_Date, @timezoneOffset)) = Month
-- 	and User_Id = Leaderboard_Monthly_Summary.User_Id
-- ),
-- Skill_Aggregates = 
-- (
-- 	select 
-- 	Skill_Id as skillId,
-- 	SUM(Points_Earned) as pointsEarned
-- 	from 
-- 	Leaderboard_Log 
-- 	where
-- 	DATEPART(YEAR, SWITCHOFFSET(Event_Date, @timezoneOffset)) = Year
-- 	and DATEPART(MONTH, SWITCHOFFSET(Event_Date, @timezoneOffset)) = Month
-- 	and User_Id = Leaderboard_Monthly_Summary.User_Id
-- 	and Skill_Id is not null
-- 	group by Skill_Id
-- 	FOR JSON PATH
-- )
-- -- we can add condition as well like this
-- -- where User_Id = 139300

-- -- ROLLBACK TRANSACTION; 
-- GO
---- End of Script 10

-- update  modules set Module_Metadata= JSON_MODIFY(Module_Metadata,'$.isReopened',CAST(0 as bit)) where Module_State = 4 and CAST (JSON_VALUE(Module_Metadata,'$.isReopened') as bit) = 1

---- End of Script 11

----Execute Script 10 and 11 separately
