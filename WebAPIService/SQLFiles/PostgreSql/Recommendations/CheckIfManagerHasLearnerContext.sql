WITH constants AS (
    SELECT 1 AS learner
)
SELECT 
    um.Manager_Id AS managerId
FROM 
    User_Managers um
    INNER JOIN Users u ON um.User_Id = u.User_Id
WHERE 
    um.User_Id = @userId
    AND Manager_Type_Id = 1
    AND EXISTS (
        SELECT 1
        FROM jsonb_array_elements_text(u.User_Contexts::jsonb) AS context(value)
        WHERE value::int = (SELECT learner FROM constants)
    );