DECLARE @userIds NVARCHAR(MAX);

SELECT @userIds = COALESCE(@userIds + ', ', '') + CAST(User_Id AS NVARCHAR(10))
FROM Journey_User_Summary
WHERE Journey_Id = @journeyId;

EXEC UpdateJourneySummaryForUser @userIds, @journeyId;
