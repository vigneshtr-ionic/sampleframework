--  DECLARE @moduleId INT = 12561;
DECLARE @classroom INT = 4;

SELECT
    M.Module_Id AS Module_Id,
    mam.User_Id AS User_Id,
    mam.Batch_Id AS batch_id,
    mam.Participant_Mode AS Batch_User_Status
FROM
    Module_Audience_Metadata mam
    INNER JOIN Modules M ON M.Module_ID = mam.Module_Id
WHERE
    M.Module_Type = @classroom
    AND M.Module_ID = @moduleId;