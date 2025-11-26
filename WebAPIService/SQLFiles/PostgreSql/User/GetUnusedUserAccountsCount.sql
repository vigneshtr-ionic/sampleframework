SELECT
    COUNT(U.User_Id)
FROM
    Users U
    LEFT JOIN User_Sessions US ON US.User_Id = U.User_Id
WHERE
    US.User_Id IS NULL;