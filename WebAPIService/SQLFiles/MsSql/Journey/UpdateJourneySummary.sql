DECLARE @userIds NVARCHAR(MAX)
SET
    @userIds = (
        SELECT
            DISTINCT STRING_AGG(user_Id, ', ')
        FROM
            Journey_User_Summary
        WHERE
            Journey_Id = @journeyId
    ) 
EXEC UpdateJourneySummaryForUser @userIds, @journeyId, @canMarkComplete