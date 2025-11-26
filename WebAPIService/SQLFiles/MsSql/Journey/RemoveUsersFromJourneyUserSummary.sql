DELETE jus
FROM
    Journey_User_Summary jus
    LEFT JOIN Journey_Users ju ON jus.Journey_Id = ju.Journey_Id
    AND jus.User_Id = ju.User_Id
WHERE
    jus.Journey_Id = @journeyId
    AND ju.User_Id IS NULL