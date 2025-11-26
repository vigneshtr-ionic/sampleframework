SELECT
    Event_Id AS eventId,
    Event_Name AS eventName,
    Description AS description,
    Category AS category,
    Locale_Settings AS localeSettings
FROM
    Constants_Leaderboard_Point_Definitions
WHERE
    Event_Id > @startingCustomEventId