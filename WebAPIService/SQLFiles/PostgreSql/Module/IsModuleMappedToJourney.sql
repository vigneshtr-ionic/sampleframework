WITH tblVariables AS (
	SELECT 1 AS moduleLearningType
)
SELECT 
    CASE  
        WHEN EXISTS (
            SELECT 1
            FROM Learner_Journeys lj
            JOIN Journey_Mandatory_Learning jml ON lj.journey_Id = jml.journey_Id
            WHERE Learning_Item_Id = @moduleId
            AND (
                @journeyType = 0
                OR lj.journey_Type = @journeyType
            )
            AND jml.Learning_Item_Type = (SELECT moduleLearningType FROM tblVariables)
        )
        THEN TRUE
        ELSE FALSE
    END;