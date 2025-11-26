SELECT
    CASE
        WHEN (
            SELECT Count(User_Role_Permission_Id)
            FROM User_Product_Permissions
            WHERE User_Role_Permission_Id = @journeyPermission
            AND User_Id = @userId
        ) > 0 OR (
            SELECT Count(Journey_Id)
            FROM Learner_Journeys
            WHERE Created_By = @userId
            AND Journey_Id = @journeyId
        ) > 0 THEN TRUE
        ELSE FALSE
    END AS canUserAccessJourney;