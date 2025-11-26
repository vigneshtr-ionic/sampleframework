SELECT
    MAM.User_Id AS userId,
    COALESCE(MAM.Participant_Mode, 0) AS Batch_user_status,
    U.Email AS email,
    U.First_Name AS firstName,
    U.Last_Name AS lastName
FROM
    Module_Audience_Metadata MAM
    LEFT JOIN Users U ON MAM.User_Id = u.User_Id
    WHERE MAM.Module_Id = @moduleId AND MAM.Batch_Id = @batchId