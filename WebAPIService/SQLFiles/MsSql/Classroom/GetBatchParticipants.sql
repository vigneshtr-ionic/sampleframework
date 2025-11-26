CREATE TABLE #batchIds
(
    batchId INT
)
INSERT INTO
    #batchIds
SELECT
    value
FROM
    openjson(@batchIds)
    
SELECT   
	DISTINCT
    MAM.Batch_Id AS BatchId,
    MAM.Participant_Mode AS EnrollmentMode,
    MAM.User_Id AS UserId
FROM Module_Audience_Metadata MAM
INNER JOIN #batchIds BL ON BL.batchId = MAM.Batch_Id 
WHERE MAM.Module_Id = @moduleId
  AND MAM.Batch_Id IS NOT NULL