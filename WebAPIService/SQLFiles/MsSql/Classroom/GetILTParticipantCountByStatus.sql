-- DECLARE @moduleId INT = 10682;
-- DECLARE @batchId INT = 334;
-- DECLARE @participantMode INT = 1;

SELECT 
    COUNT(DISTINCT mam.User_Id)
FROM 
    Module_Audience_Metadata mam
WHERE 
    mam.Module_Id = @moduleId
    AND mam.Batch_Id = @batchId
    AND mam.Participant_Mode = @participantMode;