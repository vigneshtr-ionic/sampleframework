WITH rowCount AS (
	UPDATE Constants_Leaderboard_Point_Definitions
	SET
		Event_Name = @eventName,
		Description = @eventDescription,
		Category = @eventCategory,
		Locale_Settings = @eventLocaleSettings
	WHERE
		Event_Id = @eventId
	RETURNING 1
)
SELECT COUNT(1) AS updatedCount FROM rowCount;