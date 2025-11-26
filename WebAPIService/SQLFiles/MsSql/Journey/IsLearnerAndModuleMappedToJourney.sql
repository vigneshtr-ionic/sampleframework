DECLARE @moduleLearningType INT = 1;
DECLARE @isMappedToJourney INT = (
    SELECT
        COUNT(1)
    FROM
        Learner_Journeys lj
        JOIN Journey_Mandatory_Learning jml ON lj.journey_Id = jml.journey_Id
        JOIN Journey_Users ju ON ju.Journey_Id = lj.journey_Id
        AND ju.User_Id = @userId
    WHERE
        Learning_Item_Id = @moduleId
        AND (
            @journeyType = 0
            OR lj.journey_Type = @journeyType
        )
        AND jml.Learning_Item_Type = @moduleLearningType
);

IF(@isMappedToJourney > 0)
SELECT
    CAST(1 AS BIT)
ELSE
SELECT
    CAST(0 AS BIT)