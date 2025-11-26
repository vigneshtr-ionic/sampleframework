DELETE FROM
    Journey_User_Summary
WHERE
    Journey_Id = @journeyId;
DELETE FROM
    Journey_Mandatory_Learning
WHERE
    Journey_Id = @journeyId;