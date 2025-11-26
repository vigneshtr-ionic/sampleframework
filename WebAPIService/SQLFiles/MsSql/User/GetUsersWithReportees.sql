DROP TABLE IF EXISTS #tblManagerIdsToDelete

CREATE TABLE #tblManagerIdsToDelete
(
Manager_Id INT,
Manager_Type_Id INT
);

INSERT INTO #tblManagerIdsToDelete 
SELECT DISTINCT value,Manager_Type_Id FROM STRING_SPLIT(@userIds, ',')
INNER JOIN User_Managers ON value = Manager_Id

SELECT
Manager_Id AS ManagerId,
Manager_Type_Id AS ManagerTypeId,
(
    SELECT STRING_AGG(CAST(outerManager.User_Id AS NVARCHAR(MAX)), ',') FROM User_Managers outerManager 
    JOIN Users u 
    ON outerManager.User_Id = u.User_Id 
    WHERE 
    u.User_Status <> 2
    AND
    Manager_Id =  #tblManagerIdsToDelete.Manager_Id
    AND
    NOT EXISTS
    (
        SELECT 1 FROM User_Managers
        WHERE
        User_Id = outerManager.User_Id
        AND Manager_Type_Id = outerManager.Manager_Type_Id
        AND Manager_Id <> #tblManagerIdsToDelete.Manager_Id
    )
    AND
    Manager_Id NOT IN
    (
        SELECT Manager_Id FROM #tblManagerIdsToDelete
        WHERE
        Manager_Id <> outerManager.Manager_Id AND Manager_Type_Id = outerManager.Manager_Type_Id
    )
) ReporteesWithOnlyThisManagerOrIncomingManager
FROM
#tblManagerIdsToDelete
WHERE
EXISTS
(
    SELECT 1 FROM User_Managers outerManager
    JOIN Users u 
    ON outerManager.User_Id = u.User_Id 
    WHERE 
    u.User_Status <> 2
    AND
    Manager_Id = #tblManagerIdsToDelete.Manager_Id
    AND
    NOT EXISTS
    (
    SELECT 1 FROM User_Managers
    WHERE
    User_Id = outerManager.User_Id
    AND Manager_Type_Id = outerManager.Manager_Type_Id
    AND Manager_Id <> #tblManagerIdsToDelete.Manager_Id
    )
    AND
    Manager_Id NOT IN
    (
    SELECT Manager_Id FROM #tblManagerIdsToDelete
    WHERE
    Manager_Id <> outerManager.Manager_Id AND Manager_Type_Id = outerManager.Manager_Type_Id
    )
)