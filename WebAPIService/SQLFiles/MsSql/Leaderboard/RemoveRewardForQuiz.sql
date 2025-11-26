DECLARE @modulePoints DECIMAL(18,2) = ISNULL(
    (
        SELECT SUM(ISNULL(points_earned, 0)) 
        FROM Leaderboard_Log 
        WHERE Event_Identifier IN ('onSelfPacedModuleCompleted', 'onearlySelfPacedModuleCompletion') 
            AND User_Id = @userId 
            AND Event_Entity_Id = @moduleId
    ), 0);

DECLARE @activityPoints DECIMAL(18,2) = ISNULL(
    (
        SELECT SUM(ISNULL(points_earned, 0)) 
        FROM Leaderboard_Log 
        WHERE Event_Identifier IN ('onQuizActivityPassCompleted', 'onQuizActivityFailCompleted') 
            AND User_Id = @userId 
            AND Event_Entity_Id = @quizId
    ), 0);

DECLARE @totalPoints DECIMAL(18,2) = ISNULL(@modulePoints, 0) + ISNULL(@activityPoints, 0);

IF (@totalPoints > 0)
BEGIN
    UPDATE Leaderboard 
    SET 
        Score = Score - @totalPoints,
        Available_Points = Score - @totalPoints,
        Updated_On = GETUTCDATE() 
    WHERE User_Id = @userId;

    DELETE FROM Leaderboard_Log 
    WHERE Event_Identifier IN ('onSelfPacedModuleCompleted', 'onearlySelfPacedModuleCompletion') 
        AND User_Id = @userId 
        AND Event_Entity_Id = @moduleId;

    DELETE FROM Leaderboard_Log 
    WHERE Event_Identifier IN ('onQuizActivityPassCompleted', 'onQuizActivityFailCompleted') 
        AND User_Id = @userId 
        AND Event_Entity_Id = @quizId;
END;
