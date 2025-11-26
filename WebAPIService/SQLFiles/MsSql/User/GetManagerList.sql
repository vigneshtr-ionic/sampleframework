WITH q AS (
    SELECT
        *
    FROM
        User_Managers
    WHERE
        Manager_Id = @userId
        AND Manager_Type_Id = @managerTypeId
    UNION
    ALL
    SELECT
        m.*
    FROM
        User_Managers m
        JOIN q ON m.Manager_Id = q.User_Id
    WHERE
        m.Manager_Type_id = @managerTypeId
)
SELECT
    DISTINCT User_Id AS userId,
    Manager_Id AS managerId,
    Manager_Type_Id AS managerTypeId
FROM
    q