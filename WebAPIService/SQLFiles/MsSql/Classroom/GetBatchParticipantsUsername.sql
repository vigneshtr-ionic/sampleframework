--  DECLARE @moduleId INT = 12561;
--  DECLARE @batchId INT = 2394;
--  DECLARE @participantMode INT = 1;

SELECT
    u.User_Name AS userName
FROM
    Module_Audience_Metadata mam
    INNER JOIN Users u ON u.User_Id = mam.User_Id
WHERE
    mam.Module_Id = @moduleId
    AND mam.Batch_Id = @batchId
    AND mam.Participant_Mode = @participantMode;