WITH points_cte AS (
    SELECT 
        COALESCE(Points, 0) AS points
    FROM 
        Leaderboard_Points_Overrides
    WHERE 
        Event_Entity_Id = @journeyId
        AND Event_Name = 'journeyCompletion'
    ORDER BY 
        Points DESC
    LIMIT 1
),
constants AS (
	SELECT 18 AS leaderboardConfiguration
),
settings_cte AS (
    SELECT 
        Setting_Value::jsonb AS settings
    FROM 
        Application_Settings, constants
    WHERE 
        Setting_Id = constants.leaderboardConfiguration
)
SELECT 
    CASE
        WHEN points_cte.points > 0 THEN points_cte.points::INT
        ELSE CAST(settings_cte.settings -> 'pointsTable' ->> 'journeyCompletion' AS INT)
    END AS journeyCompletionLeaderboardPoints
FROM 
    points_cte, 
    settings_cte;