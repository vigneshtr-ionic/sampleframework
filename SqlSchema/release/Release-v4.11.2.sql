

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
--declare @userId INT = 104541;
--declare @moduleId INT = 2573;
--declare @fetchCount INT = 5;
--declare @offset INT = 0;
--declare @filter INT = 1; -- 1 - ALL, 2 - Enrolled Modules
--declare @sortOrder NVARCHAR(10) = 'asc';
--declare @batchIds NVARCHAR(MAX) = null;
--declare @sortColumn NVARCHAR(MAX) = 'batchName';
--declare @includeCompletedBatch BIT = 0;
--declare @searchText NVARCHAR(MAX) = null;

--DROP TABLE IF EXISTS #userBatches
--DROP TABLE IF EXISTS #batchesList
--DROP TABLE IF EXISTS #tblfilterBatches
--DROP TABLE IF EXISTS #approvalRules

-- Create necessary tables
CREATE TABLE #userBatches
(
    batchId INT
);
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
    batchAttachmentsJson NVARCHAR(MAX),
    availableSeatsCount INT,
    waitlistSeatsCount INT
);
CREATE TABLE #tblBatchSeats
(
    batchId INT,
    availableSeatsCount INT,
    availableWaitlistCount INT
);
CREATE TABLE #approvalRules
(
    minThreshold FLOAT,
    maxThreshold FLOAT,
    levels INT
);
-- Step 1: Fetch module batches with pagination
DECLARE @Query NVARCHAR(MAX);
DECLARE @totalCountQuery NVARCHAR(MAX);
DECLARE @audiencesQuery NVARCHAR(MAX);

SET @audiencesQuery = '';
-- Populate #userBatches only if @filter = 2 or @includeCompletedBatch = 0
IF @filter = 2 OR @includeCompletedBatch = 0
BEGIN
    INSERT INTO #userBatches
    SELECT batchId
    FROM Module_Audiences
    CROSS APPLY (
        SELECT Audience_Batch_Id AS batchId
        UNION ALL
        SELECT batchId FROM OPENJSON(Audience_metadata, '$.additionalBatches')
        WITH (batchId INT '$.batchId')
    ) AS mbt
    WHERE Module_ID = @moduleId AND User_Id = @userId;
END
 
-- Optional batch filtering based on input
DECLARE @isBatchFilter BIT = 0;
IF @batchIds IS NOT NULL
BEGIN
    CREATE TABLE #tblfilterBatches
    (
        batchId INT
    );
    INSERT INTO #tblfilterBatches
    SELECT value FROM string_split(@batchIds, ',');
   
    IF EXISTS(SELECT TOP 1 batchId FROM #tblfilterBatches)
        SET @isBatchFilter = 1;
END

IF @filter = 3
SET @totalCountQuery = 'SELECT count(1)
from Module_Batches mb where mb.module_Id ='+ CAST(@moduleId as NVARCHAR(100)) +
CASE WHEN @searchText IS NOT NULL OR @searchText <> ''
	THEN
		' and mb.Batch_Name like(''%'+@searchText+'%'')'
	ELSE ''
END
ELSE
BEGIN
	SET @totalCountQuery = 'SELECT count(1)
	from Module_Batches mb
	'+ IIF((@filter = 2), ' JOIN #userBatches on mb.Batch_Id = #userBatches.batchId ','') +'
	'+IIF(@filter = 3,'LEFT JOIN #tblBatchSeats on mb.Batch_Id = #tblBatchSeats.batchId ',' ')+'
	' + IIF(@includeCompletedBatch = 0 AND @filter <> 2, ' LEFT JOIN #userBatches on mb.Batch_Id = #userBatches.batchId ', '') + '
	'+IIF(@isBatchFilter = 1, 'INNER JOIN #tblfilterBatches on mb.Batch_Id = #tblfilterBatches.batchId','')+'
	WHERE mb.Batch_Status <> 1
	' + IIF(@includeCompletedBatch = 0 AND @filter <> 2, ' AND (mb.Batch_Id = #userBatches.batchId OR mb.Batch_Status <> 3) ', '') + '
	AND mb.Module_Id = '+ CAST(@moduleId as NVARCHAR(100))  +
	IIF(@filter = 3, ' AND #userBatches.batchId IS NULL AND (#tblBatchSeats.availableSeatsCount <> 0 OR #tblBatchSeats.availableWaitlistCount <> 0)
	AND CAST(JSON_VALUE(mb.Batch_MetaData,''$.registrationClosingDate'') as DATETIME)  > GETUTCDATE() ','') +
	CASE WHEN @searchText IS NOT NULL OR @searchText <> ''
		THEN ' and mb.Batch_Name like(''%'+@searchText+'%'')'
		ELSE ''
	END

END
EXEC(@totalCountQuery);


SET @Query = 'SELECT
    mb.Batch_Id AS batchId,
    mb.Batch_Name AS batchName,
    mb.Batch_Start_Date AS batchStartDate,
    mb.Batch_End_Date AS batchEndDate,
    mb.Batch_MetaData AS batchMetaData,
    mb.Batch_Status AS batchStatus,
    mb.Created_By AS batchAuthorId,
    mb.Module_Id AS moduleId,
    (
        SELECT Batch_Id AS batchId, Session_Start_Date AS sessionStartDate, Session_End_Date AS sessionEndDate
        FROM Batch_Sessions WHERE Batch_Id = mb.Batch_Id FOR JSON PATH
    ) AS batchSessionsJson,
    (
        SELECT fa.Orginal_File_Url AS fileUrl, fa.Attachment_Id AS attachmentId
        FROM File_Attachments AS fa
        WHERE (fa.Attachment_Context_Id = mb.Module_Id AND fa.Attachment_Context_Type = 8)
            OR (fa.Attachment_Context_Id = mb.Batch_Id AND fa.Attachment_Context_Type = 7)
        FOR JSON PATH
    ) AS batchAttachmentsJson,0,0
FROM Module_Batches mb
' + CASE WHEN @filter = 2 THEN 'JOIN #userBatches ON mb.Batch_Id = #userBatches.batchId' ELSE '' END + '
' + CASE WHEN @isBatchFilter = 1 THEN 'INNER JOIN #tblfilterBatches ON mb.Batch_Id = #tblfilterBatches.batchId' ELSE '' END + '
WHERE mb.Module_Id = ' + CAST(@moduleId AS NVARCHAR(100)) + '
AND mb.Batch_Status <> 1 ' +
CASE
    WHEN @includeCompletedBatch = 0 AND @filter <> 2 THEN
    'AND (mb.Batch_Status <> 3 OR mb.Batch_Id IN (SELECT batchId FROM #userBatches))'
    ELSE ''
END + '
' + CASE
    WHEN @searchText IS NOT NULL THEN
    'AND mb.Batch_Name LIKE ''%' + @searchText + '%'''
    ELSE ''
END + '
ORDER BY ' +
CASE
    WHEN @sortColumn = 'batchName' THEN 'mb.Batch_Name'
    WHEN @sortColumn = 'batchStartDate' THEN 'mb.Batch_Start_Date'
    WHEN @sortColumn = 'batchEndDate' THEN 'mb.Batch_End_Date'
    ELSE 'mb.Batch_Id'
END + ' ' + @sortOrder + '
OFFSET ' + CAST(@offset AS NVARCHAR(100)) + ' ROWS FETCH NEXT ' + CAST(@fetchCount AS NVARCHAR(100)) + ' ROWS ONLY';

INSERT INTO #batchesList
EXEC(@Query);

 -- Step 2: Fetch available seats for the batches retrieved
INSERT INTO #tblBatchSeats
SELECT mb.Batch_Id,
    CASE WHEN CAST(JSON_VALUE(mb.Batch_MetaData, '$.capacity') AS INT) = 0 THEN -1
         ELSE ABS(COUNT(CASE WHEN bat.participantMode = 1 THEN bat.batchId ELSE NULL END)
                 - CAST(JSON_VALUE(mb.Batch_MetaData, '$.capacity') AS INT))
    END AS availableSeatsCount,
    CASE WHEN CAST(JSON_VALUE(mb.Batch_MetaData, '$.allowWaitList') AS BIT) = 0 THEN 0
         WHEN CAST(JSON_VALUE(mb.Batch_MetaData, '$.waitlistCapacity') AS INT) = 0 THEN -1
         ELSE ABS(COUNT(CASE WHEN bat.participantMode = 2 THEN bat.batchId ELSE NULL END)
                 - CAST(JSON_VALUE(mb.Batch_MetaData, '$.waitlistCapacity') AS INT))
    END AS availableWaitlistCount
FROM Module_Batches mb
LEFT JOIN Module_Audiences ma ON ma.Module_ID = mb.Module_Id
OUTER APPLY (
    SELECT batchId, participantMode FROM OPENJSON(ma.Audience_Metadata)
    WITH (
        batchId INT '$.batchId',
        participantMode INT '$.participantMode'
    )
    WHERE batchId = mb.Batch_Id
    UNION
    SELECT batchId, participantMode FROM OPENJSON(ma.Audience_Metadata, '$.additionalBatches')
    WITH (
        batchId INT '$.batchId',
        participantMode INT '$.participantMode'
    )
    WHERE batchId = mb.Batch_Id
) bat
WHERE mb.Batch_Id IN (SELECT batchId FROM #batchesList)
GROUP BY mb.Batch_Id, mb.Batch_MetaData;

 -- Step 3: Fetch approval rules
INSERT INTO #approvalRules
SELECT minThreshold, maxThreshold, levels
FROM Application_Settings
CROSS APPLY OPENJSON(JSON_QUERY(Setting_Value, '$.classroomModuleConfig.approvalRules'))
WITH (
    minThreshold FLOAT,
    maxThreshold FLOAT,
    levels INT
)
WHERE Setting_Id = 44;

-- Final batch output
SELECT
    bl.batchId,
    bl.batchName,
    bl.batchStartDate,
    bl.batchEndDate,
    bl.batchMetaData,
    bl.batchStatus,
    u.Display_Name AS batchAuthorName,
    bl.moduleId,
    bl.batchSessionsJson,
    bl.batchAttachmentsJson,
    ts.availableSeatsCount,
    ts.availableWaitlistCount
FROM #batchesList bl
INNER JOIN Users u ON bl.batchAuthorId = u.User_Id
LEFT JOIN #tblBatchSeats ts ON bl.batchId = ts.batchId;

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
 
EXEC(@audiencesQuery);


INSERT INTO #approvalRules
SELECT minThreshold, maxThreshold, levels FROM Application_Settings
CROSS APPLY openjson(JSON_QUERY(Setting_Value, '$.classroomModuleConfig.approvalRules'))
WITH (
	minThreshold float,
	maxThreshold float,
	levels int
)
WHERE Setting_Id = 44

;WITH cteIltRequestLog AS
(
   SELECT top 1 *
   FROM ILT_Request_Log where User_Id = @userId ORDER BY Updated_On DESC
)


SELECT 
	mb.BatchId,
	min(IIF(Event_Type = 1 or (Event_Type = 2 and cte.Level < a.levels), 1, 0)) as isApprovalPending
FROM #batchesList mb
JOIN #approvalRules a on
(JSON_VALUE(batchMetaData, '$.costperlearner') >= a.minThreshold and JSON_VALUE(batchMetaData, '$.costperlearner') <= a.maxThreshold)
LEFT JOIN cteIltRequestLog cte
ON cte.Batch_Id = mb.BatchId
WHERE mb.ModuleId = @moduleId
AND cte.User_Id IS NOT NULL
GROUP BY mb.batchId
END

GO
---- End of Script 1
