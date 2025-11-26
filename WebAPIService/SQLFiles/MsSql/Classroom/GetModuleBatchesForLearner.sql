-- WebAPIService/SQLFiles/MsSql/Classroom/GetModuleBatchesOptimizedForLearner.sql
DECLARE @batchAttachment INT = 7;

-- Get batches for learner context with enrollment check
WITH learner_batches AS (
    SELECT DISTINCT
        MB.Batch_Id AS batchId,
        MB.Batch_Status AS batchStatus,
        CASE 
            WHEN MB.Batch_Start_Date IS NOT NULL 
            THEN CAST(MB.Batch_Start_Date AS DATETIME2) 
            ELSE NULL 
        END AS batchStartDate,
        CASE 
            WHEN MB.Batch_End_Date IS NOT NULL 
            THEN CAST(MB.Batch_End_Date AS DATETIME2) 
            ELSE NULL 
        END AS batchEndDate,
        MB.Module_Id AS moduleId,
        MB.Batch_MetaData AS batchMetaData,
        MB.Batch_Name AS batchName,
        MB.Created_By AS createdBy
    FROM Module_Batches MB
    WHERE MB.Module_Id = @moduleId
        AND (@excludeDraftBatches = 0 OR MB.Batch_Status != 1)
        AND (
            -- For learners, check if they are enrolled in the batch
            EXISTS (
                SELECT 1 FROM Classroom_Module_Users CMU 
                WHERE CMU.Module_Id = @moduleId 
                    AND CMU.User_Id = @userId 
                    AND CMU.Batch_Id = MB.Batch_Id
            )
            OR
            -- Or if the batch is open for self-enrollment (if such logic exists)
            MB.Batch_Status = 2 -- Published batches
        )
)
SELECT 
    lb.batchId,
    lb.batchName,
    lb.batchStartDate,
    lb.createdBy AS batchAuthorId,
    lb.batchEndDate,
    lb.batchMetaData,
    lb.batchStatus,
    lb.moduleId,
    
    -- Aggregate instructors as JSON without profile URLs
    ISNULL((
        SELECT 
            MBI.Batch_Id AS batchId,
            MBI.Instructor_User_Id AS userId,
            MBI.Instructor_User_Id AS instructorId,
            U.User_Name AS userName,
            U.Display_Name AS instructorName,
            U.Email AS email,
            U.First_Name AS firstName,
            U.Last_Name AS lastName
        FROM Module_Batch_Instructors MBI
        INNER JOIN Users U ON MBI.Instructor_User_Id = U.User_Id
        WHERE MBI.Module_Id = @moduleId 
            AND MBI.Batch_Id = lb.batchId
        FOR JSON PATH
    ), '[]') AS batchInstructors,
    
    -- Aggregate sessions as JSON without profile pics
    ISNULL((
        SELECT 
            BS.Batch_Id AS batchId,
            BS.Module_Id AS moduleId,
            BS.Module_SessionRecord_Id AS moduleSessionRecordId,
            CASE 
                WHEN BS.Session_Start_Date IS NOT NULL 
                THEN CAST(BS.Session_Start_Date AS DATETIME2) 
                ELSE NULL 
            END AS sessionStartDate,
            CASE 
                WHEN BS.Session_End_Date IS NOT NULL 
                THEN CAST(BS.Session_End_Date AS DATETIME2) 
                ELSE NULL 
            END AS sessionEndDate,
            BS.Session_Name AS sessionName,
            BS.Session_metadata AS iltBatchSessionMeta,
            BS.Attendance_Sync_Type AS syncType,
            BS.Attendance_Sync_Status AS syncStatus,
            CASE 
                WHEN BS.Sync_Initiated_Time IS NOT NULL 
                THEN CAST(BS.Sync_Initiated_Time AS DATETIME2) 
                ELSE NULL 
            END AS syncInitiatedTime,
            CASE 
                WHEN BS.Sync_Completed_Time IS NOT NULL 
                THEN CAST(BS.Sync_Completed_Time AS DATETIME2) 
                ELSE NULL 
            END AS syncCompletedTime,
            CASE 
                WHEN BS.Attendance_Marked_On IS NOT NULL 
                THEN CAST(BS.Attendance_Marked_On AS DATETIME2) 
                ELSE NULL 
            END AS attendanceMarkedOn,
            (
                SELECT TOP 1
                    AMU.User_Name
                FROM Users AMU
                WHERE AMU.User_Id = BS.Attendance_Marked_By
            ) AS attendanceMarkedBy,
            
            -- Creator information without profile URL
             JSON_QUERY((
                SELECT
                    UC.User_Id AS UserId,
                    CASE 
                        WHEN @isUserNameEncoded = 1 THEN NULL 
                        ELSE UC.User_Name 
                    END AS UserName,
                    CASE 
                        WHEN @isUserNameEncoded = 1 THEN NULL
                        ELSE UC.Email 
                    END AS Email
                FROM Users UC
                WHERE UC.User_Id = BS.Created_By
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER
            )) AS creator,
            
            -- Presenters information without profile URLs
            (
                SELECT
                    SI.Instructor_Id AS UserId,
                    SI.[Type],
                    CASE 
                        WHEN @isUserNameEncoded = 1 THEN NULL
                        ELSE UP.User_Name 
                    END AS UserName,
                    CASE 
                        WHEN @isUserNameEncoded = 1 THEN NULL
                        ELSE UP.Email 
                    END AS Email,
                    CASE 
                        WHEN @isUserNameEncoded = 1 THEN NULL
                        ELSE UP.First_Name 
                    END AS FirstName,
                    CASE 
                        WHEN @isUserNameEncoded = 1 THEN NULL
                        ELSE UP.Last_Name 
                    END AS LastName
                FROM Session_Instructors SI
                INNER JOIN Users UP ON UP.User_Id = SI.Instructor_Id
                WHERE SI.Session_Id = BS.Module_SessionRecord_Id
                FOR JSON PATH
            ) AS presenters
            
        FROM Batch_Sessions BS
        WHERE BS.Module_Id = @moduleId 
            AND BS.Batch_Id = lb.batchId
        ORDER BY BS.Session_Start_Date DESC
        FOR JSON PATH
    ), '[]') AS iltBatchSessions,
    
    -- Aggregate attachments as JSON without baseUrl concatenation
    ISNULL((
        SELECT 
            f.Attachment_Context_Id AS attachmentContextId,
            f.Attachment_Context_Type AS attachmentContextType,
            f.Attachment_Id AS attachmentId,
            f.Orginal_File_Url AS fileUrl,
            f.File_Extn AS fileExtension,
            f.Attachment_MetaData AS attachmentMetaData,
            f.Is_Downloadable AS isDownloadable,
            CASE 
                WHEN f.Updated_On IS NOT NULL 
                THEN CAST(f.Updated_On AS DATETIME2) 
                ELSE NULL 
            END AS updatedOn,
            f.Uploaded_By AS uploadedBy
        FROM File_Attachments f
        WHERE f.Attachment_Context_Type = @batchAttachment
            AND f.Attachment_Context_Id = lb.batchId
        FOR JSON PATH
    ), '[]') AS attachments

FROM learner_batches lb
ORDER BY lb.batchStartDate DESC
OFFSET @skipCount ROWS
FETCH NEXT IIF(@fetchCount = 0, 1000000, @fetchCount) ROWS ONLY;