
INSERT INTO Leaderboard_Log (User_Id,Event_Identifier,Event_Date,Event_Entity_Id,Points_Earned,Points_MetaData,Updated_On)
SELECT User_Id, 'openingBalance', GETUTCDATE(), 0, Score, N'', GETUTCDATE() FROM Leaderboard

GO