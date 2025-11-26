DECLARE @jid int 
DECLARE cur Cursor
LOCAL FORWARD_ONLY FOR
SELECT Journey_Id FROM Learner_Journeys
OPEN cur
FETCH NEXT FROM cur INTO @jid
WHILE @@FETCH_STATUS = 0 
BEGIN
DECLARE @userIds NVARCHAR(MAX);
SELECT @userIds = coalesce(@userIds + ', ', '') + cast(User_Id as nvarchar(10))
FROM Journey_Users WHERE Journey_Id = @jid
IF(@jid is not null and @userIds is not null)
BEGIN
--PRINT 'JourneyId : '+Cast(@jid as nvarchar(max))+ ' UserID - '+@userIds
EXEC UpdateJourneySummaryForUser @userIds,@jid
END
SET @userIds = null
FETCH NEXT FROM cur INTO @jid
END
CLOSE cur
DEALLOCATE cur
GO
