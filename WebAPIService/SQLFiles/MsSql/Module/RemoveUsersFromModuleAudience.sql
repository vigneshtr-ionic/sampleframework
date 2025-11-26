DELETE MA
FROM
    Module_Audiences MA
    JOIN (
        SELECT
            value
        FROM
            OPENJSON(@userIds)
    ) AS Users ON MA.User_Id = Users.value
WHERE
    MA.Module_Id = @moduleId