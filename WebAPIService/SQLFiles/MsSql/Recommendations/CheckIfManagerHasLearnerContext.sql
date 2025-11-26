DROP TABLE IF EXISTS #tmpManagerDetails;
DECLARE @learner INT = 2;
CREATE TABLE #tmpManagerDetails (
    managerId INT,
    hasLearnerContext BIT
);

INSERT INTO #tmpManagerDetails
SELECT 
    Manager_Id,
    CASE 
        WHEN EXISTS (SELECT Value FROM OPENJSON(User_Contexts, '$') WHERE value = @learner) 
        THEN 1 
        ELSE 0 
    END
FROM 
    User_Managers um
    INNER JOIN Users u ON um.User_Id = u.User_Id
WHERE 
    um.User_Id = @userId 
    AND Manager_Type_Id = 1;

SELECT 
    managerId 
FROM 
    #tmpManagerDetails 
WHERE 
    hasLearnerContext = 1;