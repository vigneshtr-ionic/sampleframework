--  DECLARE @moduleId INT = 12561;
--  DECLARE @batchId INT = 2392;
--  DECLARE @nominationStatus INT = 0;
--  DECLARE @nominationInviteStatus INT = 1;

SELECT DISTINCT 
    MNI.User_Id,
    MNI.Module_Id
FROM Module_Nomination_Invitees MNI
    LEFT JOIN Module_Audience_Metadata MAM ON 
        MNI.User_Id = MAM.User_Id 
        AND MNI.Module_Id = MAM.Module_Id
        AND MAM.Batch_Id = @batchId
WHERE MNI.Module_Id = @moduleId
    AND MNI.User_Status = @nominationStatus
    AND MNI.Batch_Id = @batchId
    AND (
        @nominationStatus = CAST(@nominationInviteStatus AS INT)
        OR MAM.User_Id IS NULL  
    );