CREATE OR ALTER TRIGGER [dbo].[TrgAfterInsert_Leaderboard_Log] ON [dbo].[Leaderboard_Log]
FOR INSERT
AS  

DECLARE @userId INT;  
DECLARE @eventDate DATETIME;
DECLARE @pointsEarned DECIMAL(18,2);

DECLARE leaderboard_log_trg_cursor CURSOR LOCAL FOR select User_Id,Points_Earned,Event_Date from INSERTED

OPEN leaderboard_log_trg_cursor  
FETCH NEXT FROM leaderboard_log_trg_cursor INTO @userId,@pointsEarned,@eventDate

WHILE @@FETCH_STATUS = 0  
BEGIN

	IF NOT EXISTS (select User_Id from Leaderboard_Monthly_Summary where User_Id = @userId AND YEAR =  DATEPART(YEAR, @eventDate) AND MONTH = DATEPART(MONTH, @eventDate))
	BEGIN
	
		INSERT INTO Leaderboard_Monthly_Summary(User_Id,Year,Month,Points_Earned,Updated_On) values (@userId,DATEPART(YEAR, @eventDate),DATEPART(MONTH, @eventDate),@pointsEarned,GETUTCDATE())
	END
	ELSE
	BEGIN
		UPDATE Leaderboard_Monthly_Summary set Points_Earned = Points_Earned + @pointsEarned,Updated_On = GETUTCDATE()
		WHERE User_Id = @userId AND YEAR =  DATEPART(YEAR, @eventDate) AND MONTH = DATEPART(MONTH, @eventDate) 
	END
		
	FETCH NEXT FROM leaderboard_log_trg_cursor INTO @userId,@pointsEarned,@eventDate
END

CLOSE leaderboard_log_trg_cursor  
DEALLOCATE leaderboard_log_trg_cursor 

GO

CREATE OR ALTER TRIGGER [dbo].[TrgAfterUpdate_Leaderboard_Log] ON [dbo].[Leaderboard_Log]
FOR UPDATE
AS  

DECLARE @userId INT;  
DECLARE @eventIdentifier NVARCHAR(400);
DECLARE @eventDate DATETIME;
DECLARE @pointsEarned DECIMAL(18,2);
DECLARE @eventEntityId INT;
DECLARE @deletedPointsEarned DECIMAL(18,2);

DECLARE leaderboard_log_trg_cursor CURSOR LOCAL FOR select User_Id,Event_Identifier,Event_Date,Points_Earned,Event_Entity_Id from INSERTED

OPEN leaderboard_log_trg_cursor  
FETCH NEXT FROM leaderboard_log_trg_cursor INTO @userId,@eventIdentifier,@eventDate,@pointsEarned,@eventEntityId

WHILE @@FETCH_STATUS = 0  
BEGIN

	IF NOT EXISTS (select User_Id from Leaderboard_Monthly_Summary where User_Id = @userId AND YEAR =  DATEPART(YEAR, @eventDate) AND MONTH = DATEPART(MONTH, @eventDate))
	BEGIN
	
		INSERT INTO Leaderboard_Monthly_Summary(User_Id,Year,Month,Points_Earned,Updated_On) values (@userId,DATEPART(YEAR, @eventDate),DATEPART(MONTH, @eventDate),@pointsEarned,GETUTCDATE())
	END
	ELSE
	BEGIN
		SET @deletedPointsEarned =  (select Points_Earned from Deleted where User_Id = @userId and Event_Identifier = @eventIdentifier and Event_Date = @eventDate and Event_Entity_Id = @eventEntityId)
		UPDATE Leaderboard_Monthly_Summary set Points_Earned = Points_Earned + (@pointsEarned - @deletedPointsEarned),Updated_On = GETUTCDATE()
		WHERE User_Id = @userId AND YEAR =  DATEPART(YEAR, @eventDate) AND MONTH = DATEPART(MONTH, @eventDate) 
	END
		
	FETCH NEXT FROM leaderboard_log_trg_cursor INTO @userId,@eventIdentifier,@eventDate,@pointsEarned,@eventEntityId
END

CLOSE leaderboard_log_trg_cursor  
DEALLOCATE leaderboard_log_trg_cursor 

GO

CREATE OR ALTER TRIGGER [dbo].[TrgAfterDelete_Leaderboard_Log] ON [dbo].[Leaderboard_Log]
FOR DELETE
AS  

DECLARE @userId INT;  
DECLARE @eventDate DATETIME;
DECLARE @pointsEarned DECIMAL(18,2);

DECLARE leaderboard_log_trg_cursor CURSOR LOCAL FOR select User_Id,Points_Earned,Event_Date from DELETED

OPEN leaderboard_log_trg_cursor  
FETCH NEXT FROM leaderboard_log_trg_cursor INTO @userId,@pointsEarned,@eventDate

WHILE @@FETCH_STATUS = 0  
BEGIN

	UPDATE Leaderboard_Monthly_Summary set Points_Earned = Points_Earned - @pointsEarned,Updated_On = GETUTCDATE()
	WHERE User_Id = @userId AND YEAR =  DATEPART(YEAR, @eventDate) AND MONTH = DATEPART(MONTH, @eventDate) 
		
	FETCH NEXT FROM leaderboard_log_trg_cursor INTO @userId,@pointsEarned,@eventDate
END

CLOSE leaderboard_log_trg_cursor  
DEALLOCATE leaderboard_log_trg_cursor 

GO


IF EXISTS(SELECT * FROM sys.indexes WHERE name = 'NonCl_Index_Leaderboard_Log_User_Id_Event_Date' AND object_id = OBJECT_ID('Leaderboard_Log'))
BEGIN
   DROP INDEX NonCl_Index_Leaderboard_Log_User_Id_Event_Date ON Leaderboard_Log
END

CREATE NONCLUSTERED INDEX NonCl_Index_Leaderboard_Log_User_Id_Event_Date ON Leaderboard_Log
(
	User_Id ASC,
	Event_Date ASC
)INCLUDE(Points_Earned)

GO




TRUNCATE TABLE Leaderboard_Monthly_Summary
GO

insert into Leaderboard_Monthly_Summary
select User_Id,DATEPART(YEAR, Event_Date),DATEPART(MONTH, Event_Date),SUM(Points_Earned) as Points_Earned,GETUTCDATE() from Leaderboard_Log NOLOCK
group by User_Id,DATEPART(YEAR, Event_Date),DATEPART(MONTH, Event_Date)
GO


IF EXISTS (SELECT name FROM sys.triggers where name = 'TrgAfterInsert_Leaderboard_Log' and is_disabled = 1)
BEGIN
	ENABLE TRIGGER TrgAfterInsert_Leaderboard_Log ON Leaderboard_Log
END

GO
