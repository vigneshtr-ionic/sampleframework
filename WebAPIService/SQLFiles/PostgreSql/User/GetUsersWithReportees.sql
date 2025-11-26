WITH UserIds AS (
    SELECT 
        UNNEST(string_to_array(@userIds, ','))::INT AS Manager_Id
),

ManagerIdsToDelete AS (
    SELECT DISTINCT 
        ui.Manager_Id,
        um.Manager_Type_Id
    FROM 
        UserIds ui
    JOIN 
        User_Managers um ON ui.Manager_Id = um.Manager_Id
),

Reportees AS (
    SELECT
        mid.Manager_Id AS ManagerId,
        mid.Manager_Type_Id AS ManagerTypeId,
        (
            SELECT STRING_AGG(outerManager.User_Id::TEXT, ',') 
            FROM User_Managers outerManager 
            JOIN Users u ON outerManager.User_Id = u.User_Id 
            WHERE 
                u.User_Status <> 2
                AND outerManager.Manager_Id = mid.Manager_Id
                AND NOT EXISTS (
                    SELECT 1 FROM User_Managers
                    WHERE
                        User_Id = outerManager.User_Id
                        AND Manager_Type_Id = outerManager.Manager_Type_Id
                        AND Manager_Id <> mid.Manager_Id
                )
                AND outerManager.Manager_Id NOT IN (
                    SELECT Manager_Id FROM ManagerIdsToDelete
                    WHERE
                        Manager_Id <> outerManager.Manager_Id AND Manager_Type_Id = outerManager.Manager_Type_Id
                )
        ) AS ReporteesWithOnlyThisManagerOrIncomingManager
    FROM
        ManagerIdsToDelete mid
    WHERE
        EXISTS (
            SELECT 1 FROM User_Managers outerManager
            JOIN Users u ON outerManager.User_Id = u.User_Id 
            WHERE 
                u.User_Status <> 2
                AND outerManager.Manager_Id = mid.Manager_Id
                AND NOT EXISTS (
                    SELECT 1 FROM User_Managers
                    WHERE
                        User_Id = outerManager.User_Id
                        AND Manager_Type_Id = outerManager.Manager_Type_Id
                        AND Manager_Id <> mid.Manager_Id
                )
                AND outerManager.Manager_Id NOT IN (
                    SELECT Manager_Id FROM ManagerIdsToDelete
                    WHERE
                        Manager_Id <> outerManager.Manager_Id AND Manager_Type_Id = outerManager.Manager_Type_Id
                )
        )
)

SELECT * FROM Reportees;
