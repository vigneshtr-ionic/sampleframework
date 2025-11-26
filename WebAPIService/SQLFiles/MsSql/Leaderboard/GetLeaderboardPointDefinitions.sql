SELECT
    [Event_Id] eventId,
    [Event_Name] eventName,
    [Description] description,
    [Category] category,
    [Locale_Settings] localeSettings
FROM
    Constants_Leaderboard_Point_Definitions
WHERE
    [Event_Id] > @startingCustomEventId