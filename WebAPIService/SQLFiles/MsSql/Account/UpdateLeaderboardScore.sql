DECLARE @leaderBoardLogUpdateCount INT = 0;

if(@eventIdentifier ='onAttendLiveClass' or @eventIdentifier = 'onWatchRecordingReplay' or @eventIdentifier='onAttendLiveClassAndWatchRecordingReplay')
    begin
	UPDATE Leaderboard_Log SET Points_Earned = @points,
    Updated_On = GETUTCDATE() WHERE Event_Entity_Id = @entityId
    AND Event_Identifier = @eventIdentifier AND User_Id = @userId;
    SELECT @leaderBoardLogUpdateCount = @@ROWCOUNT
	end
IF @leaderBoardLogUpdateCount = 0
BEGIN
MERGE INTO Leaderboard_Log AS target
USING ( 
	VALUES (  GETUTCDATE(), 
				@entityId,
				@eventIdentifier, 
				@points, 
				'', 
				GETUTCDATE(), 
				@userId, 
				@skillId
			)
	) AS source ( Event_Date, 
				Event_Entity_Id, 
				Event_Identifier, 
				Points_Earned, 
				Points_MetaData, 
				Updated_On, 
				User_Id, 
				Skill_Id
			)
ON target.Event_Entity_Id = source.Event_Entity_Id
AND target.Event_Identifier = source.Event_Identifier
AND target.User_Id = source.User_Id
AND (target.Skill_Id = source.Skill_Id OR (target.Skill_Id IS NULL AND source.Skill_Id IS NULL))
AND source.Event_Identifier <> 'onUserLogin'
WHEN MATCHED THEN
	UPDATE SET Updated_On = GETUTCDATE()
WHEN NOT MATCHED THEN
	INSERT (Event_Date, Event_Entity_Id, Event_Identifier, Points_Earned, Points_MetaData, Updated_On, User_Id, Skill_Id)
	VALUES (source.Event_Date, source.Event_Entity_Id, source.Event_Identifier, source.Points_Earned, source.Points_MetaData, source.Updated_On, source.User_Id, source.Skill_Id);
END
IF EXISTS(select 1 from Leaderboard where User_Id = @userId)
BEGIN
	UPDATE Leaderboard SET Score = Score + @points,Available_Points = ((Score + @points) - Redeemed_Points),Updated_On = GETUTCDATE() where User_Id = @userId
END
ELSE
BEGIN
	INSERT INTO Leaderboard
	(
		Score,
        Available_Points,
		User_Id,
		Updated_On,
		Score_MetaData
	)
	VALUES
	(
		@points,
        @points,
		@userId,
		GETUTCDATE(),
		''
	)
END