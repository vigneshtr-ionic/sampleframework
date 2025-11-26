SELECT
    user_Id AS userId,
    Started_On AS startedOn
FROM
    Journey_User_Summary JUS
    INNER JOIN (
        SELECT
            value
        FROM
            OPENJSON(@userIds)
    ) AS u ON u.value = JUS.User_Id
WHERE
    JUS.journey_Id = @journeyId