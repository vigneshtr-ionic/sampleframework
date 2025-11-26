DECLARE @currentCustomEventId INT;

SELECT
    @currentCustomEventId = ISNULL(MAX(Event_Id), @startingCustomEventId) + 1
FROM
    Constants_Leaderboard_Point_Definitions
WHERE
    Event_Id > @startingCustomEventId;

SELECT
    @currentCustomEventId;

SET
    IDENTITY_INSERT Constants_Leaderboard_Point_Definitions ON;

INSERT INTO
    Constants_Leaderboard_Point_Definitions (
        [Event_Id],
        [Event_Name],
        [Description],
        [Category],
        [Locale_Settings]
    )
VALUES
    (
        @currentCustomEventId,
        @eventName,
        @eventDescription,
        @eventCategory,
        @eventLocaleSettings
    )
SET
    IDENTITY_INSERT Constants_Leaderboard_Point_Definitions OFF;