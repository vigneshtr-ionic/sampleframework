WITH cteVariables AS (
	SELECT 1 AS moduleLearningType
)
SELECT 
    CASE 
        WHEN COUNT(1) > 0 THEN TRUE
        ELSE FALSE
    END AS isLearnerAndModuleMappedToJourney
FROM 
    Learner_Journeys lj
	JOIN cteVariables ON 1=1
    JOIN Journey_Mandatory_Learning jml ON lj.journey_Id = jml.journey_Id
    JOIN Journey_Users ju ON ju.Journey_Id = lj.journey_Id AND ju.User_Id = @userId
WHERE 
    Learning_Item_Id = @moduleId
    AND (@journeyType = 0 OR lj.journey_Type = @journeyType)
    AND jml.Learning_Item_Type = cteVariables.moduleLearningType;