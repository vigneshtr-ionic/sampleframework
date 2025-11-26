CREATE OR ALTER TRIGGER [dbo].[TrgAfterDelete_Leaderboard_Log] ON [dbo].[Leaderboard_Log]
FOR DELETE
AS  

DECLARE @userId INT;  
DECLARE @eventDate DATETIME;
DECLARE @pointsEarned DECIMAL(18,2);
DECLARE @skillId INT;

DECLARE leaderboard_log_trg_cursor CURSOR LOCAL FOR select User_Id,Points_Earned,Event_Date,Skill_Id from DELETED

OPEN leaderboard_log_trg_cursor  
FETCH NEXT FROM leaderboard_log_trg_cursor INTO @userId,@pointsEarned,@eventDate,@skillId

--- logic to convert eventDate from utc date into local time zone
DECLARE @timezoneOffset bigint
DECLARE @TimezoneName varchar(max) =  (select Setting_Value from Application_Settings where Setting_Id = 13)

IF NOT EXISTS (SELECT 1 FROM SYS.time_zone_info WHERE name = @TimezoneName)
 SET @timezoneOffset = Datediff( MINUTE, GETUTCDATE() , GETUTCDATE() )
ELSE 
 SET @timezoneOffset = Datediff( MINUTE, GETUTCDATE() at time zone @TimezoneName, GETUTCDATE() )


SET @eventDate =  SWITCHOFFSET(@eventDate, @timezoneOffset)
---

WHILE @@FETCH_STATUS = 0  
BEGIN

	UPDATE Leaderboard_Monthly_Summary set Points_Earned = ISNULL(Points_Earned,0.0) - ISNULL(@pointsEarned,0.0),Updated_On = GETUTCDATE(),
	Skill_Aggregates = 
	(
		case 
		when @skillId is not null then
		(
			case when Skill_Aggregates is null then
				null
			when exists
			(
				select 
				skillId
				from
				OPENJSON(Skill_Aggregates)
				WITH
				(
					skillId int '$.skillId',
					pointsEarned DECIMAL(18,2) '$.pointsEarned'
				)
				where skillId = @skillId
			) then
			(
				select 
				skillId,
				case when skillId = @skillId then ISNULL(pointsEarned,0.0) - ISNULL(@pointsEarned,0.0) else ISNULL(pointsEarned,0.0) end as pointsEarned
				from
				OPENJSON(Skill_Aggregates)
				WITH
				(
					skillId int '$.skillId',
					pointsEarned DECIMAL(18,2) '$.pointsEarned'
				)
				FOR JSON PATH
			)
			else
				Skill_Aggregates
			end
		)
		else
			Skill_Aggregates
		end
	)
	
	WHERE User_Id = @userId AND YEAR =  DATEPART(YEAR, @eventDate) AND MONTH = DATEPART(MONTH, @eventDate) 
		
	FETCH NEXT FROM leaderboard_log_trg_cursor INTO @userId,@pointsEarned,@eventDate,@skillId
END

CLOSE leaderboard_log_trg_cursor  
DEALLOCATE leaderboard_log_trg_cursor 

GO


