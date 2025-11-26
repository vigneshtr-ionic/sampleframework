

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
	@timezoneOffsetInMins INT = NULL ,
	@isReport BIT  = NULL,
	@ignoreFetchCount bit = NULL
AS

BEGIN  
   DROP TABLE IF EXISTS #userPermissions,#tblFilteredBatches,#audienceBatchIds,#moduleBatches,#moduleAudiencesParticipationLogDetail,#classroomModuleUsers  
 

    SET @timezoneOffsetInMins = @timezoneOffsetInMins * -1  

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
    IIF (@endDate IS NOT NULL AND @endDate <> ''  AND @moduleId <> 0, ' batchEndDate <=''' + CAST (CAST(SWITCHOFFSET(@endDate,ISNULL(@timezoneOffsetInMins,330)) AS datetime) AS VARCHAR (100)) + '''  AND ', '') +   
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
    IIF (@startDate IS NOT NULL  AND @startDate <> '' AND @moduleId <> 0, ' batchStartDate >=''' + CAST (CAST(SWITCHOFFSET(@startDate,ISNULL(@timezoneOffsetInMins,330)) AS datetime) AS VARCHAR (100)) + ''' AND ', '') +   
 
    IIF (@endDate IS NOT NULL AND @endDate <> '' AND @moduleId <> 0, ' batchEndDate <=''' + CAST (CAST(SWITCHOFFSET(@endDate,ISNULL(@timezoneOffsetInMins,330)) AS datetime) AS VARCHAR (100)) + '''  AND ', '') +   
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
 '+IIF(@ignoreFetchCount IS NOT NULL AND @ignoreFetchCount = 1 ,'','
		 ORDER BY ' + @orderBy + ' ' + @orderByType + '  
		 OFFSET ' + CAST (@offset AS NVARCHAR (100)) + ' ROWS FETCH NEXT ' + CAST (@limit AS NVARCHAR (100)) + ' ROWS ONLY
');  
   
  EXECUTE (@Query);  
  

  IF(@isReport IS NOT NULL AND @isReport = 1)
  BEGIN
	 SELECT batchId FROM  #tblFilteredBatches ;
	 RETURN;
  END

    SELECT COUNT([batch].batchId)  
    FROM   #moduleBatches AS [batch]  ;
 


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
 

	 SELECT  Batch_id AS batchId,COUNT(Module_SessionRecord_Id) as sessionCount FROM   Batch_Sessions  
           INNER JOIN  
           #tblFilteredBatches AS mb  
           ON mb.moduleId = Module_Id AND mb.batchId = Batch_id  
		GROUP BY Batch_id;  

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
   SELECT participantMode, batchId 
   FROM   OPENJSON (Audience_Metadata, '$.additionalBatches') WITH (participantMode INT '$.participantMode', batchId INT '$.batchId')) AS audMeta  
           INNER JOIN  
           #tblFilteredBatches AS moduleBatch  
           ON audMeta.batchId = moduleBatch.batchId  
WHERE  module_audiences.Module_ID = @moduleId  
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
    WHERE  ma.Module_ID = @moduleId 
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
    WHERE   invite.Module_ID = @moduleId;  
  
 SELECT  
 Batch_Id AS batchId,  
 Instructor_User_Id AS UserId,  
 Instructor_User_Id AS instructorId,
 U.Email AS email,  
 U.User_Name AS UserName,  
 U.Display_Name AS instructorName  
 FROM Module_Batch_Instructors MBI  
 INNER JOIN  
           #tblFilteredBatches AS mb  
           ON mb.moduleId = MBI.Module_Id  
     AND mb.batchId = MBI.Batch_Id   
 JOIN Users U ON MBI.Instructor_User_Id = U.User_Id  
 WHERE  MBI.Module_ID = @moduleId;  
  
 SELECT FA.Attachment_Context_Id AS attachmentContextId,  
 FA.Attachment_Context_Type AS attachmentContextType,  
 FA.Attachment_Id AS attachmentId,  
 FA.Orginal_File_Url AS fileUrl  
 from File_Attachments FA  
 INNER JOIN #tblFilteredBatches ON FA.Attachment_Context_Id = #tblFilteredBatches.batchId  
 AND FA.Attachment_Context_Type = 7 -- Batch attachment  
  
END
GO
---- End of Script 1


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
	@userIds NVARCHAR(MAX) = null,
	@datePeriodType INT = null,
	@searchStringForEncryption NVARCHAR (150)=null,
	@userNameForEncryption NVARCHAR (150)=null,
	@emailForEncryption NVARCHAR (150)=null,
	@isMyPeopleReport BIT = 0,
	@fetchDistinctBatchUsersCount BIT = 0,
	@teamFilterIds nvarchar(MAX)= null,
	@isLearnerLevelReport BIT = 0,
	@skillIds NVARCHAR(MAX) = null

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
--DROP TABLE IF EXISTS #tblModuleAssesmentCount
--DROP TABLE IF EXISTS #tblModuleAudienceBatchMeta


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
DECLARE @timeSpentDetails NVARCHAR(MAX)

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
declare @aliasEstimatedDuration varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'EstimatedDuration','[Estimated Duration (mins)]') 
declare @aliasPrimaryTag varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'PrimaryTag','[Primary Tag]') 
declare @aliasSecondaryTag varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'SecondaryTag','[Secondary Tag]') 
declare @aliasEnrollmentTypeDescription varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'EnrollmentTypeDescription','[Enrollment Type]')
declare @aliasModuleStatus varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ModuleStatus','[' + @moduleTerminology + ' Status]')
declare @aliasCompletionPercentage varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'CompletionPercentage','[Completion Percentage]')
declare @aliasPublishedOn varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'PublishedOn','[Enrolled On]')
declare @aliasStartedOn varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'StartedOn','[Started On]')
declare @aliasTimeSpent varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'TimeSpent','[Time Spent (mins)]')
declare @aliasCompletedOn varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'CompletedOn','[Completed On]')
declare @aliasLatestActivityOn varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'LastAccessedOn','[Last Accessed On]')
declare @aliasIsComplete varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'IsComplete','[Is Complete]')
declare @aliasProgramName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ProgramName','[' + @programTerminology + ' Name]')
declare @aliasProgramCategoryName varchar(50) = IIF(ISNULL(@isReport,0) = 0, 'ProgramCategoryName','[' + @programTerminology + ' Category Name]')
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
IF @isLearnerLevelReport = 0
BEGIN
    SELECT @ModuleAttributeColumns = COALESCE(@ModuleAttributeColumns + ', ','') + QUOTENAME(Attribute_Name)
    FROM
        (SELECT DISTINCT Attribute_Name
         FROM Module_Attribute_Definitions
        ) AS B
END

DECLARE @TableColumns NVARCHAR(MAX);
SET @TableColumns=NULL
SELECT @TableColumns= ISNULL(@TableColumns + ',','') 
       + columnName
FROM (SELECT DISTINCT QUOTENAME(Attribute_Name) + ' VARCHAR(1000)' as columnName,Attribute_Name FROM Module_Attribute_Definitions) AS columnNames
ORDER BY Attribute_Name

SET @Query = 'ALTER TABLE #tblModuleAttributes ADD ' + @TableColumns
EXEC(@query)



IF @ModuleAttributeColumns <> '' AND @isLearnerLevelReport = 0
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

IF @fetchManagerDetails = 1 AND @isLearnerLevelReport = 0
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
Result NVARCHAR(20)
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
Batch_Id INT,
TotalCount INT
)

CREATE TABLE #tblFilteredModuleAndUserIds
(
User_Id INT,
Module_Id INT,
Batch_Id INT,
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
	exec FilterUserIdsForEncryptedDB @udfFilterJson,@managerId,@managerTypeId,@fetchNestedReportees,@userId,@adminUserId,@firstName,@lastName,@userNameForEncryption,@emailForEncryption,@userContexts,@userStatus,@journeyId,@includeInActiveUsers,@searchStringForEncryption,@journeyIds,null,@userIds,null,@skillId,@moduleId,@teamFilterIds
END
ELSE
BEGIN
	insert into #tblFilteredUserIds
	exec FilterUserIds @udfFilterJson,@managerId,@managerTypeId,@fetchNestedReportees,@userId,@adminUserId,@firstName,@lastName,@userName,@email,@userContexts,@userStatus,@journeyId,@includeInActiveUsers,@searchText,@journeyIds,null,@userIds,null,@skillId,@moduleId,@teamFilterIds
END
insert into #tblFilteredModuleIds
exec FilterModuleIds @programId,@skillId,@moduleId,@moduleType,@partnerId,@moduleIds,@journeyId,@journeyIds,@primaryTags,@secondaryTags,@skillIds

CREATE TABLE #tblModuleAssesmentCount
(
	Module_Id INT,
	Assesment_Count INT
)

IF EXISTS (Select 1 from Modules m JOIN #tblFilteredModuleIds on m.Module_ID = #tblFilteredModuleIds.Module_Id 
WHERE m.Module_Type = 4) AND ISNULL(@fetchIltDetails, 0) = 0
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

IF(@isClassroomModulesExists = 1 AND ISNULL(@fetchDistinctBatchUsersCount,0) = 1)
BEGIN
	INSERT INTO #tblUserBatches
	SELECT 
		ma.User_Id, ma.Module_Id,ma.Audience_Batch_Id,mb.Batch_Status 
	FROM Module_Audiences ma	
	JOIN #tblFilteredModuleIds ON ma.Module_ID = #tblFilteredModuleIds.Module_Id
	JOIN #tblFilteredUserIds ON ma.User_Id = #tblFilteredUserIds.User_Id
	JOIN Module_Batches mb ON ma.Module_ID = mb.Module_Id and mb.Batch_Id = ma.Audience_Batch_Id 
	WHERE mb.Batch_Status <> 1
END


IF(@isClassroomModulesExists = 1 AND ISNULL(@fetchDistinctBatchUsersCount,0) = 0)
BEGIN
	INSERT INTO #tblUserBatches
	SELECT 
		ma.User_Id, ma.Module_Id,ma.Audience_Batch_Id,mb.Batch_Status 
	FROM Module_Audiences ma	
	JOIN #tblFilteredModuleIds ON ma.Module_ID = #tblFilteredModuleIds.Module_Id
	JOIN #tblFilteredUserIds ON ma.User_Id = #tblFilteredUserIds.User_Id
	JOIN Module_Batches mb ON ma.Module_ID = mb.Module_Id and mb.Batch_Id = ma.Audience_Batch_Id 
	WHERE mb.Batch_Status <> 1

	INSERT INTO #tblUserBatches
	SELECT
		#tblUserBatches.User_Id,
		#tblUserBatches.Module_Id,
		batchId,
		Batch_Status
	FROM #tblUserBatches
	JOIN Module_Audiences ON Module_Audiences.Module_ID = #tblUserBatches.Module_Id AND Module_Audiences.User_Id = #tblUserBatches.User_Id
	CROSS APPLY 
	OPENJSON(Audience_Metadata,'$.additionalBatches')
	WITH (
		batchId int '$.batchId'
	)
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

IF @fetchAssesmentDetail = 1 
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
	inner join #tblFilteredUserIds on  ActivityScores_View.UserId = #tblFilteredUserIds.User_Id

	Insert Into #tblModuleAssesmentCount
	Select distinct
			tblIds.Module_Id,Count(1) over(Partition by tblIds.Module_Id)
			From #tblFilteredModuleIds tblIds
			Join Module_Activities_Mapping mam on mam.Module_ID = tblIds.Module_Id
			Join Activities a on a.Activity_ID = mam.Activity_ID 
			Where
			(a.Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(mam.Activity_Id) = 1
			or Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like '%thetrainingarcade.com%'))
			group by JSON_VALUE(mam.Mapping_Meta_Data,'$.groupId'),tblIds.Module_Id
			order by tblIds.Module_Id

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

SET @moduleDetails = N''+ IIF(@fetchIltDetails = 1, ' CASE WHEN Modules.Module_Type = 4 THEN Batch_Start_Date ELSE Completion_Due_Date end as ', '
Completion_Due_Date as ')+ @aliasModuleDueDate +
', case when Modules.Module_Type = 1 or Modules.Module_Type = 3 then NULLIF(Module_Est_Time,0)
'+IIF(@fetchIltDetails = 1 , 'when Modules.Module_Type = 4  then NULLIF(dbo.GetEstimatedDurationForClassroom(Modules.Module_Id,iltDetails.Batch_Id,''' + @timeZone + ''',' + cast(@fullDayHours as varchar(10)) + '),0)' ,
'when Modules.Module_Type = 4 and Audience_Metadata is not null and Audience_Metadata <> '''' and ISJSON(Audience_Metadata) > 0 then NULLIF(dbo.GetEstimatedDurationForClassroom(Modules.Module_Id,cast(ISNULL(JSON_VALUE(Audience_Metadata,''$.batchId''),0) as int),''' + @timeZone + ''',' + cast(@fullDayHours as varchar(10)) + '),0)') +
'when Modules.Module_Type = 2 and Module_Metadata is not null and Module_Metadata <> '''' and ISJSON(Module_Metadata) > 0 then NULLIF(cast(COALESCE(JSON_VALUE(Module_Metadata,''$.actualSessionDuration''),JSON_VALUE(Module_Metadata,''$.sessionDuration'')) as decimal(18,2)),0)
else null end as ' + @aliasEstimatedDuration + ',
'

SET @timeSpentDetails = N' case
							when Modules.Module_Type = 1 or Modules.Module_Type = 3 then NULLIF(Module_Est_Time,0)
							'+IIF(@fetchIltDetails = 1 , 'when Modules.Module_Type = 4  then NULLIF(dbo.GetEstimatedDurationForClassroom(Modules.Module_Id,iltDetails.Batch_Id,''' + @timeZone + ''',' + cast(@fullDayHours as varchar(10)) + '),0)' ,
								'when Modules.Module_Type = 4 and Audience_Metadata is not null and Audience_Metadata <> '''' and ISJSON(Audience_Metadata) > 0 then NULLIF(dbo.GetEstimatedDurationForClassroom(Modules.Module_Id,cast(ISNULL(JSON_VALUE(Audience_Metadata,''$.batchId''),0) as int),''' + @timeZone + ''',' + cast(@fullDayHours as varchar(10)) + '),0)')+
							'when Modules.Module_Type = 2 and Module_Metadata is not null and Module_Metadata <> '''' and ISJSON(Module_Metadata) > 0 then NULLIF(cast(COALESCE(JSON_VALUE(Module_Metadata,''$.actualSessionDuration''),JSON_VALUE(Module_Metadata,''$.sessionDuration'')) as decimal(18,2)),0)
							else null end as ' + @aliasEstimatedDuration + ',
						   case
							when Modules.Module_Type = 1 AND Cumulative_Time_Spent > 0 AND Module_Est_Time > 0 AND Cumulative_Time_Spent > (2 * Module_Est_Time) THEN CONVERT(varchar(20),(2 * Module_Est_Time))
							when ((Modules.Module_Type = 1 or Modules.Module_Type = 2) AND Is_Complete=1 AND Cumulative_Time_Spent = 0) then CONVERT(varchar(20),''< 1'')
							when Modules.Module_Type = 1 or Modules.Module_Type = 2 then CONVERT(varchar(20),NULLIF(Cumulative_Time_Spent,0))
							'+IIF(@fetchIltDetails = 1 ,'when Modules.Module_Type = 4 AND iltDetails.attendance = ''present'' AND iltDetails.batchStatus = 3 AND (iltDetails.survey = ''NA''  OR iltDetails.survey = ''Submitted'') then CONVERT(varchar(20),NULLIF(dbo.GetCumulativeTimeSpentForClassroom(Modules.Module_Id,iltDetails.Batch_Id,Users.User_Id,''' + @timeZone + ''',' + cast(@fullDayHours as varchar(10)) + ',null,null,1,1),0))',
							    'when Modules.Module_Type = 4 and Audience_Metadata is not null and Audience_Metadata <> '''' and ISJSON(Audience_Metadata) > 0 and Is_Complete = 1 then CONVERT(varchar(20),NULLIF(dbo.GetCumulativeTimeSpentForClassroom(Modules.Module_Id,cast(ISNULL(JSON_VALUE(Audience_Metadata,''$.batchId''),0) as int),Users.User_Id,''' + @timeZone + ''',' + cast(@fullDayHours as varchar(10)) + ',null,null,null,null),0))')+
							'when Modules.Module_Type = 3 and Cumulative_Time_Spent > 0 then CONVERT(varchar(20),Cumulative_Time_Spent)
							when Modules.Module_Type = 3 and Module_Est_Time > 0 and Completion_Percentage > 0 then CONVERT(varchar(20),cast((Module_Est_Time * Completion_Percentage) / 100 as int))
							else null end as ' + @aliasTimeSpent + ','

--The case statements inside the @SelectColumns is causing field name fetch issue while splitting only with comma. So add an extra space (', ') for seperating columns and avoid adding extra space inside inner case statement. The logic for UTIL_SplitString(@SelectColumns,', ') has been changed to split based on extra space.
SET @SelectColumns = N'
' + IIF(@fetchTotalCount = 1 and ISNULL(@isReport,0) = 0, 'TotalCount as ' + @aliasTotalCount + ', ','') + '
' + IIF(ISNULL(@isReport,0) = 1 OR @isLearnerLevelReport = 1 ,'', ' Users.User_Id as UserId, ') + '
' + IIF(@isLearnerLevelReport = 0 , ' User_Name as ' + @aliasUserName + ', ','') + '
' + IIF(@fetchCountByStatus = 1 and ISNULL(@isReport,0) = 0,' totalUserCount, completedCount, notStartedCount, inProgressCount, ','') + ' 
' + IIF(@isLearnerLevelReport = 0 ,' Display_Name as ' + @aliasUserDisplayName + ',  Email, ','') + '
' + IIF(@isLearnerLevelReport = 0 , 'case when User_Status = 1 then ''Active'' when User_Status = 2 then ''Inactive'' when User_Status = 3 then ''Locked'' else ''Active'' end as ' + @aliasUserStatus + ', ','')
+ IIF(@fetchModuleSpecificDetails = 1 AND @fetchJourneySpecificDetails = 1,' Journey_Name as ' + @aliasJourneyName+', ','') +
+IIF(ISNULL(@isReport,0) = 0, ' Modules.Module_Id as ModuleId, ','') + ' '
+IIF(ISNULL(@isReport,0) = 0, ' #tblFilteredModuleAndUserIds.Batch_Id as Batch_Id, ','') + ' '
+ IIF(@isClassroomModulesExists = 1 AND ISNULL(@fetchIltDetails, 0) = 0, 'Module_Name + CASE WHEN (Batch_Name is not null) then ''-'' + Batch_Name else '''' end', 'Module_Name') + ' as ' + @aliasModuleName + ', ' 
+ ' (Select TOP 1 User_Name from Users where User_Id = Module_Author) as ' + @aliasModuleAuthorId + ', '
+ ' (
		SELECT TOP 1 Display_Name from Users
		WHERE User_Id = Module_Author
	)  as ' + @aliasModuleAuthorName + ', ' 
+ IIF(@fetchModuleSpecificDetails = 1, '#tblModuleDetails.Module_Type as ' + @aliasModuleType + ', ' + IIF(ISNULL(@isReport,0) = 0, '#tblModuleDetails.Module_Type_Id as ' + @aliasModuleTypeId + ', ' + ' Partner_Id as PartnerId, ','')  
+ IIF(@journeyId IS NULL AND @isLearnerLevelReport = 0,' Primary_Tag as ' + @aliasPrimaryTag + ', Secondary_Tag as ' + @aliasSecondaryTag + ', ',''),'') + '
' + IIF(@fetchIltDetails = 1,'(
	CASE WHEN Modules.Module_Type = 4
		THEN
			CASE WHEN 
				iltDetails.attendance = ''present'' AND iltDetails.batchStatus = 3
			THEN Batch_Start_Date
			ELSE NULL
		END
	ELSE
		case when (Is_Complete = 1 and Completion_Percentage > 0)
			then ISNULL(Started_On,Published_On)
			when (Is_Complete = 0 and Completion_Percentage = 0)
			then NULL
			else
			Started_On
		END
	end
) 
as '+ @aliasStartedOn + ',', IIF((@fetchModuleSpecificDetails = 1 OR @fetchActivityAnalytics = 1) AND @journeyId IS NULL, 'case when Modules.Module_Type = 1 and (Is_Complete = 1 or Completion_Percentage > 0) then ISNULL(Started_On,Published_On) else Started_On end as ' + @aliasStartedOn + ',', '')) + '
' + IIF((@fetchModuleSpecificDetails = 1 OR @fetchActivityAnalytics = 1) AND @journeyId IS NULL, 
' ' + @moduleDetails + '','') 
 + IIF(@fetchModuleSpecificDetails = 1 AND @journeyId IS NULL, 
' case 
 when Modules.Module_Type = 1 AND Cumulative_Time_Spent > 0 AND Module_Est_Time > 0 AND Cumulative_Time_Spent > (2 * Module_Est_Time) THEN CONVERT(varchar(20),(2 * Module_Est_Time)) 
 when ((Modules.Module_Type = 1 or Modules.Module_Type = 2) AND Is_Complete=1 AND Cumulative_Time_Spent = 0) then CONVERT(varchar(20),''< 1'')
 when Modules.Module_Type = 1 or Modules.Module_Type = 2 then CONVERT(varchar(20),NULLIF(Cumulative_Time_Spent,0))
 '+IIF(@fetchIltDetails = 1 ,'when Modules.Module_Type = 4 AND iltDetails.attendance = ''present'' AND iltDetails.batchStatus = 3 AND ( iltDetails.survey = ''NA''  OR iltDetails.survey = ''Submitted'') then CONVERT(varchar(20),NULLIF(dbo.GetCumulativeTimeSpentForClassroom(Modules.Module_Id,iltDetails.Batch_Id,Users.User_Id,''' + @timeZone + ''',' + cast(@fullDayHours as varchar(10)) + ',null,null,1,1),0))',
	'when Modules.Module_Type = 4 and Audience_Metadata is not null and Audience_Metadata <> '''' and ISJSON(Audience_Metadata) > 0 and Is_Complete = 1 then CONVERT(varchar(20),NULLIF(dbo.GetCumulativeTimeSpentForClassroom(Modules.Module_Id,cast(ISNULL(JSON_VALUE(Audience_Metadata,''$.batchId''),0) as int),Users.User_Id,''' + @timeZone + ''',' + cast(@fullDayHours as varchar(10)) + ',null,null,null,null),0))')+
 'when Modules.Module_Type = 3 and Cumulative_Time_Spent > 0 then CONVERT(varchar(20),Cumulative_Time_Spent) 
 when Modules.Module_Type = 3 and Module_Est_Time > 0 and Completion_Percentage > 0 then CONVERT(varchar(20),cast((Module_Est_Time * Completion_Percentage) / 100 as int))
 else null end as ' + @aliasTimeSpent + ', ','')
 +IIF(ISNULL(@fetchModuleSpecificDetails,0) = 0 AND ISNULL(@fetchActivityAnalytics,0) = 0  AND @isMyPeopleReport = 1,''+@timeSpentDetails +'','')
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
			when ((Is_Complete = 0 and Completion_Percentage > 0 and  Completion_Percentage < 100) OR Started_On is not null)
			then ''In Progress''
			else
			''Not Started''
		END
	end
) 
as ','(case when (Is_Complete = 1 and Completion_Percentage > 0)
			then ''Completed''
			when ((Is_Complete = 0 and Completion_Percentage > 0 and  Completion_Percentage < 100) OR Started_On is not null)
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
' + IIF(ISNULL(@isReport,0) = 0, ' Module_LessonId as ModuleLessonId, ','') + 'CASE WHEN Modules.Module_Type = 4
		THEN '+ IIF(@fetchIltDetails = 1,' Batch_Start_Date ','
Published_On ') + ' ELSE Published_On END as ' + @aliasPublishedOn + ', ' + '
' + IIF(@fetchCompletionDetails = 1, 'CASE WHEN Modules.Module_Type = 4
		THEN '+ IIF(@fetchIltDetails = 1,' CASE WHEN 
				iltDetails.attendance = ''present'' AND iltDetails.batchStatus = 3
			THEN Batch_End_Date
			ELSE NULL END',' Completed_On') + ' ELSE Completed_On END as ' + @aliasCompletedOn + ', ','') + '
' + IIF(@fetchCompletionDetails = 1 AND @journeyId IS NULL, 

			IIF(ISNULL(@isReport,0) = 0,
							'Is_Complete as ',
								IIF(@fetchIltDetails = 1,
								'(
										CASE WHEN Modules.Module_Type = 4
											THEN
												CASE WHEN 
													iltDetails.attendance = ''present'' AND iltDetails.batchStatus = 3 AND (iltDetails.survey = ''NA''  OR iltDetails.survey = ''Submitted'')
												THEN ''Yes''
												ELSE ''No''
											END
										ELSE
											case when Is_Complete = 1 then ''Yes'' else ''No'' end 
											end
									) AS ',
								'case when Is_Complete = 1 then ''Yes'' else ''No'' end AS ' )) + @aliasIsComplete + ', ','') +' 
' + IIF(ISNULL(@isReport,0) = 0, 'case when Program_Categories.Category_Id is null then ''-'' else Program_Categories.Category_Id end as ProgramCategoryId, ','') + '
' + IIF(@journeyId IS NULL and @displayProgramCategory = 1,'case when Category_Name is null then ''-'' else Category_Name end as ' + @aliasProgramCategoryName+', ','') + '
' + IIF(ISNULL(@isReport,0) = 0, ' Programs.Program_Id as ProgramId, ','') + '
' + IIF(@journeyId IS NULL,' Program_Name as ' + @aliasProgramName+', ','') + '
' + IIF(ISNULL(@isReport,0) = 0, ' Skills.Skill_Id as SkillId, ','') + '
Skill_Name as ' + @aliasSkillName + '
' + IIF(@fetchAssesmentDetail = 1, ',ISNULL(#tblModuleAssesmentCount.Assesment_Count,0) as ' + @aliasAssesmentCount + ''+IIF(@isLearnerLevelReport = 0,', ISNULL(PassCount,0) as ' + @aliasPassCount + '',' ')+', AverageScore as ' + @aliasAverageScore  + IIF(@fetchAssesmentResult = 1, ', AssesmentResult as ' + @aliasAssesmentResult,''),'') + '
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
' + IIF((@isReport = 1 AND @isLearnerLevelReport = 0 ) AND @ModuleAttributeColumns <> '', ', ' + @ModuleAttributeColumns,'') + '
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
	+ IIF(@inProgress is not null, '(Is_Complete = 0 and ((Completion_Percentage > 0 and  Completion_Percentage < 100) or started_on is not null)) and','') 
	+ IIF(@notStarted is not null, '(Is_Complete = 0 and Completion_Percentage = 0 and started_on is null) and','')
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
	end as ILTModuleType,
	isSurveyAttended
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

------Changeing Classroom_Module_Users View to this for better performance------------

		Select M.module_Id as moduleId,User_Id as userId,audMeta.batchId as batchId
		INTO #tblModuleAudienceBatchMeta
		from Module_Audiences MA
		join Modules M ON M.Module_ID = MA.Module_ID
		JOIN #tblFilteredModuleIds on M.Module_ID = #tblFilteredModuleIds.Module_Id 
		cross apply 
		( 
			select 
			JSON_VALUE(Audience_Metadata,'$.batchId') as batchId			
			union  
			select  
			batchId
			from OPENJSON(Audience_Metadata,'$.additionalBatches') 
			with 
			( 
				batchId int '$.batchId'
			) 
		)as audMeta 
		WHERE M.Module_Type = 4

--------------------------------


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
	inner join #tblModuleAudienceBatchMeta on Module_Batches.Module_Id = #tblModuleAudienceBatchMeta.moduleId and Module_Batches.Batch_Id = #tblModuleAudienceBatchMeta.batchId and #tblModuleAudienceBatchMeta.userId = Module_Audiences.User_Id
	left join Module_Batch_Instructors on Module_Batches.Batch_Id  = Module_Batch_Instructors.Batch_Id
	left join Users on Module_Batch_Instructors.Instructor_User_Id = Users.User_Id
	where 
	#tblModuleAudienceBatchMeta.batchId = iltDetails.Batch_Id
	group by Module_Batches.Batch_Id,Batch_Name,Batch_Start_Date,Batch_End_Date,Batch_MetaData
) batchDetails '

END

DECLARE @moduleDetailQuery NVARCHAR(MAX) = N'SELECT  
	Modules.Module_Id AS moduleId,
    COUNT( Users.User_Id) AS totalUserCount,
    SUM(CASE WHEN Module_Audiences.Is_Complete = 1 AND Module_Audiences.Completed_On IS NOT NULL THEN 1 ELSE 0 END) AS CompletedCount,
    SUM(CASE WHEN Module_Audiences.Is_Complete = 0 AND (Module_Audiences.Completion_Percentage > 0 OR (Modules.Module_Type = 1 AND Module_Audiences.Started_On IS NOT NULL)) THEN 1 ELSE 0 END) AS InProgressCount,
    SUM(CASE WHEN Module_Audiences.Is_Complete = 0 AND Module_Audiences.Completion_Percentage = 0 AND (Modules.Module_Type <> 1 OR Module_Audiences.Started_On IS NULL) THEN 1 ELSE 0 END) AS NotStartedCount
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
	INNER JOIN Constants_Module_Types on Modules.Module_Type = Constants_Module_Types.Type_Id
	group by Modules.Module_id ';

if(@fetchCountByStatus = 1)
BEGIN
	INSERT INTO #tblStatusCounts EXEC(@moduleDetailQuery)
END


IF EXISTS(Select 1 from Organization_Information WHERE Organization_Identifier in ('IOCL1','Amazon','AmazonIndia2022','IOCLQA','StagingCorp','DisprzIndia','ICICIBank12')) and ISNULL(@isJourneyFlow, 0) = 0
BEGIN
	SET @Query = N'
	insert into #tblFilteredModuleAndUserIdsWithDuplicates
	select User_Id,Module_Id,Batch_Id,TotalCount
	from
	(
		SELECT
		'+@ModuleAudiencesTable+'.User_Id,
		'+@ModuleAudiencesTable+'.Module_Id,
		' + IIF(@isClassroomModulesExists = 1, '#tblUserBatches.Batch_Id', 'null') + ' as Batch_Id,
		' + IIF(@fetchTotalCount = 1 and ISNULL(@isReport,0) = 0, 'COUNT(1) OVER() as TotalCount','null as TotalCount') + '
		from '+@ModuleAudiencesTable+'
		inner join #tblFilteredUserIds on '+@ModuleAudiencesTable+'.User_Id = #tblFilteredUserIds.User_Id
		INNER JOIN #tblFilteredModuleIds on '+@ModuleAudiencesTable+'.Module_ID = #tblFilteredModuleIds.Module_ID 
		' + IIF(@isClassroomModulesExists = 1, 'LEFT JOIN #tblUserBatches ON #tblUserBatches.Module_Id = #tblFilteredModuleIds.Module_Id AND '+@ModuleAudiencesTable+'.User_Id = #tblUserBatches.User_Id', '') + '
		' + @moduleAudienceFilter + '
		order by Updated_On,'+@ModuleAudiencesTable+'.User_Id
		OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS 
		FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY
	)a
	'
END
ELSE
BEGIN
	SET @Query = N'
	insert into #tblFilteredModuleAndUserIdsWithDuplicates
	select User_Id,Module_Id,Batch_Id,TotalCount
	from
	(
		SELECT  
		Users.User_Id,
		Modules.Module_Id,
		' + IIF(@isClassroomModulesExists = 1, '#tblUserBatches.Batch_Id', 'null') + ' as Batch_Id,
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
		LEFT JOIN #tblModuleAssesmentCount on '+@ModuleAudiencesTable+'.Module_ID = #tblModuleAssesmentCount.Module_ID
		'+ IIF(@isClassroomModulesExists = 1, ' LEFT JOIN #tblUserBatches on Modules.Module_Id = #tblUserBatches.Module_Id AND '+@ModuleAudiencesTable+'.User_Id = #tblUserBatches.User_Id AND Modules.Module_Type = 4','') + '
		' + IIF(@fetchModuleSpecificDetails = 1, 'INNER JOIN #tblModuleDetails on Modules.Module_ID = #tblModuleDetails.Module_ID','') + '
		' + IIF(@fetchModuleSpecificDetails = 1 AND  @fetchJourneySpecificDetails = 1,'INNER JOIN #tblModuleJourneyNames on #tblModuleDetails.Module_ID = #tblModuleJourneyNames.Module_Id AND #tblModuleJourneyNames.User_Id = #tblFilteredUserIds.User_Id','') + '
		' + IIF(@isClassroomModulesExists = 1, 'LEFT JOIN Module_Batches ON Module_Batches.Module_Id = Modules.Module_Id AND Module_Batches.Batch_Id = #tblUserBatches.Batch_Id', '') + '
		' 
		END+'
		INNER JOIN Skills on Modules.Skill_Id = Skills.Skill_Id
		INNER JOIN Programs on Skills.Program_Id = Programs.Program_Id'
		IF(@orderBy in('ProgramCategoryName','ProgramCategoryId','ProgramName','PublishedOn','StartedOn','CompletedOn','LastAccessedOn','IsComplete','SkillId','SkillName'))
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
				'+
	case when @fetchAssesmentResult = 1 and @isLearnerLevelReport = 1 then
	' 	case when COUNT(case when Activity_Type_Id = 3 AND ISJSON(Activity_Meta_Information) = 1 AND CAST(JSON_VALUE(Activity_Meta_Information, ''$.canHideResults'') AS BIT) = 1 then Module_Activities_Mapping.Activity_Id else null end) > 0 then null 
			 ELSE AVG(UserScorePercentage) 
		END 
	'
	else
	' AVG(UserScorePercentage)'
	end
	+ 
	' as AverageScore'
	+ 
	case when @fetchAssesmentResult = 1 and @isLearnerLevelReport = 0 then
	',case when COUNT(case when ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%'')) then Module_Activities_Mapping.Activity_Id else null end)  < 2 then
		MAX(Result)
	else
		cast(COUNT(case when Result = ''Pass'' then 1 else null end) as varchar(5)) + '' Pass ,'' + cast(COUNT(case when Result = ''Pending Evaluation'' then 1 else null end) as varchar(20)) + '' Pending Evaluation and '' + cast(COUNT(case when Result = ''Fail'' then 1 else null end) as varchar(5)) + '' Fail''
	end'
	when @fetchAssesmentResult = 1 and @isLearnerLevelReport = 1 then
	',case  when COUNT(case when Activity_Type_Id = 3 AND ISJSON(Activity_Meta_Information) = 1 AND CAST(JSON_VALUE(Activity_Meta_Information, ''$.canHideResults'') AS BIT) = 1 then Module_Activities_Mapping.Activity_Id else null end) > 0 then ''N/A'' 
		    ELSE
			CASE 
				when 
				COUNT(case when ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%'')) then Module_Activities_Mapping.Activity_Id else null end) < 2 then
				MAX(Result)
				else
				cast(COUNT(case when Result = ''Pass'' then 1 else null end) as varchar(5)) + '' Pass ,'' + cast(COUNT(case when Result = ''Pending Evaluation'' then 1 else null end) as varchar(20)) + '' Pending Evaluation and '' + cast(COUNT(case when Result = ''Fail'' then 1 else null end) as varchar(5)) + '' Fail''
			END
		END'
	else
	',null'
	end
	+
	' as AssesmentResult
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
		 ' order by '+' '
         + IIF(@orderBy ='completedOn',' case when Completed_On is null then CASE  when (Is_Complete = 1 and Completion_Percentage > 0) then 1 when (Is_Complete = 0 and Completion_Percentage = 0) then 2 when (Is_Complete = 0 and Completion_Percentage > 0 and Completion_Percentage < 100) then 3 END else Completed_On end ',' [' + ISNULL(@orderBy,'User_Name') + '] ') 
		 + ISNULL(@orderByType,'Asc') + IIF(@orderBy IN ('AssesmentCount','PassCount','AverageScore','AssesmentResult'), ',Modules.Module_Id ','') + IIF(@orderBy <> 'UserDisplayName', ',Display_Name ','')  )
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
LEFT JOIN #tblModuleAssesmentCount on #tblModuleAssesmentCount.Module_Id = #tblFilteredModuleAndUserIds.Module_ID
'+CASE WHEN @journeyId IS NOT NULL  OR (@journeyIds IS NOT NULL AND @fetchJourneySpecificDetails = 1) THEN 
'LEFT OUTER join Module_Audiences on #tblFilteredModuleAndUserIds.User_Id = Module_Audiences.User_Id  and #tblFilteredModuleAndUserIds.Module_ID = Module_Audiences.Module_Id'
ELSE 
'INNER join Module_Audiences on #tblFilteredModuleAndUserIds.User_Id = Module_Audiences.User_Id  and #tblFilteredModuleAndUserIds.Module_ID = Module_Audiences.Module_Id'
END +'
INNER JOIN Modules on #tblFilteredModuleAndUserIds.Module_ID = Modules.Module_ID
' + IIF(ISNULL(@fetchIltDetails, 0) = 0, 'LEFT JOIN Module_Batches ON Module_Batches.Module_Id = Modules.Module_Id AND Module_Batches.Batch_Id = #tblFilteredModuleAndUserIds.Batch_Id', '') + '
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
			case when #tblActivityScoresView.Result = ''Pass'' then Module_Activities_Mapping.Activity_Id else null end
		)
	) as PassCount,
	'+
	case when @fetchAssesmentResult = 1 and @isLearnerLevelReport = 1 then
	'   case  when COUNT(case when Activity_Type_Id = 3 AND ISJSON(Activity_Meta_Information) = 1 AND CAST(JSON_VALUE(Activity_Meta_Information, ''$.canHideResults'') AS BIT) = 1 then Module_Activities_Mapping.Activity_Id else null end) > 0 then null 
			ELSE
				AVG(UserScorePercentage) 
	  	END 
	'
	else
	' AVG(UserScorePercentage)'
	end
	+ 
	' as AverageScore'
	+ 
	case when @fetchAssesmentResult = 1 and @isLearnerLevelReport = 0 then
	',case when COUNT(case when ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%'')) then Module_Activities_Mapping.Activity_Id else null end)  < 2 then
		MAX(Result)
	else
		cast(COUNT(case when Result = ''Pass'' then 1 else null end) as varchar(5)) + '' Pass ,'' + cast(COUNT(case when Result = ''Pending Evaluation'' then 1 else null end) as varchar(20)) + '' Pending Evaluation and '' + cast(COUNT(case when Result = ''Fail'' then 1 else null end) as varchar(5)) + '' Fail''
	end'
	when @fetchAssesmentResult = 1 and @isLearnerLevelReport = 1 then
	', case when COUNT(case when Activity_Type_Id = 3 AND ISJSON(Activity_Meta_Information) = 1 AND CAST(JSON_VALUE(Activity_Meta_Information, ''$.canHideResults'') AS BIT) = 1 then Module_Activities_Mapping.Activity_Id else null end) > 0 then ''N/A'' 
			ELSE
			CASE 
				when 
				COUNT(case when ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%'')) then Module_Activities_Mapping.Activity_Id else null end) < 2 then
				MAX(Result)
				else
				cast(COUNT(case when Result = ''Pass'' then 1 else null end) as varchar(5)) + '' Pass ,'' + cast(COUNT(case when Result = ''Pending Evaluation'' then 1 else null end) as varchar(20)) + '' Pending Evaluation and '' + cast(COUNT(case when Result = ''Fail'' then 1 else null end) as varchar(5)) + '' Fail''
			END
	    END'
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
	set @OrderByQuery = ' order by '+' '
       + IIF(@orderBy ='completedOn',' case when Completed_On is null then CASE  when (Is_Complete = 1 and Completion_Percentage > 0) then 1 when (Is_Complete = 0 and Completion_Percentage = 0) then 2 when(Is_Complete = 0 and Completion_Percentage > 0 and Completion_Percentage < 100) then 3 END else Completed_On end ',' [' + ISNULL(@orderBy,'User_Name') + '] ') + '
	'+ISNULL(@orderByType,'Asc') + IIF(@orderBy <> 'UserDisplayName', ',Display_Name ',' ')
END

EXEC(@Query + @iltDetailsQuery + @iltActivityDetailsQuery + @batchDetailsQuery + @moduleAudienceFilter + @OrderByQuery)

END

GO
---- End of Script 2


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
	JOIN BuzzPosts bp ON iltp.batch_Id = TRY_CAST(JSON_VALUE(bp.BuzzPost_MetaData, '$.batchId') AS INT)
	JOIN BuzzPost_Audience bpa ON iltp.user_Id = bpa.User_Id  AND bpa.buzzpost_Id = bp.buzzPost_Id
	WHERE
		bp.BuzzPost_Type = @buzzPost
		AND bp.BuzzPost_Share_Type = @buzzSpecificShareType
		AND ISJSON(bp.BuzzPost_MetaData) = 1
		AND TRY_CAST(JSON_VALUE(bp.BuzzPost_MetaData, '$.batchId') AS INT) IS NOT NULL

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
							scannedOn DATETIME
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
							scannedOn DATETIME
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
					scannedOn datetime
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
---- End of Script 3


CREATE OR ALTER PROCEDURE Evaluations_GetAvgAndCountAggregatesForEntity
	@entityId INT,
	@runEntityId INT,
	@evaluationType INT
AS
BEGIN

DECLARE @syncedEntityId INT = 0;
IF(@evaluationType = 4)
	BEGIN
		SET @syncedEntityId =  (select top 1 Journey_Id from Learner_Journeys where Journey_Id = @entityId and Journey_MetaData is not null and Journey_MetaData <> '' and ISJSON(Journey_MetaData) > 0 and CAST(JSON_VALUE(Journey_MetaData,'$.syncedToEvaluations') AS BIT) = 1)
	END
ELSE
	BEGIN
	IF @runEntityId IS NULL
		BEGIN 
			SET @syncedEntityId = (select top 1 Module_ID from Modules where Module_ID = @entityId)
		END
	ELSE
		BEGIN 
			SET @syncedEntityId = (select top 1 Batch_Id from Module_Batches where Module_Id = @entityId and Batch_Id =  @runEntityId)
		END
	END

IF @runEntityId is null
BEGIN
	IF(@syncedEntityId > 0)		
	BEGIN
		select 
		Question.Evaluation_Question_Id as QuestionId,
		Question.External_Question_Id as ExternalQuestionId,
		Evaluation_Question as Question,
		Evaluation_Question_Type as QuestionType,
		AvgAggregate.Aggregation_Value as AvgValue,
		AvgAggregate.Choices as AvgValueOfChoices,
		CountAggregate.Aggregation_Value as CountValue,
		CountAggregate.Choices as CountValueOfChoices,
		case when Evaluation_Question_Type = 4 then
		(
			select STRING_AGG(Response_Text,'~~~')
			from Evaluation_Responses
			where Evaluation_Id = Question.Evaluation_Id
			and Evaluation_Question_Id = Question.Evaluation_Question_Id
		)
		end as AllResponseTexts,
		Group_Name as GroupName,
		Runs.Audience_Completed as AudienceCompleted
		from Evaluations 
		inner join Evaluation_Runs Runs on Evaluations.Evaluation_Id = Runs.Evaluation_Id
		inner join Evaluation_Questions Question on Evaluations.Evaluation_Id = Question.Evaluation_Id
		inner join Evaluation_Aggregations AvgAggregate on Evaluations.Evaluation_Id = AvgAggregate.Evaluation_Id and (Question.Evaluation_Question_Id = AvgAggregate.Evaluation_Question_Id or Question.External_Question_Id = AvgAggregate.External_Question_Id)
		inner join Evaluation_Aggregations CountAggregate on Evaluations.Evaluation_Id = CountAggregate.Evaluation_Id and (Question.Evaluation_Question_Id = CountAggregate.Evaluation_Question_Id or Question.External_Question_Id = CountAggregate.External_Question_Id) 
		where 
		Evaluation_Entity_Id = @entityId and
		Evaluation_Type = @evaluationType and
		CountAggregate.Aggregation_Type = 1 and 
		AvgAggregate.Aggregation_Type = 3 and
		CountAggregate.Evaluation_Run_Id is null and
		AvgAggregate.Evaluation_Run_Id is null
	END
	
END
ELSE
BEGIN

	IF(@syncedEntityId > 0)
	BEGIN
		select 
		Question.Evaluation_Question_Id as QuestionId,
		Question.External_Question_Id as ExternalQuestionId,
		Evaluation_Question as Question,
		Evaluation_Question_Type as QuestionType,
		AvgAggregate.Aggregation_Value as AvgValue,
		AvgAggregate.Choices as AvgValueOfChoices,
		CountAggregate.Aggregation_Value as CountValue,
		CountAggregate.Choices as CountValueOfChoices,
		case when Evaluation_Question_Type = 4 then
		(
			select STRING_AGG(Response_Text,'~~~')
			from Evaluation_Responses
			where Evaluation_Id = Question.Evaluation_Id
			and Evaluation_Run_Id = AvgAggregate.Evaluation_Run_Id
			and Evaluation_Question_Id = Question.Evaluation_Question_Id
		)
		end as AllResponseTexts,
		Group_Name as GroupName,
		Runs.Audience_Completed as AudienceCompleted
		from Evaluations 
		inner join Evaluation_Runs Runs on Evaluations.Evaluation_Id = Runs.Evaluation_Id
		inner join Evaluation_Questions Question on Evaluations.Evaluation_Id = Question.Evaluation_Id
		inner join Evaluation_Aggregations AvgAggregate on Evaluations.Evaluation_Id = AvgAggregate.Evaluation_Id and Runs.Evaluation_Run_Id = AvgAggregate.Evaluation_Run_Id and (Question.Evaluation_Question_Id = AvgAggregate.Evaluation_Question_Id or Question.External_Question_Id = AvgAggregate.External_Question_Id)
		inner join Evaluation_Aggregations CountAggregate on Evaluations.Evaluation_Id = CountAggregate.Evaluation_Id and Runs.Evaluation_Run_Id = CountAggregate.Evaluation_Run_Id and (Question.Evaluation_Question_Id = CountAggregate.Evaluation_Question_Id or Question.External_Question_Id = CountAggregate.External_Question_Id) 
		where 
		Evaluation_Entity_Id = @entityId and
		Evaluation_Type = @evaluationType and
		CountAggregate.Aggregation_Type = 1 and 
		AvgAggregate.Aggregation_Type = 3 and
		Runs.Evaluation_Run_Entity_Id = @runEntityId
	END
	
END

END

GO
---- End of Script 4



GO

IF NOT EXISTS(SELECT * FROM sys.indexes WHERE name='nclIndex_Batch_Session_Module_Id_Batch_id' )
BEGIN
    CREATE NONCLUSTERED INDEX [nclIndex_Batch_Session_Module_Id_Batch_id]
    ON [dbo].[Batch_Sessions] ([Module_Id],[Batch_id])
    INCLUDE ([Session_Name],[Session_Start_Date],[Session_End_Date],[Session_metadata])
END

IF NOT EXISTS(SELECT * FROM sys.indexes WHERE name='nclIndex_Module_Batch_Instructors_Module_Id_Batch_id' )
BEGIN
	CREATE NONCLUSTERED INDEX [nclIndex_Module_Batch_Instructors_Module_Id_Batch_id]
	ON [dbo].[Module_Batch_Instructors] ([Module_Id],[Batch_Id])
	INCLUDE ([Instructor_User_Id])
END


IF NOT EXISTS(SELECT * FROM sys.indexes WHERE name='nclIndex_Module_Batches_Module_Id_Batch_Name' )
BEGIN
	CREATE NONCLUSTERED INDEX [nclIndex_Module_Batches_Module_Id_Batch_Name]
	ON Module_Batches(Module_Id, Batch_Name)
	INCLUDE(Batch_Id, Batch_Start_Date, Batch_End_Date, Batch_MetaData, Batch_Status, Created_By);
END

IF NOT EXISTS(SELECT * FROM sys.indexes WHERE name='nclIndex_Module_Batches_Created_By' )
BEGIN
	CREATE NONCLUSTERED INDEX [nclIndex_Module_Batches_Created_By]
	ON Module_Batches(Created_By)
	INCLUDE(Module_Id, Batch_Id, Batch_Start_Date, Batch_End_Date, Batch_MetaData, Batch_Status);

END
IF NOT EXISTS(SELECT * FROM sys.indexes WHERE name='nclIndex_Module_Batch_Instructors_Instructor_User_Id' )
BEGIN
	CREATE NONCLUSTERED INDEX [nclIndex_Module_Batch_Instructors_Instructor_User_Id]
	ON Module_Batch_Instructors(Instructor_User_Id)
	INCLUDE(Module_Id, Batch_Id);
END

GO
---- End of Script 5


UPDATE Application_Settings
SET Setting_Value = JSON_MODIFY(Setting_Value,'$.showSupportIcon',JSON_QUERY(N'{"learner":false,"trainer":false,"admin":false}'))
WHERE Setting_Id = 42
GO
---- End of Script 6


IF NOT EXISTS (SELECT 1 FROM Application_Settings CROSS APPLY OPENJSON(Setting_Value, '$.adminReportItems') WHERE Setting_id = 48 and JSON_VALUE(value, '$.reportId') = 'reporthub')
BEGIN
    UPDATE Application_settings
    SET Setting_Value = JSON_MODIFY(Setting_Value, 'append $.adminReportItems',
    JSON_QUERY(N'{"name":"Report Hub","iconCls":"","enabled":true,"reportViewType":"reports","sectionName":"","url":"https://disprzanalytics-mfe.disprz.com/#reportHub","reportId":"reporthub"}'))
    WHERE Setting_Id = 48;
END
GO
---- End of Script 7


IF EXISTS (SELECT 1 FROM Application_Settings WHERE Setting_Id = 39 AND JSON_VALUE(Setting_Value, '$.enableNSFWContentManagement') IS NULL)
BEGIN 
    UPDATE Application_Settings
    SET Setting_Value = JSON_MODIFY(Setting_Value, '$.enableNSFWContentManagement', CAST(0 AS BIT))
    WHERE Setting_Id = 39
END
GO
---- End of Script 8


IF (SELECT CAST(JSON_QUERY(Setting_Value, '$.selfpacedModuleConfig') AS NVARCHAR(MAX)) FROM Application_settings WHERE Setting_Id = 44) IS NOT NULL
	BEGIN
		Update Application_Settings
		SET Setting_Value = JSON_MODIFY(Setting_Value,'$.selfpacedModuleConfig.isInteractivePPTFeatureBeta',CAST(1 AS BIT))
		WHERE Setting_Id = 44
	END
GO
---- End of Script 9

 CREATE OR ALTER PROCEDURE UpdateSessionsParticipationLogs
	@moduleId INT,
	@sessionIds NVARCHAR(MAX)
AS 
BEGIN
		-- drop table if exists #tblSessionIds
		-- drop table if exists #tblAddtionalBatchLogs
		CREATE TABLE #tblAddtionalBatchLogs
		(
			userId INT,
			batchId INT,
			attendance int, 
			comments NVARCHAR(MAX), 
			isByQrCode BIT,
			scannedOn DATETIME,
			sessionParticipationLog NVARCHAR(MAX)
		)

		CREATE TABLE #tblSessionIds
		(
			sessionId INT
		)

		INSERT INTO #tblSessionIds
			SELECT value from openjson(@sessionIds)

		INSERT INTO #tblAddtionalBatchLogs
			select  
				User_Id as userId,batchId,attendance,comments,isByQrCode,scannedOn,sessionParticipationLog
				from Module_Audiences
				cross apply OPENJSON(Participation_Log,'$.additionalParticipationLogs') 
				with 
				( 
					attendance int '$.attendance', 
					comments NVARCHAR(MAX) '$.comments', 
					isByQrCode BIT '$.isByQrCode',
					scannedOn DATETIME '$.scannedOn',
					sessionParticipationLog NVARCHAR(MAX)  '$.sessionParticipationLog'  AS JSON,  
					batchId int '$.batchId' 
				)a   Where Module_ID = @moduleId 


		Update adLog set sessionParticipationLog =
				(
				select
				a.sessionId,
				a.attendance,
				a.comments,
				a.isByQrCode,
				a.scannedOn,
				a.sessionParticipationLog
				from openjson(sessionParticipationLog,'$')
				with
				(
					sessionId INT '$.sessionId',
					attendance INT '$.attendance',
					comments NVARCHAR(MAX) '$.comments', 
					isByQrCode BIT '$.isByQrCode',
					scannedOn DATETIME '$.scannedOn',
					sessionParticipationLog NVARCHAR(MAX) '$.sessionParticipationLog' as json
				)a
				where a.sessionId NOT IN  (select sessionId from #tblSessionIds) and batchId = adLog.batchId
		FOR JSON PATH
		) from #tblAddtionalBatchLogs adLog


		-- Updating Additional participation log with Temp table 
		Update ma SET Participation_Log = 
		JSON_MODIFY(Participation_Log,'$.additionalParticipationLogs',
		(
			select 
			adLog.batchId,
			adLog.attendance,
			adLog.comments,
			adLog.isByQrCode,
			adLog.scannedOn,
			json_query(adLog.sessionParticipationLog) as sessionParticipationLog
			from #tblAddtionalBatchLogs adLog where adLog.userId = User_Id
			for json path
		)
		) from Module_Audiences ma
		JOIN #tblAddtionalBatchLogs adLog on adLog.userId = User_Id
		Where Module_ID = @moduleId

		-- Updating participation log
		Update ma SET Participation_Log = 
		JSON_MODIFY(Participation_Log,'$.sessionParticipationLog',
		(
			select
			sessionId,
			attendance,
			comments,
			isByQrCode,
			scannedOn,
			sessionParticipationLog
			from
			openjson(participation_log,'$.sessionParticipationLog')
			with
			(
					sessionId INT '$.sessionId',
					attendance INT '$.attendance',
					comments NVARCHAR(MAX) '$.comments', 
					isByQrCode BIT '$.isByQrCode',
					scannedOn DATETIME '$.scannedOn',
					sessionParticipationLog NVARCHAR(MAX) '$.sessionParticipationLog'
			)a
			where a.sessionId NOT IN  (select sessionId from #tblSessionIds)
			FOR JSON PATH
		)
		) from Module_Audiences ma Where Module_ID = @moduleId

END

GO

---- End of Script 10
