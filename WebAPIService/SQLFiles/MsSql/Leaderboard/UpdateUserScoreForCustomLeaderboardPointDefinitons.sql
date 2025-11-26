IF EXISTS(
    SELECT
        1
    FROM
        Constants_Leaderboard_Point_Definitions
    WHERE
        [Event_Id] = @EventId
) 
BEGIN 
DECLARE @eventName nvarchar(100);

SET
    @eventName = ''
SELECT
    @eventName = ISNULL(Event_Name, '')
FROM
    Constants_Leaderboard_Point_Definitions
WHERE
    [Event_Id] = @EventId 
IF EXISTS
(
    SELECT
        1
    FROM
        Leaderboard_Log
    WHERE
        Event_Entity_Id = @EventId
        AND User_Id = @UserId
        AND Event_Identifier = @eventName
        AND Event_Date = @EventDate
) 
BEGIN 
DECLARE @existingUserScore INT
SET
    @existingUserScore = 0
SELECT
    @existingUserScore = ISNULL(Points_Earned, 0.0)
FROM
    Leaderboard_Log
WHERE
    Event_Entity_Id = @EventId
    AND User_Id = @UserId
    AND Event_Identifier = @eventName
    AND Event_Date = @EventDate
UPDATE
    Leaderboard_Log
SET
    Updated_On = GETUTCDATE(),
    Points_Earned = ISNULL(@PointsEarned, 0.0),
    Points_MetaData = ISNULL(@PointsMetaData, '')
WHERE
    Event_Entity_Id = @EventId
    AND User_Id = @UserId
    AND Event_Identifier = @eventName
    AND Event_Date = @EventDate 
IF EXISTS
(
        SELECT
            User_Id
        FROM
            Leaderboard
        WHERE
            User_Id = @UserId
)
BEGIN
UPDATE
    Leaderboard
SET
    Score = Score - ISNULL(@existingUserScore, 0.0) + ISNULL(@PointsEarned, 0.0),
    Available_Points = (
        (
            Score - ISNULL(@existingUserScore, 0.0) + ISNULL(@PointsEarned, 0.0)
        ) - ISNULL(Redeemed_Points, 0.0)
    ),
    Updated_On = GETUTCDATE(),
    Score_MetaData = ISNULL(@PointsMetaData, '')
WHERE
    User_Id = @UserId
END
ELSE 
BEGIN
INSERT INTO
    Leaderboard (
        Score,
        Available_Points,
        User_Id,
        Updated_On,
        Score_MetaData
    )
VALUES
    (
        ISNULL(@PointsEarned, 0.0),
        ISNULL(@PointsEarned, 0.0),
        @UserId,
        GETUTCDATE(),
        ISNULL(@PointsMetaData, '')
    )
END
END
ELSE 
BEGIN
INSERT INTO
    Leaderboard_Log (
        Event_Date,
        Event_Entity_Id,
        Event_Identifier,
        Points_Earned,
        Points_MetaData,
        Updated_On,
        User_Id
    )
VALUES
    (
        @EventDate,
        @EventId,
        ISNULL(@eventName, ''),
        ISNULL(@PointsEarned, 0.0),
        ISNULL(@PointsMetaData, ''),
        GETUTCDATE(),
        @UserId
    ) 
IF EXISTS
(
        SELECT
            User_Id
        FROM
            Leaderboard
        WHERE
            User_Id = @UserId
) 
BEGIN
UPDATE
    Leaderboard
SET
    Score = Score + ISNULL(@PointsEarned, 0.0),
    Available_Points = (
        (Score + ISNULL(@PointsEarned, 0.0)) - Redeemed_Points
    ),
    Updated_On = GETUTCDATE(),
    Score_MetaData = ISNULL(@PointsMetaData, '')
WHERE
    User_Id = @UserId
END
ELSE 
BEGIN
INSERT INTO
    Leaderboard (
        Score,
        Available_Points,
        User_Id,
        Updated_On,
        Score_MetaData
    )
VALUES
    (
        ISNULL(@PointsEarned, 0.0),
        ISNULL(@PointsEarned, 0.0),
        @UserId,
        GETUTCDATE(),
        ISNULL(@PointsMetaData, '')
    )
END
END
SELECT
    @@ROWCOUNT
END