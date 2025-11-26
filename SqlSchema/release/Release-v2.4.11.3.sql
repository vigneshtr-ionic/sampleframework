

/****** Object:  StoredProcedure [dbo].[GetModuleAssesmentDetailsForUser]    Script Date: 1/30/2020 2:42:45 PM ******/
DROP PROCEDURE [dbo].[GetModuleAssesmentDetailsForUser]
GO
/****** Object:  StoredProcedure [dbo].[GetModuleAssesmentDetailsForUser]    Script Date: 1/30/2020 2:42:45 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER OFF
GO


CREATE   PROCEDURE [dbo].[GetModuleAssesmentDetailsForUser]
	@userId INT
AS
BEGIN

select 
Module_Id as ModuleId,
(
	SELECT 
	Activities.Activity_Id as ActivityId,
	Activity_Name as ActivityName,
	CASE 
		WHEN Activity_Type_Id = 3 AND ISJSON(ISNULL(Activity_Meta_Information,'{}')) = 1 
			AND CAST(JSON_VALUE(Activity_Meta_Information, '$.canHideResults') AS BIT) = 1
			THEN -1
		ELSE UserScorePercentage 
	END AS UserScorePercentage,
	CASE 
		WHEN Activity_Type_Id = 3 AND ISJSON(ISNULL(Activity_Meta_Information,'{}')) = 1 
			AND CAST(JSON_VALUE(Activity_Meta_Information, '$.canHideResults') AS BIT) = 1
			THEN 'N/A'
		WHEN Activity_Type_Id = 2 AND Result = 'Fail'
			THEN 'Pending evaluation'
		ELSE Result 
	END AS Result
	FROM Module_Audiences
	INNER JOIN Module_Activities_Mapping ON Module_Audiences.Module_ID = Module_Activities_Mapping.Module_ID
	INNER JOIN Activities ON Module_Activities_Mapping.Activity_Id = Activities.Activity_Id
	LEFT JOIN ActivityScores_View  ON Module_Activities_Mapping.Activity_ID = ActivityScores_View.activityId AND Module_Audiences.User_ID = ActivityScores_View.UserId
	WHERE Module_Audiences.Module_Id = Modules.Module_Id
	and Module_Audiences.User_Id = @userId
	and ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like '%thetrainingarcade.com%'))
	FOR JSON PATH, INCLUDE_NULL_VALUES 
) as AssesmentDetailsJson
from 
Modules where Module_Id in
(
	select DISTINCT Module_Id from Module_Audiences where User_Id = @userId
)

END


GO
---- End of Script 1


/****** Object:  StoredProcedure [dbo].[GetBatchListWithCounts]    Script Date: 10/31/2022 11:45:56 AM ******/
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
	@sessionName NVARCHAR (1000)=NULL
AS
BEGIN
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
				IIF (@filteredUserId > 0, '(mau.User_Id = ' + CAST (@filteredUserId AS NVARCHAR (10)) + ')  AND ', '') + 
				IIF (@status IS NOT NULL AND @status <> '', ' batchStatus IN ( ' + CAST (@status AS NVARCHAR (10)) + ')  AND ', '') + 
				IIF (@startDate IS NOT NULL AND @startDate <> '', ' batchStartDate >=''' + CAST (@startDate AS VARCHAR (100)) + ''' AND ', '') + 
				IIF (@endDate IS NOT NULL AND @endDate <> '', ' batchEndDate <=''' + CAST (@endDate AS VARCHAR (100)) + '''  AND ', '') + 
				IIF (@sessionName IS NOT NULL AND @sessionName <> '', ' bs.session_Name = ''' + @sessionName + '''  AND ', '') + 
				IIF (@authorNameEncrypted IS NOT NULL AND @authorNameEncrypted <> '', ' bau.[Display_Name] = ''' + @authorNameEncrypted + '''  AND ', '');
		END
		ELSE
		BEGIN
		SET @batchFilterQuery = 
				IIF (@batchName IS NOT NULL  AND @batchName <> '', ' batchName LIKE ''%' + @batchName + '%'' AND ', '') + 
				IIF (@userName IS NOT NULL  AND @userName <> '', '((mau.User_Name LIKE ''%' + @userName + '%'' OR mau.First_Name LIKE ''%' + @userName + '%'' OR mau.Last_Name LIKE ''%' + @userName + '%'') OR (bau.User_Name LIKE ''%' + @userName + '%'' OR bau.First_Name LIKE ''%' + @userName + '%'' OR miu.Last_Name LIKE ''%' + @userName + '%'' OR miu.Last_Name LIKE ''%' + @userName + '%'') OR (miu.User_Name LIKE ''%' + @userName + '%'' OR miu.First_Name LIKE ''%' + @userName + '%'' OR miu.Last_Name LIKE ''%' + @userName + '%''))  AND ', '') + 
				IIF (@email IS NOT NULL  AND @email <> '', ' (mau.Email LIKE ''%' + @email + '%'' OR bau.Email LIKE ''%' + @email + '%'' OR miu.Email LIKE ''%' + @email + '%'')  AND ', '') + 
				IIF (@status IS NOT NULL AND @status <> '', ' batchStatus IN (' + CAST (@status AS NVARCHAR (10)) + ')  AND ', '') + 
				IIF (@startDate IS NOT NULL  AND @startDate <> '', ' batchStartDate >=''' + CAST (@startDate AS VARCHAR (100)) + ''' AND ', '') + 
				IIF (@endDate IS NOT NULL AND @endDate <> '', ' batchEndDate <=''' + CAST (@endDate AS VARCHAR (100)) + '''  AND ', '') + 
				IIF (@sessionName IS NOT NULL AND @sessionName <> '', ' bs.session_Name LIKE ''%' + @sessionName + '%''  AND ', '') + 
				IIF (@authorName IS NOT NULL AND @authorName <> '', 'bau.User_Name LIKE ''%'+ @authorName +'%'' OR bau.First_Name LIKE ''%' + @authorName + '%'' OR bau.Last_Name LIKE ''%' + @authorName + '%'' OR bau.[Display_Name] LIKE ''%' + @authorName + '%''  AND ', '');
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
    WHERE  [module].Module_Id = @moduleId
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
    SELECT COUNT([batch].[Batch_Id])
    FROM   Module_Batches AS [batch]
    WHERE  Module_Id = @moduleId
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
				WHERE  Module_ID = @moduleId

				UNION ALL

				SELECT Instructor_User_Id,Batch_Id from Module_Batch_Instructors WHERE Module_Id = @moduleId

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
    WHERE  Module_Id = @moduleId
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


    DECLARE @Query AS NVARCHAR (MAX) = NULL;
    SET @Query = 'INSERT INTO #tblFilteredBatches
    SELECT distinct mb.* from #moduleBatches mb
	INNER JOIN Users bau On bau.User_Id =  mb.batchAuthorId
	' + ISNULL(@requiredJoinsQuery, '') + ' ' + ISNULL(@batchFilterQuery, '') + '
	ORDER BY ' + @orderBy + ' ' + @orderByType + '
	OFFSET ' + CAST (@offset AS NVARCHAR (100)) + ' ROWS FETCH NEXT ' + CAST (@limit AS NVARCHAR (100)) + ' ROWS ONLY';
    EXECUTE (@Query);


    SELECT #tblFilteredBatches.*,
           Users.Display_Name AS batchAuthorName
    FROM   #tblFilteredBatches
           INNER JOIN
           USERS
           ON Users.User_Id = batchAuthorId;
    SELECT Batch_id AS batchId,
           Module_Id AS moduleId,
           Module_SessionRecord_Id AS moduleSessionRecordId,
           Session_Start_Date AS sessionStartDate,
           Session_End_Date AS sessionEndDate,
           Session_Name AS sessionName,
           Session_metadata AS iltBatchSessionMeta
    FROM   Batch_Sessions
           INNER JOIN
           #tblFilteredBatches AS mb
           ON mb.batchId = Batch_id;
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
																																																				SELECT participantMode, batchId																																													FROM   OPENJSON (Audience_Metadata, '$.additionalBatches') WITH (participantMode INT '$.participantMode', batchId INT '$.batchId')) AS audMeta
           INNER JOIN
           #tblFilteredBatches AS moduleBatch
           ON audMeta.batchId = moduleBatch.batchId
    WHERE  module_audiences.Module_ID = @moduleId
           AND audMeta.batchId = participation.batchId;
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
			AND (0 = ALL (SELECT attendance
                                                                                                                                                                                                  FROM   OPENJSON (JSON_VALUE(ISNULL(NULLIF (ma.Participation_log, ''), '{}'), '$.sessionParticipationLog')) WITH (attendance INT '$.attendance'))) THEN 'present' ELSE 'absent' END AS Attendance_status,
           mb.Batch_Status AS batchStatus
    INTO   #classroomModuleUsers
    FROM   #moduleAudiencesParticipationLogDetail AS ma
           LEFT OUTER JOIN
           Module_Batches AS mb
           ON CAST (JSON_VALUE(ISNULL(NULLIF (ma.Participation_Log, ''), '{}'), '$.batchId') AS INT) = mb.batch_id
           LEFT OUTER JOIN
           Module_Nomination_Invitees AS nmi
           ON nmi.Batch_Id = mb.Batch_Id
              AND nmi.User_Id = ma.User_Id
              AND nmi.User_Status = 1
    WHERE  ma.Module_ID = @moduleId
           AND nmi.User_Id IS NULL;
    SELECT *
    FROM   #classroomModuleUsers;
    SELECT invite.*
    FROM   Module_Nomination_Invitees AS invite
           INNER JOIN
           #tblFilteredBatches AS mb
           ON mb.batchId = invite.batch_id
           LEFT OUTER JOIN
           #classroomModuleUsers AS clUsers
           ON invite.Module_Id = clUsers.Module_Id
              AND invite.Batch_Id = clUsers.Batch_Id
              AND invite.User_Id = clUsers.User_Id
    WHERE  invite.Module_ID = @moduleId;
END
GO
---
---<<< End of Script 3 >>>---


---- End of Script 2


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
	@batchIds nvarchar(max)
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
	'+IIF(@isBatchFilter = 1, 'INNER JOIN #tblfilterBatches on mb.Batch_Id = #tblfilterBatches.batchId','')+'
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
	'+IIF(@isBatchFilter = 1, 'INNER JOIN #tblfilterBatches on mb.Batch_Id = #tblfilterBatches.batchId','')+'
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
	batchSessionsJson,
	batchAttachmentsJson from #batchesList INNER JOIN Users ON #batchesList.batchAuthorId = Users.User_Id
EXEC(@audiencesQuery);

END
GO
---- End of Script 3


CREATE OR ALTER TRIGGER TrgAfterDelete_Evaluation_Responses ON Evaluation_Responses
FOR DELETE
AS  

DECLARE @evaluationId INT;
DECLARE @evaluationRunId INT;
DECLARE @evaluatorUserId INT;
DECLARE @evaluationQuestionId INT;
DECLARE @externalQuestionId NVARCHAR(100);
DECLARE @points INT;
DECLARE @yesOrNo INT;
DECLARE @choice NVARCHAR(MAX);

DECLARE evaluation_responses_delete_trg_cursor CURSOR LOCAL FOR 
SELECT 
	DELETED.Evaluation_Id, DELETED.Evaluation_Run_Id, DELETED.Evaluator_User_Id, 
	DELETED.Evaluation_Question_Id, DELETED.External_Question_Id, DELETED.Points,
	DELETED.Yes_Or_No, DELETED.Choice 
FROM DELETED
JOIN Evaluations E ON E.Evaluation_Id = DELETED.Evaluation_Id
WHERE
	-- restricting OJT checkpoints here to support partial save
	E.Evaluation_Type not in (3,5)

OPEN evaluation_responses_delete_trg_cursor  
FETCH NEXT FROM evaluation_responses_delete_trg_cursor INTO @evaluationId,@evaluationRunId,@evaluatorUserId,@evaluationQuestionId,@externalQuestionId,@points,@yesOrNo,@choice

WHILE @@FETCH_STATUS = 0  
BEGIN
	DECLARE @count INT
	DECLARE @sum DECIMAL
	DECLARE @questionType INT = null

	select @questionType = Evaluation_Question_Type  from Evaluation_Questions 
	where 
	Evaluation_Id  = @evaluationId 
	and (Evaluation_Question_Id = @evaluationQuestionId or @evaluationQuestionId is null)
	and (External_Question_Id = @externalQuestionId or @externalQuestionId is null)


	-- Update Count Aggregate
	UPDATE Evaluation_Aggregations set @count = ISNULL(Aggregation_Value,0) - 1,Aggregation_Value = ISNULL(Aggregation_Value,0) - 1 
	where 
	Evaluation_Id  = @evaluationId 
	and (Evaluation_Run_Id = @evaluationRunId or Evaluation_Run_Id is null)
	and (Evaluation_Question_Id = @evaluationQuestionId or @evaluationQuestionId is null)
	and (External_Question_Id = @externalQuestionId or @externalQuestionId is null)
	and Aggregation_Type = 1
	and ISNULL(Aggregation_Value,0) <> 0

	-- Update SUM Aggregate
	UPDATE Evaluation_Aggregations set @sum =  ISNULL(Aggregation_Value,0) - ISNULL(@points,0),Aggregation_Value = ISNULL(Aggregation_Value,0) - ISNULL(@points,0) 
	where 
	Evaluation_Id  = @evaluationId 
	and (Evaluation_Run_Id = @evaluationRunId or Evaluation_Run_Id is null)
	and (Evaluation_Question_Id = @evaluationQuestionId or @evaluationQuestionId is null)
	and (External_Question_Id = @externalQuestionId or @externalQuestionId is null)
	and Aggregation_Type = 2
	and ISNULL(Aggregation_Value,0) <> 0

	--Update AVG Aggregate
	UPDATE Evaluation_Aggregations set Aggregation_Value = case when @count <> 0 then  @sum/@count else 0 end
	where 
	Evaluation_Id  = @evaluationId 
	and (Evaluation_Run_Id = @evaluationRunId or Evaluation_Run_Id is null)
	and (Evaluation_Question_Id = @evaluationQuestionId or @evaluationQuestionId is null)
	and (External_Question_Id = @externalQuestionId or @externalQuestionId is null)
	and Aggregation_Type = 3
	and ISNULL(Aggregation_Value,0) <> 0

	
	-- Updating Choices for COUNT
	IF @questionType = 1
	BEGIN
		UPDATE Evaluation_Aggregations set Choices = 
		(
			select label,
			case 
			when label = CAST(@points as varchar(5)) and aggregateValue > 0 then aggregateValue - 1 
			else aggregateValue 
			end as aggregateValue 
			from OPENJSON(Choices)
			WITH
			(
				label NVARCHAR(200) '$.label',
				aggregateValue DECIMAL '$.aggregateValue'
			)
			FOR JSON PATH
		)
		where 
		Evaluation_Id  = @evaluationId 
		and (Evaluation_Run_Id = @evaluationRunId or Evaluation_Run_Id is null)
		and (Evaluation_Question_Id = @evaluationQuestionId or @evaluationQuestionId is null)
		and (External_Question_Id = @externalQuestionId or @externalQuestionId is null)
		and Aggregation_Type in (1,3)
	END
	ELSE IF @questionType = 2
	BEGIN
		UPDATE Evaluation_Aggregations set Choices = 
		(
			select label,
			case 
			when label = 'yes' and @yesOrNo = 1 and aggregateValue > 0 then aggregateValue - 1 
			when label = 'no' and @yesOrNo = 0 and aggregateValue > 0 then aggregateValue - 1 
			else aggregateValue 
			end as aggregateValue 
			from OPENJSON(Choices)
			WITH
			(
				label NVARCHAR(200) '$.label',
				aggregateValue DECIMAL '$.aggregateValue'
			)
			FOR JSON PATH
		)
		where 
		Evaluation_Id  = @evaluationId 
		and (Evaluation_Run_Id = @evaluationRunId or Evaluation_Run_Id is null)
		and (Evaluation_Question_Id = @evaluationQuestionId or @evaluationQuestionId is null)
		and (External_Question_Id = @externalQuestionId or @externalQuestionId is null)
		and Aggregation_Type in (1,3)
	END
	ELSE IF @questionType = 3
	BEGIN
		UPDATE Evaluation_Aggregations set Choices = 
		(
			select label,
			case 
			when 
				(
					label = @choice 
					or
					(
						ISJSON(@choice) = 1
						and 
						exists
						(
							select 
							[value]
							from
							OPENJSON(@choice)
							where [value] = label
						)
					)
				)
				and aggregateValue > 0 
			then aggregateValue - 1 
			else aggregateValue 
			end as aggregateValue 
			from OPENJSON(Choices)
			WITH
			(
				label NVARCHAR(200) '$.label',
				aggregateValue DECIMAL '$.aggregateValue'
			)
			FOR JSON PATH
		)
		where 
		Evaluation_Id  = @evaluationId 
		and (Evaluation_Run_Id = @evaluationRunId or Evaluation_Run_Id is null)
		and (Evaluation_Question_Id = @evaluationQuestionId or @evaluationQuestionId is null)
		and (External_Question_Id = @externalQuestionId or @externalQuestionId is null)
		and Aggregation_Type in (1,3)
	END

	FETCH NEXT FROM evaluation_responses_delete_trg_cursor INTO @evaluationId,@evaluationRunId,@evaluatorUserId,@evaluationQuestionId,@externalQuestionId,@points,@yesOrNo,@choice
END

CLOSE evaluation_responses_delete_trg_cursor  
DEALLOCATE evaluation_responses_delete_trg_cursor 

GO
---- End of Script 4


CREATE OR ALTER TRIGGER [dbo].[TrgAfterInsert_Evaluation_Responses] ON [dbo].[Evaluation_Responses]
FOR INSERT
AS  

DECLARE @evaluationId INT;
DECLARE @evaluationRunId INT;
DECLARE @evaluatorUserId INT;
DECLARE @evaluationQuestionId INT;
DECLARE @externalQuestionId NVARCHAR(100);
DECLARE @points INT;
DECLARE @yesOrNo BIT;
DECLARE @choice NVARCHAR(MAX);

DECLARE evaluation_responses_insert_trg_cursor CURSOR LOCAL FOR 
SELECT 
	INSERTED.Evaluation_Id, INSERTED.Evaluation_Run_Id, INSERTED.Evaluator_User_Id, 
	INSERTED.Evaluation_Question_Id, INSERTED.External_Question_Id, INSERTED.Points,
	INSERTED.Yes_Or_No, INSERTED.Choice 
FROM INSERTED
JOIN Evaluations E ON E.Evaluation_Id = INSERTED.Evaluation_Id
WHERE
 -- restricting OJT checkpoints here to support partial save
	E.Evaluation_Type not in (3,5) 

OPEN evaluation_responses_insert_trg_cursor  
FETCH NEXT FROM evaluation_responses_insert_trg_cursor INTO @evaluationId,@evaluationRunId,@evaluatorUserId,@evaluationQuestionId,@externalQuestionId,@points,@yesOrNo,@choice

WHILE @@FETCH_STATUS = 0  
BEGIN
	DECLARE @count INT = null
	DECLARE @sum DECIMAL = null
	DECLARE @choices NVARCHAR(MAX) = null
	DECLARE @questionType INT = null

	select @questionType = Evaluation_Question_Type  from Evaluation_Questions 
		where 
		Evaluation_Id  = @evaluationId 
		and (Evaluation_Question_Id = @evaluationQuestionId or @evaluationQuestionId is null)
		and (External_Question_Id = @externalQuestionId or @externalQuestionId is null)


	-- Count Aggregation for NULL
	IF @questionType != 1 or (@questionType = 1 and @points is not null)
	Begin
		UPDATE Evaluation_Aggregations set @count = ISNULL(Aggregation_Value,0) + 1,Aggregation_Value = ISNULL(Aggregation_Value,0) + 1 
		where 
		Evaluation_Id  = @evaluationId 
		and Evaluation_Run_Id is null
		and (Evaluation_Question_Id = @evaluationQuestionId or @evaluationQuestionId is null)
		and (External_Question_Id = @externalQuestionId or @externalQuestionId is null)
		and Aggregation_Type = 1

		-- SUM Aggregation  for NULL
		UPDATE Evaluation_Aggregations set @sum =  ISNULL(Aggregation_Value,0) + ISNULL(@points,0),Aggregation_Value = ISNULL(Aggregation_Value,0) + ISNULL(@points,0) 
		where 
		Evaluation_Id  = @evaluationId 
		and Evaluation_Run_Id is null
		and (Evaluation_Question_Id = @evaluationQuestionId or @evaluationQuestionId is null)
		and (External_Question_Id = @externalQuestionId or @externalQuestionId is null)
		and Aggregation_Type = 2

		-- AVG Aggregation for NULL
		UPDATE Evaluation_Aggregations set Aggregation_Value = case when @count <> 0 then  @sum/@count else 0 end 
		where 
		Evaluation_Id  = @evaluationId 
		and Evaluation_Run_Id is null
		and (Evaluation_Question_Id = @evaluationQuestionId or @evaluationQuestionId is null)
		and (External_Question_Id = @externalQuestionId or @externalQuestionId is null)
		and Aggregation_Type = 3
	End

		IF @evaluationRunId IS NOT NULL
		BEGIN 
			-- Count Aggregation
			IF @questionType != 1 or (@questionType = 1 and @points is not null)
			Begin
				UPDATE Evaluation_Aggregations set @count = ISNULL(Aggregation_Value,0) + 1,Aggregation_Value = ISNULL(Aggregation_Value,0) + 1 
				where
				Evaluation_Id  = @evaluationId 
				and Evaluation_Run_Id = @evaluationRunId
				and (Evaluation_Question_Id = @evaluationQuestionId or @evaluationQuestionId is null)
				and (External_Question_Id = @externalQuestionId or @externalQuestionId is null)
				and Aggregation_Type = 1		

				-- SUM Aggregation
				UPDATE Evaluation_Aggregations set @sum =  ISNULL(Aggregation_Value,0) + ISNULL(@points,0),Aggregation_Value = ISNULL(Aggregation_Value,0) + ISNULL(@points,0) 
				where 
				Evaluation_Id  = @evaluationId 
				and Evaluation_Run_Id = @evaluationRunId
				and (Evaluation_Question_Id = @evaluationQuestionId or @evaluationQuestionId is null)
				and (External_Question_Id = @externalQuestionId or @externalQuestionId is null)
				and Aggregation_Type = 2

				-- AVG Aggregation
				UPDATE Evaluation_Aggregations set Aggregation_Value = case when @count <> 0 then  @sum/@count else 0 end 
				where 
				Evaluation_Id  = @evaluationId 
				and Evaluation_Run_Id = @evaluationRunId
				and (Evaluation_Question_Id = @evaluationQuestionId or @evaluationQuestionId is null)
				and (External_Question_Id = @externalQuestionId or @externalQuestionId is null)
				and Aggregation_Type = 3
			End
		END

		-- Updating Choices for COUNT
		IF @questionType = 1
		BEGIN
			UPDATE Evaluation_Aggregations set Choices = 
			(
				select label,
				case 
				when label = cast(@points as varchar(5)) then aggregateValue + 1 
				else aggregateValue 
				end as aggregateValue 
				from OPENJSON(Choices)
				WITH
				(
					label NVARCHAR(200) '$.label',
					aggregateValue DECIMAL '$.aggregateValue'
				)
				FOR JSON PATH
			)
			where 
			Evaluation_Id  = @evaluationId 
			and (Evaluation_Run_Id = @evaluationRunId or Evaluation_Run_Id is null)
			and (Evaluation_Question_Id = @evaluationQuestionId or @evaluationQuestionId is null)
			and (External_Question_Id = @externalQuestionId or @externalQuestionId is null)
			and Aggregation_Type in (1,3)
		END
		ELSE IF @questionType = 2
		BEGIN
			UPDATE Evaluation_Aggregations set Choices = 
			(
				select label,
				case 
				when label = 'yes' and @yesOrNo = 1 then aggregateValue + 1 
				when label = 'no' and @yesOrNo = 0 then aggregateValue + 1 
				else aggregateValue 
				end as aggregateValue 
				from OPENJSON(Choices)
				WITH
				(
					label NVARCHAR(200) '$.label',
					aggregateValue DECIMAL '$.aggregateValue'
				)
				FOR JSON PATH
			)
			where 
			Evaluation_Id  = @evaluationId 
			and (Evaluation_Run_Id = @evaluationRunId or Evaluation_Run_Id is null)
			and (Evaluation_Question_Id = @evaluationQuestionId or @evaluationQuestionId is null)
			and (External_Question_Id = @externalQuestionId or @externalQuestionId is null)
			and Aggregation_Type in (1,3)
		END
		ELSE IF @questionType = 3
		BEGIN
			UPDATE Evaluation_Aggregations set Choices = 
			(
				select label,
				case 
				when 
					label = @choice 
					or
					(
						ISJSON(@choice) = 1
						and 
						exists
						(
							select 
							[value]
							from
							OPENJSON(@choice)
							where [value] = label
						)
					)
				then aggregateValue + 1 
				else aggregateValue 
				end as aggregateValue 
				from OPENJSON(Choices)
				WITH
				(
					label NVARCHAR(200) '$.label',
					aggregateValue DECIMAL '$.aggregateValue'
				)
				FOR JSON PATH
			)
			where 
			Evaluation_Id  = @evaluationId 
			and (Evaluation_Run_Id = @evaluationRunId or Evaluation_Run_Id is null)
			and (Evaluation_Question_Id = @evaluationQuestionId or @evaluationQuestionId is null)
			and (External_Question_Id = @externalQuestionId or @externalQuestionId is null)
			and Aggregation_Type in (1,3)
		END

	FETCH NEXT FROM evaluation_responses_insert_trg_cursor INTO @evaluationId,@evaluationRunId,@evaluatorUserId,@evaluationQuestionId,@externalQuestionId,@points,@yesOrNo,@choice
END

CLOSE evaluation_responses_insert_trg_cursor  
DEALLOCATE evaluation_responses_insert_trg_cursor 
GO
---- End of Script 5


CREATE OR ALTER TRIGGER [dbo].[TrgAfterUpdated_Evaluation_Audience_Completion] ON [dbo].[Evaluation_Audiences]
FOR UPDATE
AS  
IF UPDATE(Evaluation_Status) 
BEGIN
	DECLARE @evaluationId INT;
	DECLARE @evaluationRunId INT;
	DECLARE @evaluatorUserId INT;
	DECLARE @evaluationQuestionId INT;
	DECLARE @externalQuestionId NVARCHAR(100);
	DECLARE @points INT;
	DECLARE @yesOrNo BIT;
	DECLARE @choice NVARCHAR(MAX);

	DECLARE evaluation_responses_cursor CURSOR LOCAL FOR 
	SELECT 
		ER.Evaluation_Id, ER.Evaluation_Run_Id, ER.Evaluator_User_Id, 
		ER.Evaluation_Question_Id, ER.External_Question_Id, ER.Points,
		ER.Yes_Or_No, ER.Choice 
	FROM INSERTED EA
	JOIN DELETED DEA ON EA.Evaluation_Audience_Id = DEA.Evaluation_Audience_Id
	JOIN Evaluations E 
		ON E.Evaluation_Id = EA.Evaluation_Id
	JOIN Evaluation_Responses ER 
		ON ER.Evaluation_Id = EA.Evaluation_Id 
		AND ER.Evaluation_Run_Id = EA.Evaluation_Run_Id 
		AND ER.Evaluator_User_Id = EA.Evaluator_User_Id 
	WHERE
	-- including OJT type also to support partial save	  
		E.Evaluation_Type IN (3,5)
		AND EA.Evaluation_Status  = 
								CASE
									WHEN E.Evaluation_Type = 5 THEN  7 
									ELSE 1 
								END
		AND DEA.Evaluation_Status <> 
								CASE 
									WHEN E.Evaluation_Type = 5 THEN  7 
									ELSE 1 
								END

	OPEN evaluation_responses_cursor  
	FETCH NEXT FROM evaluation_responses_cursor INTO @evaluationId,@evaluationRunId,@evaluatorUserId,@evaluationQuestionId,@externalQuestionId,@points,@yesOrNo,@choice

	WHILE @@FETCH_STATUS = 0  
	BEGIN
		DECLARE @count INT = null
		DECLARE @sum DECIMAL = null
		DECLARE @choices NVARCHAR(MAX) = null
		DECLARE @questionType INT = null

		select @questionType = Evaluation_Question_Type  from Evaluation_Questions 
			where 
			Evaluation_Id  = @evaluationId 
			and (Evaluation_Question_Id = @evaluationQuestionId or @evaluationQuestionId is null)
			and (External_Question_Id = @externalQuestionId or @externalQuestionId is null)


		-- Count Aggregation for NULL
		UPDATE Evaluation_Aggregations set @count = ISNULL(Aggregation_Value,0) + 1,Aggregation_Value = ISNULL(Aggregation_Value,0) + 1 
		where 
		Evaluation_Id  = @evaluationId 
		and Evaluation_Run_Id is null
		and (Evaluation_Question_Id = @evaluationQuestionId or @evaluationQuestionId is null)
		and (External_Question_Id = @externalQuestionId or @externalQuestionId is null)
		and Aggregation_Type = 1

		-- SUM Aggregation  for NULL
		UPDATE Evaluation_Aggregations set @sum =  ISNULL(Aggregation_Value,0) + ISNULL(@points,0),Aggregation_Value = ISNULL(Aggregation_Value,0) + ISNULL(@points,0) 
		where 
		Evaluation_Id  = @evaluationId 
		and Evaluation_Run_Id is null
		and (Evaluation_Question_Id = @evaluationQuestionId or @evaluationQuestionId is null)
		and (External_Question_Id = @externalQuestionId or @externalQuestionId is null)
		and Aggregation_Type = 2

		-- AVG Aggregation for NULL
		UPDATE Evaluation_Aggregations set Aggregation_Value = case when @count <> 0 then  @sum/@count else 0 end 
		where 
		Evaluation_Id  = @evaluationId 
		and Evaluation_Run_Id is null
		and (Evaluation_Question_Id = @evaluationQuestionId or @evaluationQuestionId is null)
		and (External_Question_Id = @externalQuestionId or @externalQuestionId is null)
		and Aggregation_Type = 3
	
		IF @evaluationRunId IS NOT NULL
		BEGIN 
			-- Count Aggregation
			UPDATE Evaluation_Aggregations set @count = ISNULL(Aggregation_Value,0) + 1,Aggregation_Value = ISNULL(Aggregation_Value,0) + 1 
			where
			Evaluation_Id  = @evaluationId 
			and Evaluation_Run_Id = @evaluationRunId
			and (Evaluation_Question_Id = @evaluationQuestionId or @evaluationQuestionId is null)
			and (External_Question_Id = @externalQuestionId or @externalQuestionId is null)
			and Aggregation_Type = 1		

			-- SUM Aggregation
			UPDATE Evaluation_Aggregations set @sum =  ISNULL(Aggregation_Value,0) + ISNULL(@points,0),Aggregation_Value = ISNULL(Aggregation_Value,0) + ISNULL(@points,0) 
			where 
			Evaluation_Id  = @evaluationId 
			and Evaluation_Run_Id = @evaluationRunId
			and (Evaluation_Question_Id = @evaluationQuestionId or @evaluationQuestionId is null)
			and (External_Question_Id = @externalQuestionId or @externalQuestionId is null)
			and Aggregation_Type = 2

			-- AVG Aggregation
			UPDATE Evaluation_Aggregations set Aggregation_Value = case when @count <> 0 then  @sum/@count else 0 end 
			where 
			Evaluation_Id  = @evaluationId 
			and Evaluation_Run_Id = @evaluationRunId
			and (Evaluation_Question_Id = @evaluationQuestionId or @evaluationQuestionId is null)
			and (External_Question_Id = @externalQuestionId or @externalQuestionId is null)
			and Aggregation_Type = 3
		
		END

		-- Updating Choices for COUNT
		IF @questionType = 1
		BEGIN
			UPDATE Evaluation_Aggregations set Choices = 
			(
				select label,
				case 
				when label = cast(@points as varchar(5)) then aggregateValue + 1 
				else aggregateValue 
				end as aggregateValue 
				from OPENJSON(Choices)
				WITH
				(
					label NVARCHAR(200) '$.label',
					aggregateValue DECIMAL '$.aggregateValue'
				)
				FOR JSON PATH
			)
			where 
			Evaluation_Id  = @evaluationId 
			and (Evaluation_Run_Id = @evaluationRunId or Evaluation_Run_Id is null)
			and (Evaluation_Question_Id = @evaluationQuestionId or @evaluationQuestionId is null)
			and (External_Question_Id = @externalQuestionId or @externalQuestionId is null)
			and Aggregation_Type in (1,3)
		END
		ELSE IF @questionType = 2
		BEGIN
			UPDATE Evaluation_Aggregations set Choices = 
			(
				select label,
				case 
				when label = 'yes' and @yesOrNo = 1 then aggregateValue + 1 
				when label = 'no' and @yesOrNo = 0 then aggregateValue + 1 
				else aggregateValue 
				end as aggregateValue 
				from OPENJSON(Choices)
				WITH
				(
					label NVARCHAR(200) '$.label',
					aggregateValue DECIMAL '$.aggregateValue'
				)
				FOR JSON PATH
			)
			where 
			Evaluation_Id  = @evaluationId 
			and (Evaluation_Run_Id = @evaluationRunId or Evaluation_Run_Id is null)
			and (Evaluation_Question_Id = @evaluationQuestionId or @evaluationQuestionId is null)
			and (External_Question_Id = @externalQuestionId or @externalQuestionId is null)
			and Aggregation_Type in (1,3)
		END
		ELSE IF @questionType = 3
		BEGIN
			UPDATE Evaluation_Aggregations set Choices = 
			(
				select label,
				case 
				when 
					label = @choice 
					or
					(
						ISJSON(@choice) = 1
						and 
						exists
						(
							select 
							[value]
							from
							OPENJSON(@choice)
							where [value] = label
						)
					)
				then aggregateValue + 1 
				else aggregateValue 
				end as aggregateValue 
				from OPENJSON(Choices)
				WITH
				(
					label NVARCHAR(200) '$.label',
					aggregateValue DECIMAL '$.aggregateValue'
				)
				FOR JSON PATH
			)
			where 
			Evaluation_Id  = @evaluationId 
			and (Evaluation_Run_Id = @evaluationRunId or Evaluation_Run_Id is null)
			and (Evaluation_Question_Id = @evaluationQuestionId or @evaluationQuestionId is null)
			and (External_Question_Id = @externalQuestionId or @externalQuestionId is null)
			and Aggregation_Type in (1,3)
		END

		FETCH NEXT FROM evaluation_responses_cursor INTO @evaluationId,@evaluationRunId,@evaluatorUserId,@evaluationQuestionId,@externalQuestionId,@points,@yesOrNo,@choice
	END

	CLOSE evaluation_responses_cursor  
	DEALLOCATE evaluation_responses_cursor 
END
GO
---- End of Script 6


IF (NOT EXISTS (SELECT * 
                 FROM INFORMATION_SCHEMA.TABLES 
                 WHERE TABLE_SCHEMA = 'dbo' 
                 AND  TABLE_NAME = 'User_Skill_Progress'))
BEGIN

		CREATE TABLE [dbo].[User_Skill_Progress] (
			[Id] [uniqueidentifier] NOT NULL,
			[Skill_Id] INT NOT NULL,
			[User_Id] INT NOT NULL,
			[Proficiency_Level] INT,
			[Completed_Learning_Minutes] INT,
			[Target_Learning_Minutes] INT,
			[Created_On] [datetime] NOT NULL,
			[Updated_On] [datetime] NOT NULL,
			[Version] [int] NULL
		) ON [PRIMARY] 	

		ALTER TABLE [dbo].[User_Skill_Progress] ADD  CONSTRAINT [PK_User_Skill_Progress] PRIMARY KEY CLUSTERED 
		(
			[Id] ASC
		)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ONLINE = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
		
		ALTER TABLE [dbo].[User_Skill_Progress] ADD  CONSTRAINT [DF_User_Skill_Progress_Created_On]  DEFAULT (getutcdate()) FOR [Created_On]
		
		ALTER TABLE [dbo].[User_Skill_Progress] ADD  CONSTRAINT [DF_User_Skill_Progress_Updated_On]  DEFAULT (getutcdate()) FOR [Updated_On]
		
		ALTER TABLE [dbo].[User_Skill_Progress]  WITH CHECK ADD  CONSTRAINT [FK_User_Skill_Progress_Skills] FOREIGN KEY([Skill_ID])
		REFERENCES [dbo].[Skills] ([Skill_ID])
		
		ALTER TABLE [dbo].[User_Skill_Progress] CHECK CONSTRAINT [FK_User_Skill_Progress_Skills]
		
		ALTER TABLE [dbo].[User_Skill_Progress]  WITH CHECK ADD  CONSTRAINT [FK_User_Skill_Progress_Users] FOREIGN KEY([User_Id])
		REFERENCES [dbo].[Users] ([User_Id])
		
		ALTER TABLE [dbo].[User_Skill_Progress] CHECK CONSTRAINT [FK_User_Skill_Progress_Users]

		ALTER TABLE [dbo].[User_Skill_Progress] ADD CONSTRAINT [UC_Skill_User_Proficiency] UNIQUE ([Skill_Id],[User_Id],[Proficiency_Level]);

END
---- End of Script 7
