SELECT CASE 
    WHEN EXISTS (
    SELECT 1
    FROM Leaderboard_Log 
    WHERE User_Id = @userId 
    AND Event_Identifier = @eventIdentifier 
    AND Event_Entity_Id = @eventEntityId
    ) THEN 1 
    ELSE 0 
END;
	   