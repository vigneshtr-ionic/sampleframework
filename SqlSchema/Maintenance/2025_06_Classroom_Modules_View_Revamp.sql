IF NOT EXISTS (
    SELECT * 
    FROM INFORMATION_SCHEMA.TABLES 
    WHERE TABLE_SCHEMA = 'dbo' 
    AND TABLE_NAME = 'Module_Audience_Metadata'
)
BEGIN
CREATE TABLE [dbo].[Module_Audience_Metadata] (
    [Id] BIGINT IDENTITY(1,1) PRIMARY KEY,
    [Module_Id] INT NOT NULL,
    [User_Id] INT NOT NULL,
    [Batch_Id] INT NULL,
    [Enrollment_Type] INT NULL,
    [Participant_Mode] INT NULL,
    [Webhook_Response] NVARCHAR(MAX) NULL,
    [Created_Date] DATETIME2 DEFAULT GETDATE(),
    [Updated_Date] DATETIME2 DEFAULT GETDATE(),
    
    INDEX IX_Module_Audience_Metadata_Module_User ([Module_Id], [User_Id]),
    INDEX IX_Module_Audience_Metadata_Batch ([Batch_Id])
);
END

IF NOT EXISTS (
    SELECT * 
    FROM INFORMATION_SCHEMA.TABLES 
    WHERE TABLE_SCHEMA = 'dbo' 
    AND TABLE_NAME = 'Module_Participation_Log'
)
BEGIN
CREATE TABLE [dbo].[Module_Participation_Log] (
    [Id] BIGINT IDENTITY(1,1) PRIMARY KEY,
    [Module_Id] INT NOT NULL,
    [User_Id] INT NOT NULL,
    [Batch_Id] INT NULL,
    [Attendance] INT NULL,
    [Comments] NVARCHAR(MAX) NULL,
    [Scanned_On] NVARCHAR(MAX) NULL,
    [Is_By_QR_Code] BIT NULL,
    [Join_Url] NVARCHAR(MAX) NULL,
    [Created_Date] DATETIME2 DEFAULT GETDATE(),
    [Updated_Date] DATETIME2 DEFAULT GETDATE(),
    
    INDEX IX_Module_Participation_Log_Module_User ([Module_Id], [User_Id]),
    INDEX IX_Module_Participation_Log_Batch ([Batch_Id])
);
END

IF NOT EXISTS (
    SELECT * 
    FROM INFORMATION_SCHEMA.TABLES 
    WHERE TABLE_SCHEMA = 'dbo' 
    AND TABLE_NAME = 'Module_Session_Participation_Log'
)
BEGIN
CREATE TABLE [dbo].[Module_Session_Participation_Log] (
    [Id] BIGINT IDENTITY(1,1) PRIMARY KEY,
    [Module_Id] INT NOT NULL,
    [User_Id] INT NOT NULL,
    [Batch_Id] INT NULL,
    [Session_Id] INT NULL,
    [Attendance] INT NULL,
    [Comments] NVARCHAR(MAX) NULL,
    [Scanned_On] NVARCHAR(MAX) NULL,
    [Is_By_QR_Code] BIT NULL,
    [Join_Url] NVARCHAR(MAX) NULL,
    [Created_Date] DATETIME2 DEFAULT GETDATE(),
    [Updated_Date] DATETIME2 DEFAULT GETDATE(),
    
    INDEX IX_Module_Session_Participation_Log_Module_User ([Module_Id], [User_Id]),
    INDEX IX_Module_Session_Participation_Log_Batch_Session ([Batch_Id], [Session_Id])
);
END


-- Populate Module_Audience_Metadata
INSERT INTO [dbo].[Module_Audience_Metadata] (Module_Id, User_Id, Batch_Id, Enrollment_Type, Participant_Mode, Webhook_Response)
SELECT DISTINCT
    ma.Module_ID,
    ma.User_Id,
    CAST(JSON_VALUE(ma.Audience_Metadata, '$.batchId') AS INT) as Batch_Id,
    CAST(JSON_VALUE(ma.Audience_Metadata, '$.enrollmentType') AS INT) as Enrollment_Type,
    CAST(JSON_VALUE(ma.Audience_Metadata, '$.participantMode') AS INT) as Participant_Mode,
    JSON_VALUE(ma.Audience_Metadata, '$.webhookResponse') as Webhook_Response
FROM module_audiences ma
WHERE ISJSON(ma.Audience_Metadata) = 1
    AND JSON_VALUE(ma.Audience_Metadata, '$.batchId') IS NOT NULL

UNION

SELECT DISTINCT
    ma.Module_ID,
    ma.User_Id,
    additionalBatch.batchId,
    additionalBatch.enrollmentType,
    additionalBatch.participantMode,
    additionalBatch.webhookResponse
FROM module_audiences ma
CROSS APPLY OPENJSON(ma.Audience_Metadata, '$.additionalBatches')
WITH (
    enrollmentType INT '$.enrollmentType',
    participantMode INT '$.participantMode',
    batchId INT '$.batchId',
    webhookResponse NVARCHAR(MAX) '$.webhookResponse'
) as additionalBatch
WHERE ISJSON(ma.Audience_Metadata) = 1;


-- Populate Module_Participation_Log
INSERT INTO [dbo].[Module_Participation_Log] (Module_Id, User_Id, Batch_Id, Attendance, Comments, Scanned_On, Is_By_QR_Code, Join_Url)
SELECT DISTINCT 
    ma.Module_ID, 
    ma.User_Id, 
    Batch_Id, 
    Attendance, 
    Comments,
    Scanned_On,
    Is_By_QR_Code,
    Join_Url
FROM (
    -- Get data from outer level
    SELECT 
        ma.Module_ID,
        ma.User_Id,
        CAST(JSON_VALUE(ma.Participation_Log, '$.batchId') AS INT) as Batch_Id,
        CAST(JSON_VALUE(ma.Participation_Log, '$.attendance') AS INT) as Attendance,
        JSON_VALUE(ma.Participation_Log, '$.comments') as Comments,
        JSON_VALUE(ma.Participation_Log, '$.scannedOn') as Scanned_On,
        CAST(JSON_VALUE(ma.Participation_Log, '$.isByQrCode') AS BIT) as Is_By_QR_Code,
        JSON_VALUE(ma.Participation_Log, '$.joinUrl') as Join_Url
    FROM module_audiences ma
    WHERE ISJSON(ma.Participation_Log) = 1 
        AND JSON_VALUE(ma.Participation_Log, '$.batchId') IS NOT NULL
    
    UNION ALL
    
    -- Get data from additionalParticipationLogs array
    SELECT 
        ma.Module_ID,
        ma.User_Id,
        CAST(JSON_VALUE(apl.value, '$.batchId') AS INT) as Batch_Id,
        CAST(JSON_VALUE(apl.value, '$.attendance') AS INT) as Attendance,
        ISNULL(JSON_VALUE(apl.value, '$.comments'), '') as Comments,
        JSON_VALUE(apl.value, '$.scannedOn') as Scanned_On,
        CAST(JSON_VALUE(apl.value, '$.isByQrCode') AS BIT) as Is_By_QR_Code,
        JSON_VALUE(apl.value, '$.joinUrl') as Join_Url
    FROM module_audiences ma
    CROSS APPLY OPENJSON(ma.Participation_Log, '$.additionalParticipationLogs') apl
    WHERE ISJSON(ma.Participation_Log) = 1 
        AND JSON_VALUE(apl.value, '$.batchId') IS NOT NULL
) ma;

-- Populate Module_Session_Participation_Log
INSERT INTO [dbo].[Module_Session_Participation_Log] (Module_Id, User_Id, Batch_Id, Session_Id, Attendance, Comments, Scanned_On, Is_By_QR_Code, Join_Url)
SELECT DISTINCT
    ma.Module_ID,
    ma.User_Id,
    CAST(JSON_VALUE(ma.Participation_Log, '$.batchId') AS INT) as Batch_Id,
    sessionLog.sessionId,
    sessionLog.attendance,
    sessionLog.comments,
    sessionLog.scannedOn,
    sessionLog.isByQrCode,
    sessionLog.joinUrl
FROM module_audiences ma
CROSS APPLY OPENJSON(JSON_QUERY(ma.Participation_Log, '$.sessionParticipationLog'))
WITH (
    attendance INT '$.attendance',
    comments NVARCHAR(MAX) '$.comments',
    sessionId INT '$.sessionId',
    scannedOn NVARCHAR(MAX) '$.scannedOn',
    isByQrCode BIT '$.isByQrCode',
    joinUrl NVARCHAR(MAX) '$.joinUrl'
) as sessionLog
WHERE ISJSON(ma.Participation_Log) = 1
    AND JSON_QUERY(ma.Participation_Log, '$.sessionParticipationLog') IS NOT NULL
    AND JSON_QUERY(ma.Participation_Log, '$.sessionParticipationLog') != '[]'

UNION

SELECT DISTINCT
    ma.Module_ID,
    ma.User_Id,
    additionalLog.batchId,
    sessionLog.sessionId,
    sessionLog.attendance,
    sessionLog.comments,
    sessionLog.scannedOn,
    sessionLog.isByQrCode,
    sessionLog.joinUrl
FROM module_audiences ma
CROSS APPLY OPENJSON(ma.Participation_Log, '$.additionalParticipationLogs')
WITH (
    batchId INT '$.batchId',
    sessionParticipationLog NVARCHAR(MAX) '$.sessionParticipationLog' AS JSON
) as additionalLog
CROSS APPLY OPENJSON(additionalLog.sessionParticipationLog)
WITH (
    attendance INT '$.attendance',
    comments NVARCHAR(MAX) '$.comments',
    sessionId INT '$.sessionId',
    scannedOn NVARCHAR(MAX) '$.scannedOn',
    isByQrCode BIT '$.isByQrCode',
    joinUrl NVARCHAR(MAX) '$.joinUrl'
) as sessionLog
WHERE ISJSON(ma.Participation_Log) = 1
    AND additionalLog.sessionParticipationLog IS NOT NULL
    AND additionalLog.sessionParticipationLog != '[]';

GO