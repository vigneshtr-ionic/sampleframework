ALTER TABLE [Leaderboard_Log] ADD Event_Year AS (DATEPART(YEAR, Event_Date)) PERSISTED
GO
ALTER TABLE [Leaderboard_Log] ADD Event_Month AS (DATEPART(MONTH, Event_Date)) PERSISTED
GO

CREATE NONCLUSTERED INDEX NonCl_Index_Leaderboard_Log_User_Id_Year_Month ON [dbo].[Leaderboard_Log]
(
	[User_Id],
	Event_Year,
	Event_Month
)
INCLUDE ([Points_Earned])
GO




ALTER TRIGGER [dbo].[TrgAfterInsert_Leaderboard_Log] ON [dbo].[Leaderboard_Log]
FOR INSERT,UPDATE  
AS  

DECLARE @userId INT;  
DECLARE @eventDate DATETIME;
DECLARE @pointsEarned DECIMAL(18,2);

DECLARE leaderboard_log_trg_cursor CURSOR LOCAL FOR select User_Id,Event_Date from INSERTED

OPEN leaderboard_log_trg_cursor  
FETCH NEXT FROM leaderboard_log_trg_cursor INTO @userId,@eventDate

WHILE @@FETCH_STATUS = 0  
BEGIN
	
	SET @pointsEarned = (
						select SUM(Points_Earned) as Points_Earned from Leaderboard_Log (NOLOCK)
						WHERE User_Id = @userId AND Event_Year =  DATEPART(YEAR, @eventDate) AND Event_Month = DATEPART(MONTH, @eventDate) 
						group by User_Id,Event_Year,Event_Month
					)

	IF NOT EXISTS (select User_Id from Leaderboard_Monthly_Summary where User_Id = @userId AND YEAR =  DATEPART(YEAR, @eventDate) AND MONTH = DATEPART(MONTH, @eventDate))
	BEGIN
	
		INSERT INTO Leaderboard_Monthly_Summary(User_Id,Year,Month,Points_Earned,Updated_On) values (@userId,DATEPART(YEAR, @eventDate),DATEPART(MONTH, @eventDate),@pointsEarned,GETUTCDATE())
	END
	ELSE
	BEGIN
		UPDATE Leaderboard_Monthly_Summary set Points_Earned = @pointsEarned,Updated_On = GETUTCDATE()
		WHERE User_Id = @userId AND YEAR =  DATEPART(YEAR, @eventDate) AND MONTH = DATEPART(MONTH, @eventDate) 
	END
		
	FETCH NEXT FROM leaderboard_log_trg_cursor INTO @userId,@eventDate
END

CLOSE leaderboard_log_trg_cursor  
DEALLOCATE leaderboard_log_trg_cursor 

GO