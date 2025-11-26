CREATE OR ALTER PROCEDURE [GetInviteTabInfoForExport]
    @moduleId INT,
    @userId INT,
    @skillMasterUserContextsId INT,
    @deliverClassroomModulesSkillLevelPermission INT,
    @addClassroomModulesSkillLevelPermission INT,
    @viewClassroomModulesSkillLevelPermission INT,
    @addClassroomBatchesSkillLevelPermission INT,
    @searchText NVARCHAR(100),
    @offset INT,
    @fetchFutureBatches BIT,
    @limit INT,
    @orderBy NVARCHAR(50),
    @orderByType NVARCHAR(4),
    @batchesToExclude NVARCHAR(MAX),
    @batchName NVARCHAR(MAX) = NULL,
    @userName NVARCHAR(MAX) = NULL,
    @email NVARCHAR(150) = NULL,
    @authorName NVARCHAR(MAX) = NULL,
    @userNameEncrypted NVARCHAR(150) = NULL,
    @emailEncrypted NVARCHAR(150) = NULL,
    @authorNameEncrypted NVARCHAR(150) = NULL,
    @status NVARCHAR(10) = NULL,
    @startDate DATETIME = NULL,
    @endDate DATETIME = NULL,
    @sessionName NVARCHAR(1000) = NULL,
    @timezoneOffsetInMins INT = NULL,
    @ignoreFetchCount BIT = NULL,
    @filterBatchIds NVARCHAR(MAX) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    
    DECLARE @isReport BIT = 1;
    
    -- Create temp table for batch IDs
    DROP TABLE IF EXISTS #tblBatchIds;
    CREATE TABLE #tblBatchIds (
        batchId INT PRIMARY KEY
    );
    
    -- Get batch list with counts
    IF @filterBatchIds IS NOT NULL
    BEGIN
        INSERT INTO #tblBatchIds
        SELECT value FROM OPENJSON(@filterBatchIds)
    END
    ELSE
    BEGIN
        INSERT INTO #tblBatchIds
        EXEC GetBatchListWithCounts
            @moduleId, @userId, @skillMasterUserContextsId, @deliverClassroomModulesSkillLevelPermission, @addClassroomModulesSkillLevelPermission,
            @viewClassroomModulesSkillLevelPermission, @addClassroomBatchesSkillLevelPermission, @searchText, @offset, @fetchFutureBatches, @limit,
            @orderBy, @orderByType, @batchesToExclude, @batchName, @userName, @email, @authorName, @userNameEncrypted, @emailEncrypted, @authorNameEncrypted,
            @status, @startDate, @endDate, @sessionName, @timezoneOffsetInMins, @isReport, @ignoreFetchCount;
    END
    
    -- Declare constants
    DECLARE @noAction INT = 0, @nominated INT = 1, @declined INT = 2, @confirmed INT = 1, @waiting INT = 2;
    
    -- Drop existing temp tables
    DROP TABLE IF EXISTS #RawParticipationLogDetail;
    DROP TABLE IF EXISTS #NominatedUserDetails;
    DROP TABLE IF EXISTS #ModuleAudiencesParticipationLogDetail;
    
    -- Create optimized temp table for participation log details
    CREATE TABLE #RawParticipationLogDetail (
        ModuleId INT,
        batchId INT,
        User_Id INT,
        participantMode INT,
        INDEX IX_RawParticipationLogDetail_Batch_User (batchId, User_Id)
    );
    
    -- Insert participation log details using the new normalized table
    INSERT INTO #RawParticipationLogDetail (ModuleId, batchId, User_Id, participantMode)
    SELECT DISTINCT
        mam.Module_Id AS ModuleId,
        mam.Batch_Id AS batchId,
        mam.User_Id,
        mam.Participant_Mode AS participantMode
    FROM Module_Audience_Metadata mam
    INNER JOIN #tblBatchIds tbi ON tbi.batchId = mam.Batch_Id
    INNER JOIN Module_Batches mb ON mb.Module_Id = mam.Module_Id AND mb.Batch_Id = mam.Batch_Id
    WHERE mam.Module_Id = @moduleId
        AND mam.Batch_Id IS NOT NULL
        AND mam.Participant_Mode IS NOT NULL
        AND ISNULL(CAST(JSON_VALUE(mb.Batch_MetaData, '$.isNominationBatch') AS BIT), 0) = 0;
    
    -- Create temp table for nominated user details
    CREATE TABLE #NominatedUserDetails (
        moduleId INT,
        batchId INT,
        noActionUsers INT,
        nominatedUsers INT,
        declinedUsers INT,
        INDEX IX_NominatedUserDetails_Module_Batch (moduleId, batchId)
    );
    
    -- Insert nominated user details with optimized logic
    INSERT INTO #NominatedUserDetails (moduleId, batchId, noActionUsers, nominatedUsers, declinedUsers)
    SELECT
        mn.Module_Id AS moduleId,
        mn.Batch_Id AS batchId,
        SUM(CASE 
            WHEN mn.User_Status = @noAction AND rpd.User_Id IS NULL 
            THEN 1 
            ELSE 0 
        END) AS noActionUsers,
        SUM(CASE 
            WHEN mn.User_Status = @nominated 
            THEN 1 
            ELSE 0 
        END) AS nominatedUsers,
        SUM(CASE 
            WHEN mn.User_Status = @declined 
            THEN 1 
            ELSE 0 
        END) AS declinedUsers
    FROM Module_Nomination_Invitees mn
    INNER JOIN #tblBatchIds tbi ON tbi.batchId = mn.Batch_Id
    LEFT JOIN #RawParticipationLogDetail rpd ON rpd.batchId = mn.Batch_Id AND rpd.User_Id = mn.User_Id
    WHERE mn.Module_Id = @moduleId
    GROUP BY mn.Module_Id, mn.Batch_Id;
    
    -- Create temp table for module audiences participation log details
    CREATE TABLE #ModuleAudiencesParticipationLogDetail (
        ModuleId INT,
        batchId INT,
        confirmedUsers INT,
        waitListUsers INT,
        INDEX IX_ModuleAudiencesParticipationLogDetail_Module_Batch (ModuleId, batchId)
    );
    
    -- Insert module audiences participation log details
    INSERT INTO #ModuleAudiencesParticipationLogDetail (ModuleId, batchId, confirmedUsers, waitListUsers)
    SELECT
        rpd.ModuleId,
        rpd.batchId,
        SUM(CASE 
            WHEN rpd.participantMode = @confirmed 
            THEN 1 
            ELSE 0 
        END) AS confirmedUsers,
        SUM(CASE 
            WHEN rpd.participantMode = @waiting 
            THEN 1 
            ELSE 0 
        END) AS waitListUsers
    FROM #RawParticipationLogDetail rpd
    GROUP BY rpd.ModuleId, rpd.batchId;
    
    -- Build dynamic query with proper parameterization for timezone
    DECLARE @timezoneOffset NVARCHAR(10) = CASE 
        WHEN @timezoneOffsetInMins >= 0 
        THEN '+' + FORMAT(@timezoneOffsetInMins / 60, '00') + ':' + FORMAT(@timezoneOffsetInMins % 60, '00')
        ELSE FORMAT(@timezoneOffsetInMins / 60, '00') + ':' + FORMAT(ABS(@timezoneOffsetInMins % 60), '00')
    END;
    
    DECLARE @orderByClause NVARCHAR(100) = ISNULL(@orderBy, 'mb.Batch_Id');
    DECLARE @orderByDirection NVARCHAR(10) = ISNULL(@orderByType, 'desc');
    
    DECLARE @query NVARCHAR(MAX) = N'
    SELECT
        mb.Batch_Name AS [BatchName],
        CASE mb.Batch_Status
            WHEN 1 THEN ''Draft''
            WHEN 2 THEN ''Published''
            WHEN 3 THEN ''Attendance Marked''
        END AS [Status],
        ISNULL(
            CAST(FORMAT(SWITCHOFFSET(mb.Batch_Start_Date, ''' + @timezoneOffset + '''), ''dd/MM/yyyy h:mm tt'') AS NVARCHAR(1000)),
            ''NA''
        ) AS [StartDate],
        ISNULL(
            CAST(FORMAT(SWITCHOFFSET(mb.Batch_End_Date, ''' + @timezoneOffset + '''), ''dd/MM/yyyy h:mm tt'') AS NVARCHAR(1000)),
            ''NA''
        ) AS [EndDate],
        JSON_VALUE(mb.Batch_MetaData, ''$.venue'') AS [Venue],
        CASE
            WHEN ISNULL(CAST(JSON_VALUE(mb.Batch_MetaData, ''$.isNominationBatch'') AS BIT), 0) = 1
            THEN ISNULL(nud.nominatedUsers, 0)
            ELSE ISNULL(mapd.confirmedUsers, 0)
        END AS [Confirmed],
        CASE
            WHEN ISNULL(CAST(JSON_VALUE(mb.Batch_MetaData, ''$.isNominationBatch'') AS BIT), 0) = 1
            THEN 0
            ELSE ISNULL(mapd.waitListUsers, 0)
        END AS [Waitlisted],
        ISNULL(nud.noActionUsers, 0) AS [Notresponded],
        ISNULL(nud.declinedUsers, 0) AS [Declined],
        bs.Session_Name AS [SessionName],
        ISNULL(
            CAST(FORMAT(SWITCHOFFSET(bs.Session_Start_Date, ''' + @timezoneOffset + '''), ''dd/MM/yyyy h:mm tt'') AS NVARCHAR(1000)),
            ''NA''
        ) AS [SessionStartDate],
        ISNULL(
            CAST(FORMAT(SWITCHOFFSET(bs.Session_End_Date, ''' + @timezoneOffset + '''), ''dd/MM/yyyy h:mm tt'') AS NVARCHAR(1000)),
            ''NA''
        ) AS [SessionEndDate],
        JSON_VALUE(bs.Session_metadata, ''$.additionalNote'') AS [AdditionalNote],
        ISNULL(CAST(JSON_VALUE(mb.Batch_MetaData, ''$.isNominationBatch'') AS BIT), 0) AS [NominationAvailable],
        U.Display_Name AS [BatchAuthor]
    FROM Module_Batches mb
    INNER JOIN #tblBatchIds tbi ON tbi.batchId = mb.Batch_Id
    INNER JOIN Users U ON U.User_Id = mb.Created_By
    LEFT JOIN #NominatedUserDetails nud ON nud.moduleId = mb.Module_Id AND nud.batchId = mb.Batch_Id
    LEFT JOIN #ModuleAudiencesParticipationLogDetail mapd ON mapd.batchId = mb.Batch_Id AND mapd.ModuleId = mb.Module_Id
    LEFT JOIN Batch_Sessions bs ON bs.Batch_id = mb.Batch_Id AND bs.Module_Id = mb.Module_Id
    ORDER BY ' + @orderByClause + ' ' + @orderByDirection + ';';
    
    EXEC(@query);
    
    -- Clean up temp tables
    DROP TABLE IF EXISTS #tblBatchIds;
    DROP TABLE IF EXISTS #RawParticipationLogDetail;
    DROP TABLE IF EXISTS #NominatedUserDetails;
    DROP TABLE IF EXISTS #ModuleAudiencesParticipationLogDetail;
END
GO
