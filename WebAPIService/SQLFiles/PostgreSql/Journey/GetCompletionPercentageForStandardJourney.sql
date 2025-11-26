SELECT
    Learning_Items_Completed AS itemCompleted,
    Learning_Items_Count AS itemCount
FROM
    Journey_User_Summary
WHERE
    User_Id = @userId
    AND Journey_Id = @journeyId