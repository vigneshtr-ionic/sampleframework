WITH CurrentEventIdCTE AS (
    SELECT COALESCE(MAX(Event_Id), @startingCustomEventId) + 1 AS currentCustomEventId
    FROM Constants_Leaderboard_Point_Definitions
    WHERE Event_Id > @startingCustomEventId
)

INSERT INTO Constants_Leaderboard_Point_Definitions (
    Event_Id,
    Event_Name,
    Description,
    Category,
    Locale_Settings
)
SELECT 
    currentCustomEventId,
    @eventName,
    @eventDescription,
    @eventCategory,
    @eventLocaleSettings
FROM CurrentEventIdCTE;