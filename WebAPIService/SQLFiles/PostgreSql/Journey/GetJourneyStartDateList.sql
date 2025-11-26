SELECT
    JUS.user_Id AS userId,
    JUS.Started_On AS startedOn
FROM
    Journey_User_Summary JUS
    INNER JOIN json_array_elements_text(@userIds) AS u ON u.value::int = JUS.user_Id
WHERE
    JUS.journey_Id = @journeyId;