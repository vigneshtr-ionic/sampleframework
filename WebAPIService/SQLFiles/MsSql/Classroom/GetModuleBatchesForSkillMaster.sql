-- WebAPIService/SQLFiles/MsSql/Classroom/GetModuleBatchesOptimizedForSkillmaster.sql
DECLARE @batchAttachment INT = 7;

-- Create temp table for module IDs (following existing pattern)
DROP TABLE IF EXISTS #tblmoduleId;
CREATE TABLE #tblmoduleId (moduleId INT);
INSERT INTO #tblmoduleId VALUES (@moduleId);

-- Determine user permissions and get filtered batches in one go
WITH user_permissions AS (
    -- Get all permissions for this user on this module
    SELECT DISTINCT ur.User_Role_Permission_Id
    FROM User_Roles ur
    INNER JOIN Skill_Users_Mapping sum ON ur.User_Role_Name = sum.Skill_User_Role_Name
    INNER JOIN Modules m ON sum.Skill_ID = m.Skill_ID
    INNER JOIN #tblmoduleId tm ON m.Module_ID = tm.moduleId
    WHERE sum.User_Id = @userId 
        AND sum.User_Context_Id = 1 -- SKILLMASTER context
),
permission_analysis AS (
    -- Analyze permissions to determine user role
    SELECT 
        CASE 
            WHEN EXISTS (SELECT 1 FROM user_permissions WHERE User_Role_Permission_Id = 15) -- DELIVER_CLASSROOM_MODULES
                AND NOT EXISTS (SELECT 1 FROM user_permissions WHERE User_Role_Permission_Id IN (13, 14, 16)) -- ADD_CLASSROOM_MODULES, VIEW_CLASSROOM_MODULES, ADD_CLASSROOM_BATCHES
            THEN 'ONLY_INSTRUCTOR'
            WHEN EXISTS (SELECT 1 FROM user_permissions WHERE User_Role_Permission_Id = 16) -- ADD_CLASSROOM_BATCHES
                AND NOT EXISTS (SELECT 1 FROM user_permissions WHERE User_Role_Permission_Id IN (13, 14)) -- ADD_CLASSROOM_MODULES, VIEW_CLASSROOM_MODULES
            THEN 'BATCH_CREATOR'
			ELSE 'FULL_ACCESS'
        END AS userRole
),
filtered_batches AS (
    -- Get batches based on user permissions - replicating exact logic from original queries
    SELECT DISTINCT
        MB.Batch_Id AS batchId,
        MB.Batch_Status AS batchStatus,
        MB.Batch_Start_Date AS batchStartDate,
        MB.Batch_End_Date AS batchEndDate,
        MB.Module_Id AS moduleId,
        MB.Batch_MetaData AS batchMetaData,
        MB.Batch_Name AS batchName,
        MB.Created_By AS createdBy
    FROM Module_Batches MB
    INNER JOIN #tblmoduleId tm ON tm.moduleId = MB.Module_Id
    LEFT JOIN Module_Batch_Instructors MBI ON MB.Module_Id = MBI.Module_Id 
        AND MB.Batch_Id = MBI.Batch_Id
    CROSS JOIN permission_analysis pa
    WHERE (@excludeDraftBatches = 0 OR MB.Batch_Status != 1) -- Exclude drafts if requested
        AND (
            -- Full access users can see all batches
            pa.userRole = 'FULL_ACCESS'
            OR
            -- Batch creators can see batches they created OR where they are instructors (from original GetModuleBatchesForBatchCreator.sql)
            (pa.userRole = 'BATCH_CREATOR' AND (MB.Created_By = @userId OR MBI.Instructor_User_Id = @userId))
            OR
            -- Only instructors can only see batches where they are assigned as instructor (from original GetModuleBatchesForInstructor.sql)
            (pa.userRole = 'ONLY_INSTRUCTOR' AND MBI.Instructor_User_Id = @userId)
        )
)
SELECT 
    fb.batchId,
    fb.batchName,
    -- Handle timezone conversion in SQL
    CASE 
        WHEN fb.batchStartDate IS NOT NULL 
        THEN CAST(fb.batchStartDate AS DATETIME2) 
        ELSE NULL 
    END AS batchStartDate,
    fb.createdBy AS batchAuthorId,
    CASE 
        WHEN fb.batchEndDate IS NOT NULL 
        THEN CAST(fb.batchEndDate AS DATETIME2) 
        ELSE NULL 
    END AS batchEndDate,
    fb.batchMetaData,
    fb.batchStatus,
    fb.moduleId,
    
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
            AND MBI.Batch_Id = fb.batchId
        FOR JSON PATH
    ), '[]') AS batchInstructors,
    
    -- Aggregate sessions as JSON - without profile pics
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
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER )
            ) AS creator,
            
            -- Presenters information
            (
                SELECT
                    SI.Instructor_Id AS UserId,
                    SI.[Type] AS type,
                    CASE 
                        WHEN @isUserNameEncoded = 1 THEN NULL -- Keep encoded for encrypted DB
                        ELSE UP.User_Name 
                    END AS UserName,
                    CASE 
                        WHEN @isUserNameEncoded = 1 THEN NULL -- Don't expose email for encrypted DB
                        ELSE UP.Email 
                    END AS Email,
                    CASE 
                        WHEN @isUserNameEncoded = 1 THEN NULL -- Don't expose names for encrypted DB
                        ELSE UP.First_Name 
                    END AS FirstName,
                    CASE 
                        WHEN @isUserNameEncoded = 1 THEN NULL -- Don't expose names for encrypted DB
                        ELSE UP.Last_Name 
                    END AS LastName
                FROM Session_Instructors SI
                INNER JOIN Users UP ON UP.User_Id = SI.Instructor_Id
                WHERE SI.Session_Id = BS.Module_SessionRecord_Id
                FOR JSON PATH
            ) AS presenters
            
        FROM Batch_Sessions BS
        WHERE BS.Module_Id = @moduleId 
            AND BS.Batch_Id = fb.batchId
        ORDER BY BS.Session_Start_Date DESC
        FOR JSON PATH
    ), '[]') AS iltBatchSessions,
    
    -- Aggregate attachments as JSON with file URLs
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
            AND f.Attachment_Context_Id = fb.batchId
        FOR JSON PATH
    ), '[]') AS attachments

FROM filtered_batches fb
ORDER BY fb.batchStartDate DESC
OFFSET @skipCount ROWS
FETCH NEXT IIF(@fetchCount = 0, 1000000, @fetchCount) ROWS ONLY;

-- Cleanup
DROP TABLE IF EXISTS #tblmoduleId;