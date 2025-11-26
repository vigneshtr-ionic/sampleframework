SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER TRIGGER [dbo].[TR_Module_Audiences_Insert_Update]
ON [dbo].[Module_Audiences]
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    -- Determine type of operation
    DECLARE @IsInsert BIT = 0, @IsRelevantUpdate BIT = 0;

    IF EXISTS (SELECT 1 FROM inserted) AND NOT EXISTS (SELECT 1 FROM deleted)
        SET @IsInsert = 1;

    IF UPDATE(Audience_Metadata) OR UPDATE(Participation_Log)
        SET @IsRelevantUpdate = 1;

    IF @IsInsert = 0 AND @IsRelevantUpdate = 0 RETURN;

    -- Validate JSON existence
    IF NOT EXISTS (
        SELECT 1 FROM inserted
        WHERE (ISJSON(Participation_Log) = 1 AND Participation_Log IS NOT NULL)
           OR (ISJSON(Audience_Metadata) = 1 AND Audience_Metadata IS NOT NULL)
    )
        RETURN;

    -----------------------------------------------------------------
    -- TEMP TABLES (with indexes for performance)
    -----------------------------------------------------------------
    CREATE TABLE #AudienceMetadataData (
        Module_ID INT,
        User_Id INT,
        BatchId INT,
        EnrollmentType INT,
        ParticipantMode INT,
        WebhookResponse NVARCHAR(MAX),
        RowType TINYINT
    );
    CREATE CLUSTERED INDEX IX_AM ON #AudienceMetadataData(Module_ID, User_Id, BatchId);

    CREATE TABLE #ParticipationLogData (
        Module_ID INT,
        User_Id INT,
        BatchId INT,
        Attendance INT,
        Comments NVARCHAR(MAX),
        ScannedOn NVARCHAR(MAX),
        IsByQrCode BIT,
        JoinUrl NVARCHAR(MAX),
        RowType TINYINT
    );
    CREATE CLUSTERED INDEX IX_PL ON #ParticipationLogData(Module_ID, User_Id, BatchId);

    CREATE TABLE #SessionParticipationData (
        Module_ID INT,
        User_Id INT,
        BatchId INT,
        SessionId INT,
        Attendance INT,
        Comments NVARCHAR(MAX),
        ScannedOn NVARCHAR(MAX),
        IsByQrCode BIT,
        JoinUrl NVARCHAR(MAX),
        RowType TINYINT
    );
    CREATE CLUSTERED INDEX IX_SP ON #SessionParticipationData(Module_ID, User_Id, BatchId, SessionId);

    -----------------------------------------------------------------
    -- Populate Audience_Metadata
    -----------------------------------------------------------------
    IF @IsInsert = 1 OR UPDATE(Audience_Metadata)
    BEGIN
        INSERT INTO #AudienceMetadataData
        SELECT i.Module_ID, i.User_Id,
               j.BatchId, j.EnrollmentType, j.ParticipantMode, j.WebhookResponse, 1
        FROM inserted i
        CROSS APPLY OPENJSON(i.Audience_Metadata)
        WITH (
            BatchId INT '$.batchId',
            EnrollmentType INT '$.enrollmentType',
            ParticipantMode INT '$.participantMode',
            WebhookResponse NVARCHAR(MAX) '$.webhookResponse'
        ) j
        WHERE ISJSON(i.Audience_Metadata) = 1 AND j.BatchId IS NOT NULL;

        INSERT INTO #AudienceMetadataData
        SELECT i.Module_ID, i.User_Id,
               ab.batchId, ab.enrollmentType, ab.participantMode, ab.webhookResponse, 2
        FROM inserted i
        CROSS APPLY OPENJSON(i.Audience_Metadata, '$.additionalBatches')
        WITH (
            enrollmentType INT '$.enrollmentType',
            participantMode INT '$.participantMode',
            batchId INT '$.batchId',
            webhookResponse NVARCHAR(MAX) '$.webhookResponse'
        ) ab
        WHERE ISJSON(i.Audience_Metadata) = 1 AND ab.batchId IS NOT NULL;
    END;

    -----------------------------------------------------------------
    -- Populate Participation_Log
    -----------------------------------------------------------------
    IF @IsInsert = 1 OR UPDATE(Participation_Log)
    BEGIN
        INSERT INTO #ParticipationLogData
        SELECT i.Module_ID, i.User_Id,
               pl.BatchId, pl.Attendance, pl.Comments, pl.ScannedOn, pl.IsByQrCode, pl.JoinUrl, 1
        FROM inserted i
        CROSS APPLY OPENJSON(i.Participation_Log)
        WITH (
            BatchId INT '$.batchId',
            Attendance INT '$.attendance',
            Comments NVARCHAR(MAX) '$.comments',
            ScannedOn NVARCHAR(MAX) '$.scannedOn',
            IsByQrCode BIT '$.isByQrCode',
            JoinUrl NVARCHAR(MAX) '$.joinUrl'
        ) pl
        WHERE ISJSON(i.Participation_Log) = 1 AND pl.BatchId IS NOT NULL;

        INSERT INTO #ParticipationLogData
        SELECT i.Module_ID, i.User_Id,
               apl.BatchId, apl.Attendance, apl.Comments, apl.ScannedOn, apl.IsByQrCode, apl.JoinUrl, 2
        FROM inserted i
        CROSS APPLY OPENJSON(i.Participation_Log, '$.additionalParticipationLogs')
        WITH (
            BatchId INT '$.batchId',
            Attendance INT '$.attendance',
            Comments NVARCHAR(MAX) '$.comments',
            ScannedOn NVARCHAR(MAX) '$.scannedOn',
            IsByQrCode BIT '$.isByQrCode',
            JoinUrl NVARCHAR(MAX) '$.joinUrl'
        ) apl
        WHERE ISJSON(i.Participation_Log) = 1 AND apl.BatchId IS NOT NULL;

        -- SessionParticipationLog (main)
        INSERT INTO #SessionParticipationData
        SELECT i.Module_ID, i.User_Id,
               pl.BatchId, sl.SessionId, sl.Attendance, sl.Comments, sl.ScannedOn, sl.IsByQrCode, sl.JoinUrl, 1
        FROM inserted i
        CROSS APPLY OPENJSON(i.Participation_Log)
        WITH (BatchId INT '$.batchId', SessionParticipationLog NVARCHAR(MAX) '$.sessionParticipationLog' AS JSON) pl
        CROSS APPLY OPENJSON(pl.SessionParticipationLog)
        WITH (
            SessionId INT '$.sessionId',
            Attendance INT '$.attendance',
            Comments NVARCHAR(MAX) '$.comments',
            ScannedOn NVARCHAR(MAX) '$.scannedOn',
            IsByQrCode BIT '$.isByQrCode',
            JoinUrl NVARCHAR(MAX) '$.joinUrl'
        ) sl
        WHERE ISJSON(i.Participation_Log) = 1 AND pl.BatchId IS NOT NULL AND sl.SessionId IS NOT NULL;

        -- SessionParticipationLog (additional)
        INSERT INTO #SessionParticipationData
        SELECT i.Module_ID, i.User_Id,
               apl.BatchId, sl.SessionId, sl.Attendance, sl.Comments, sl.ScannedOn, sl.IsByQrCode, sl.JoinUrl, 2
        FROM inserted i
        CROSS APPLY OPENJSON(i.Participation_Log, '$.additionalParticipationLogs')
        WITH (BatchId INT '$.batchId', SessionParticipationLog NVARCHAR(MAX) '$.sessionParticipationLog' AS JSON) apl
        CROSS APPLY OPENJSON(apl.SessionParticipationLog)
        WITH (
            SessionId INT '$.sessionId',
            Attendance INT '$.attendance',
            Comments NVARCHAR(MAX) '$.comments',
            ScannedOn NVARCHAR(MAX) '$.scannedOn',
            IsByQrCode BIT '$.isByQrCode',
            JoinUrl NVARCHAR(MAX) '$.joinUrl'
        ) sl
        WHERE ISJSON(i.Participation_Log) = 1 AND apl.BatchId IS NOT NULL AND sl.SessionId IS NOT NULL;
    END;

    -----------------------------------------------------------------
    -- UPSERT Audience_Metadata
    -----------------------------------------------------------------
    UPDATE t
    SET t.Enrollment_Type = s.EnrollmentType,
        t.Participant_Mode = s.ParticipantMode,
        t.Webhook_Response = s.WebhookResponse,
        t.Updated_Date = GETDATE()
    FROM dbo.Module_Audience_Metadata t
    JOIN #AudienceMetadataData s
      ON t.Module_Id = s.Module_ID
     AND t.User_Id = s.User_Id
     AND ISNULL(t.Batch_Id,0) = ISNULL(s.BatchId,0);

    INSERT INTO dbo.Module_Audience_Metadata (Module_Id, User_Id, Batch_Id, Enrollment_Type, Participant_Mode, Webhook_Response)
    SELECT s.Module_ID, s.User_Id, s.BatchId, s.EnrollmentType, s.ParticipantMode, s.WebhookResponse
    FROM #AudienceMetadataData s
    LEFT JOIN dbo.Module_Audience_Metadata t
      ON t.Module_Id = s.Module_ID
     AND t.User_Id = s.User_Id
     AND ISNULL(t.Batch_Id,0) = ISNULL(s.BatchId,0)
    WHERE t.Module_Id IS NULL;

    -----------------------------------------------------------------
    -- UPSERT Participation_Log
    -----------------------------------------------------------------
    UPDATE t
    SET t.Attendance = s.Attendance,
        t.Comments = s.Comments,
        t.Scanned_On = s.ScannedOn,
        t.Is_By_QR_Code = s.IsByQrCode,
        t.Join_Url = s.JoinUrl,
        t.Updated_Date = GETDATE()
    FROM dbo.Module_Participation_Log t
    JOIN #ParticipationLogData s
      ON t.Module_Id = s.Module_ID
     AND t.User_Id = s.User_Id
     AND ISNULL(t.Batch_Id,0) = ISNULL(s.BatchId,0);

    INSERT INTO dbo.Module_Participation_Log (Module_Id, User_Id, Batch_Id, Attendance, Comments, Scanned_On, Is_By_QR_Code, Join_Url)
    SELECT s.Module_ID, s.User_Id, s.BatchId, s.Attendance, s.Comments, s.ScannedOn, s.IsByQrCode, s.JoinUrl
    FROM #ParticipationLogData s
    LEFT JOIN dbo.Module_Participation_Log t
      ON t.Module_Id = s.Module_ID
     AND t.User_Id = s.User_Id
     AND ISNULL(t.Batch_Id,0) = ISNULL(s.BatchId,0)
    WHERE t.Module_Id IS NULL;

    -----------------------------------------------------------------
    -- UPSERT SessionParticipationLog
    -----------------------------------------------------------------
    UPDATE t
    SET t.Attendance = s.Attendance,
        t.Comments = s.Comments,
        t.Scanned_On = s.ScannedOn,
        t.Is_By_QR_Code = s.IsByQrCode,
        t.Join_Url = s.JoinUrl,
        t.Updated_Date = GETDATE()
    FROM dbo.Module_Session_Participation_Log t
    JOIN #SessionParticipationData s
      ON t.Module_Id = s.Module_ID
     AND t.User_Id = s.User_Id
     AND ISNULL(t.Batch_Id,0) = ISNULL(s.BatchId,0)
     AND ISNULL(t.Session_Id,0) = ISNULL(s.SessionId,0);

    INSERT INTO dbo.Module_Session_Participation_Log (Module_Id, User_Id, Batch_Id, Session_Id, Attendance, Comments, Scanned_On, Is_By_QR_Code, Join_Url)
    SELECT s.Module_ID, s.User_Id, s.BatchId, s.SessionId, s.Attendance, s.Comments, s.ScannedOn, s.IsByQrCode, s.JoinUrl
    FROM #SessionParticipationData s
    LEFT JOIN dbo.Module_Session_Participation_Log t
      ON t.Module_Id = s.Module_ID
     AND t.User_Id = s.User_Id
     AND ISNULL(t.Batch_Id,0) = ISNULL(s.BatchId,0)
     AND ISNULL(t.Session_Id,0) = ISNULL(s.SessionId,0)
    WHERE t.Module_Id IS NULL;

	-----------------------------------------------------------------
    -- CleanUp if learner removed from the multi batch
    -----------------------------------------------------------------

    IF UPDATE(Audience_Metadata)
    BEGIN
        DELETE t
        FROM dbo.Module_Audience_Metadata t
        JOIN inserted i 
            ON i.Module_ID = t.Module_Id AND i.User_Id = t.User_Id
        WHERE NOT EXISTS (
            SELECT 1 FROM #AudienceMetadataData s
            WHERE s.Module_ID = t.Module_Id
                AND s.User_Id = t.User_Id
                AND ISNULL(s.BatchId,0) = ISNULL(t.Batch_Id,0)
        );
    END;

    IF UPDATE(Participation_Log)
    BEGIN
        DELETE t
        FROM dbo.Module_Participation_Log t
        JOIN inserted i 
            ON i.Module_ID = t.Module_Id AND i.User_Id = t.User_Id
        WHERE NOT EXISTS (
            SELECT 1 FROM #ParticipationLogData s
            WHERE s.Module_ID = t.Module_Id
                AND s.User_Id = t.User_Id
                AND ISNULL(s.BatchId,0) = ISNULL(t.Batch_Id,0)
        );
    
        DELETE t
        FROM dbo.Module_Session_Participation_Log t
        JOIN inserted i 
            ON i.Module_ID = t.Module_Id AND i.User_Id = t.User_Id
        WHERE NOT EXISTS (
            SELECT 1 FROM #SessionParticipationData s
            WHERE s.Module_ID = t.Module_Id
            AND s.User_Id = t.User_Id
            AND ISNULL(s.BatchId,0) = ISNULL(t.Batch_Id,0)
            AND ISNULL(s.SessionId,0) = ISNULL(t.Session_Id,0)
        );
    END;

END;


GO