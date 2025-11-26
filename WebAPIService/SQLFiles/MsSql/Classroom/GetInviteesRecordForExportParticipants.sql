-- DECLARE @moduleId INT = 12561;
-- DECLARE @batchId INT = 2394;
-- DECLARE @participantMode INT = 1;

SELECT
    User_Id,
    Module_ID,
    batch_Id,
    Participant_Mode AS ParticipantMode
FROM
    Module_Audience_Metadata
WHERE
    Module_Id = @moduleId
    AND Participant_Mode = @participantMode
    AND Batch_Id = @batchId;