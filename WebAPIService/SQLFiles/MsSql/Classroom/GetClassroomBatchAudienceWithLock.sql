--  DECLARE @moduleId INT = 36122;
--  DECLARE @batchId INT = 21984;

SELECT 
    mam.Module_Id,
    mam.User_Id,
    mam.Batch_Id,
    COALESCE(mam.Participant_Mode, 0) AS Batch_user_status
FROM 
    -- row-level locking for consistency
    Module_Audience_Metadata mam WITH (UPDLOCK, ROWLOCK, HOLDLOCK)
INNER JOIN 
    Modules m ON m.Module_ID = mam.Module_Id
WHERE 
    mam.Module_Id = @moduleId
    AND mam.Batch_Id = @batchId
    AND m.Module_Type = 4  -- Filter for classroom modules only