DECLARE @moduleLearningType INT = 1;
IF EXISTS (
    SELECT
        1
    FROM
        Learner_Journeys lj
        JOIN Journey_Mandatory_Learning jml ON lj.journey_Id = jml.journey_Id
    WHERE
        Learning_Item_Id = @moduleId
        AND (
            @journeyType = 0
            OR lj.journey_Type = @journeyType
        )
        AND jml.Learning_Item_Type = @moduleLearningType
)
SELECT
    CAST(1 AS BIT)
    ELSE
SELECT
    CAST(0 AS BIT)