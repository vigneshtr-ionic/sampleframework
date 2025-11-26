WITH check_activity AS (
    SELECT 
        CASE 
            WHEN EXISTS (
                SELECT 1 
                FROM Module_Activities_Mapping 
                WHERE Module_Id = (SELECT Module_Id FROM Module_Activities_Mapping WHERE Activity_ID = eventEntityId) 
                AND Mapping_Meta_Data->>'groupId' = (SELECT Mapping_Meta_Data->>'groupId' FROM Module_Activities_Mapping WHERE Activity_ID = eventEntityId) 
                AND Activity_ID <> eventEntityId
            ) THEN TRUE
            ELSE FALSE
        END AS isAlreadyExists
),
check_leaderboard AS (
    SELECT 
        CASE 
            WHEN EXISTS (
                SELECT 1 
                FROM Leaderboard_Log 
                WHERE EXISTS (
                    SELECT 1 
                    FROM check_activity 
                    WHERE isAlreadyExists = TRUE
                ) 
                AND User_Id = userId 
                AND Event_Identifier = eventIdentifier
            ) THEN TRUE
            ELSE FALSE
        END
)
SELECT * FROM check_leaderboard;
