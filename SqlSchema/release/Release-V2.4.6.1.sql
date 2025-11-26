

SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER PROCEDURE GetBatchDetailListForLearner
(
    @userId INT = 0,
	@moduleId INT
)
AS
BEGIN
    DECLARE @Query NVARCHAR(MAX);

DROP TABLE IF EXISTS #userBatches

CREATE TABLE #userBatches
(
	batchId INT
)

IF(@userId <> 0)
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


	SET @Query = 'SELECT 
	mb.Batch_Id as batchId,
	mb.Batch_Name as batchName,
	mb.Batch_Start_Date as batchStartDate,
	mb.Batch_End_Date as batchEndDate,
	mb.Batch_MetaData as batchMetaData,
	mb.Batch_Status as batchStatus,
	CONCAT(u.First_Name,'' '',u.Last_Name) as batchAuthorName,
	mb.Module_Id as moduleId,
	(
		SELECT Batch_Id as batchId, Module_Id as moduleId,Module_SessionRecord_Id as moduleSessionRecordId,Session_Start_Date as sessionStartDate, Session_End_Date as sessionEndDate,Session_Name as sessionName,Session_metadata as Session_metadata from Batch_Sessions WHERE Batch_Id = mb.Batch_Id FOR JSON path
	) as batchSessionsJson
	from Module_Batches mb
	JOIN Users u on mb.Created_By = u.User_Id
	'+ IIF(@userId <> 0, ' JOIN #userBatches on mb.Batch_Id = #userBatches.batchId ','') +'
	WHERE mb.Batch_Status <> 1 AND mb.Module_Id = '+ CAST(@moduleId as NVARCHAR(100))

EXEC(@Query);

DECLARE @audiencesQuery NVARCHAR(MAX) = '';

	SET @audiencesQuery= 'select distinct ma.User_id as participantId,
	Audience_Metadata as metaInfo,
	Email as emailId,
	CONCAT(u.First_Name,'' '',u.Last_Name) as participantName,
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
	JOIN Users u on ma.User_Id = u.User_Id'
	+IIF(@userId <> 0, ' JOIN #userBatches on bat.batchId = #userBatches.batchId','')+
	' WHERE ma.Module_ID ='+ CAST(@moduleId as NVARCHAR(100))

EXEC(@audiencesQuery);

END
GO
---- End of Script 1


ALTER TABLE Evaluations ALTER COLUMN Description nvarchar(max);
GO
---- End of Script 2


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

IF(@orderBy is null OR @orderBy = '')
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
    ((@isBatchCreator = 1 OR [batch].Created_By = @userId) AND 
    EXISTS (SELECT Instructor_User_Id 
            FROM Module_Batch_Instructors [moduleBatchInstructor] 
            WHERE [moduleBatchInstructor].Module_Id = [batch].Module_Id AND [moduleBatchInstructor].Batch_Id = [batch].Batch_Id)) OR 
    (@isBatchCreator = 1 AND [batch].Created_By = @userId) OR
    (@isOnlyInstructor = 0 AND @isBatchCreator = 0))
                           
SELECT
[batch].[Batch_Id] batchId,
[batch].[Batch_Name] batchName,
[batch].[Batch_Start_Date] batchStartDate,
[batch].[Batch_End_Date] batchEndDate,
[batch].[Batch_MetaData] batchMetaData,
[batch].[Batch_Status] batchStatus,
[user].[First_Name] + ' ' + [user].[Last_Name] batchAuthorName,
[batch].[Module_Id] moduleId
INTO #moduleBatches
FROM Module_Batches [batch]
JOIN USERS [user] ON [batch].Created_By = [user].User_Id                             
WHERE Module_Id = @moduleId AND                                  
        ([batch].[Batch_Name] IS NOT NULL AND [batch].[Batch_Name] LIKE CONCAT('%',@searchText,'%')) AND
        1 = CASE WHEN @fetchFutureBatches = 1 THEN CASE WHEN [batch].[Batch_End_Date] > GETDATE() THEN 1 ELSE 0 END ELSE 1 END  AND

        [batch].[Batch_Id] not in (select value from OPENJSON(@batchesToExclude)) AND
(
    ((@isBatchCreator = 1 OR [batch].Created_By = @userId) AND 
    EXISTS (SELECT Instructor_User_Id 
            FROM Module_Batch_Instructors [moduleBatchInstructor] 
            WHERE [moduleBatchInstructor].Module_Id = [batch].Module_Id AND [moduleBatchInstructor].Batch_Id = [batch].Batch_Id)) OR 
    (@isBatchCreator = 1 AND [batch].Created_By = @userId) OR
    (@isOnlyInstructor = 0 AND @isBatchCreator = 0)
)

                            


SELECT * FROM #moduleBatches
ORDER BY 
CASE WHEN @orderByType = 'asc' THEN
    CASE @orderBy 
    WHEN 'batchId'     THEN cast(batchId as nvarchar(10))
    WHEN 'batchName'   THEN batchName 
	WHEN 'batchStartDate'   THEN CONVERT(VARCHAR(20),batchStartDate,112)
	WHEN 'batchMetaData' THEN batchMetaData
    WHEN 'batchStatus' THEN cast(batchStatus as nvarchar(10))
    WHEN 'batchAuthorName' THEN batchAuthorName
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
    WHEN 'batchAuthorName' THEN batchAuthorName
    WHEN 'moduleId' THEN cast(moduleId as nvarchar(10))
END
END DESC
OFFSET @offset ROWS FETCH NEXT @limit ROWS ONLY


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
INNER JOIN #moduleBatches mb ON mb.batchId = Batch_id
                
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
INNER JOIN #moduleBatches moduleBatch ON audMeta.batchId = moduleBatch.batchId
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
INNER JOIN #moduleBatches mb ON mb.batchId = invite.batch_id
LEFT JOIN #classroomModuleUsers clUsers ON invite.Module_Id = clUsers.Module_Id AND 
                                           invite.Batch_Id = clUsers.Batch_Id AND 
                                           invite.User_Id = clUsers.User_Id
WHERE invite.Module_ID = @moduleId AND         
      clUsers.User_Id IS NULL

END

GO
---- End of Script 3



UPDATE Application_Settings
SET Setting_Value = JSON_MODIFY(Setting_Value,'$.webEntitlements.canEnableLeaderboardRedeemWorkflow', CAST(0 AS BIT)) 
WHERE Setting_Id = 33
GO
---- End of Script 4


IF COL_LENGTH('Organization_Information', 'Payment_Overdue') IS NULL
BEGIN	
	ALTER TABLE Organization_Information
	ADD Payment_Overdue NVARCHAR(500);
END

GO

IF COL_LENGTH('Organization_Information_DELETED', 'Payment_Overdue') IS NULL
BEGIN	
	ALTER TABLE Organization_Information_DELETED
	ADD Payment_Overdue NVARCHAR(500);
END

GO

IF COL_LENGTH('Organization_Information', 'Payment_Overdue') IS NOT NULL
BEGIN	
	UPDATE Organization_Information
	SET Payment_Overdue = '{"enabled": false,"paymentOverdueDate": ""}'
END

GO
---- End of Script 5


UPDATE Application_Settings
SET Setting_Value = JSON_MODIFY(Setting_Value,'$.clientDefaults.canLoadGoogleApi', CAST(0 AS BIT)) 
WHERE Setting_Id = 42
GO

---- End of Script 6