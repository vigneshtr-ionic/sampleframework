DROP TABLE IF EXISTS #tblSubAdminUsers

Declare @count int = 0 
Declare @myJourneyCount int = 0 
Declare @standardJourney INT = 1;
Declare @personolizedJourney INT = 2;

CREATE TABLE #tblSubAdminUsers (userId int)
SET
    @myjourneyCount = (
        SELECT
            Count(Journey_Id)
        FROM
            Learner_Journeys
        WHERE
            Created_By = @userId
            AND journey_type IN (@standardJourney, @personolizedJourney)
    ) 
IF @isSubAdmin = 1 
BEGIN
INSERT INTO
    #tblSubAdminUsers
SELECT
    User_Id
FROM
    GetAllowedUserIdsForAdminAccess(@userId)
SET
    @count = (
        SELECT
            Count(DISTINCT LJ.Journey_Id)
        FROM
            Learner_Journeys LJ
            INNER JOIN Journey_Users JU ON JU.Journey_Id = LJ.journey_Id
            INNER JOIN #tblSubAdminUsers On #tblSubAdminUsers.userId = JU.User_Id
        WHERE
            ISJSON(LJ.Journey_MetaData) > 0
            AND JSON_VALUE(LJ.Journey_MetaData, '$.isPublished') = 'true'
            AND LJ.Created_By <> @userId
            AND (
                (
                    LJ.Journey_Type = @standardJourney
                    AND @canAccessOtherJourneys = 1
                )
                OR (LJ.Journey_Type = @personolizedJourney)
            )
    )
END
ELSE 
BEGIN
SET
    @count = (
        SELECT
            count(Journey_Id)
        FROM
            Learner_Journeys
        WHERE
            ISJSON(Journey_MetaData) > 0
            AND JSON_VALUE(Journey_MetaData, '$.isPublished') = 'true'
            AND Created_By <> @userId
            AND (
                (
                    journey_type = @standardJourney
                    AND @canAccessOtherJourneys = 1
                )
                OR (journey_type = @personolizedJourney)
            )
    )
END
SELECT
    @myJourneyCount + @count