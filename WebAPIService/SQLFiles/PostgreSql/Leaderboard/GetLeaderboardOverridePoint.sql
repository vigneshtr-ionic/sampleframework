SELECT Points 
FROM Leaderboard_Points_Overrides
WHERE Event_Entity_Id = :moduleId AND Event_Name = :eventName
LIMIT 1;