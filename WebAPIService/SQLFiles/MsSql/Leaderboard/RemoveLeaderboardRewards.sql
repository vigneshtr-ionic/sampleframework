DECLARE @isComplete BIT;

-- Check if the module is complete
SET @isComplete = (
    SELECT Is_Complete 
    FROM Module_Audiences 
    WHERE module_id = @moduleId AND User_Id = @userId
);

-- If the module is complete, delete the user certificate
IF (@isComplete = 1)
BEGIN
    DELETE FROM User_Certificates
    WHERE User_Id = @userId 
      AND Certificate_Type = 1 
      AND Certificate_Entity_Id = @moduleId;
END

-- Calculate module points
DECLARE @modulePoints DECIMAL(18, 2) = (
    SELECT ISNULL(SUM(points_earned), 0) 
    FROM Leaderboard_Log 
    WHERE Event_Identifier IN ('onSelfPacedModuleCompleted', 'onearlySelfPacedModuleCompletion') 
      AND User_Id = @userId 
      AND Event_Entity_Id = @moduleId
);

-- Calculate activity points
DECLARE @activityPoints DECIMAL(18, 2) = (
    SELECT ISNULL(SUM(points_earned), 0) 
    FROM Leaderboard_Log 
    WHERE Event_Identifier IN ('onAssignmentActivityCompleted') 
      AND User_Id = @userId 
      AND Event_Entity_Id = @assignmentId
);

-- Calculate total points
DECLARE @totalPoints DECIMAL(18, 2) = ISNULL(@modulePoints, 0) + ISNULL(@activityPoints, 0);

-- If there are any points to update
IF (@totalPoints > 0)
BEGIN
    -- Update the leaderboard
    UPDATE Leaderboard 
    SET 
        Score = Score - (@modulePoints + @activityPoints), 
        Available_Points = (Score - (@modulePoints + @activityPoints)), 
        Updated_On = GETUTCDATE() 
    WHERE User_Id = @userId;
    
    -- Delete relevant logs from Leaderboard_Log
    DELETE FROM Leaderboard_Log 
    WHERE Event_Identifier IN ('onSelfPacedModuleCompleted', 'onearlySelfPacedModuleCompletion') 
      AND User_Id = @userId 
      AND Event_Entity_Id = @moduleId;
    
    DELETE FROM Leaderboard_Log 
    WHERE Event_Identifier IN ('onAssignmentActivityCompleted') 
      AND User_Id = @userId 
      AND Event_Entity_Id = @assignmentId;
END
