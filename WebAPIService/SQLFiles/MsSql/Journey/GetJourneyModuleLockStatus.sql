DECLARE @moduleLearningType INT = 1,
        @artifactsLearningType INT = 2,
        @coachingLearningType INT = 3,
        @evaluationLearningType INT = 4,
        @ojtLearningType INT = 5,
        @standardJourney INT = 1,
        @assignmentSubmitted INT = 2,
        @assignmentSubmittedAndNotGraded INT = 3;

IF NOT EXISTS(
    SELECT 1 
    FROM Module_audiences 
    WHERE module_Id = @moduleId 
    AND user_Id = @userId
)
BEGIN
    SELECT DISTINCT
        jmlbase.Journey_Id as journeyId,
        IIF(
            COUNT(
                CASE 
                    WHEN jmlbase.Learning_Item_Type = @moduleLearningType THEN ma.Is_complete
                    WHEN jmlbase.Learning_Item_Type = @artifactsLearningType THEN aa.Is_complete
                    WHEN jmlbase.Learning_Item_Type in (@evaluationLearningType, @ojtLearningType) THEN ea.Evaluation_Status
                    ELSE NULL
                END
            ) < jml.Order_No - 1, 1, 0
        ) AS isjourneyModuleLocked
    FROM 
        Journey_Mandatory_Learning jmlbase 
        JOIN (
            SELECT journey_Id,order_no 
            FROM Journey_Mandatory_Learning 
            WHERE Learning_Item_ID = @moduleId 
            AND Learning_Item_Type = @moduleLearningType
        ) jml ON jml.Journey_Id = jmlbase.Journey_Id
        CROSS APPLY OPENJSON(
            IIF(
                jmlbase.Meta_Data is null or jmlbase.Meta_Data = '', 
                '{"evaluationRunId": 0}', 
                jmlbase.Meta_Data
            )
        ) WITH (
            EvaluationRunId INT  '$.evaluationRunId'
        )
        JOIN Journey_Users ju ON ju.Journey_Id = jml.Journey_Id 
            AND ju.User_Id = @userId
        JOIN Learner_Journeys lj ON lj.Journey_Id = jmlbase.Journey_Id
        LEFT JOIN Module_Audiences ma ON ma.Module_ID = jmlbase.Learning_Item_Id 
            AND ma.User_Id = @userId 
            AND jmlbase.Learning_Item_Type = @moduleLearningType
        LEFT JOIN Evaluations e ON (
                jmlbase.Learning_Item_Type = @evaluationLearningType 
                AND e.evaluation_Id = jmlbase.Learning_Item_Id
            ) OR (
                jmlbase.Learning_Item_Type = @ojtLearningType 
                AND e.evaluation_entity_Id = jmlbase.Learning_Item_Id
            )
        LEFT JOIN Evaluation_Audiences ea ON ea.Evaluatee_User_Id = @userId 
            AND ea.evaluation_Id = e.evaluation_Id AND (
                (jmlbase.Learning_Item_Type = @evaluationLearningType 
                    AND ea.evaluation_Run_Id = EvaluationRunId) 
                OR 
                (jmlbase.Learning_Item_Type = @ojtLearningType)
            )
        LEFT JOIN Artifacts a ON a.Id = jmlbase.Learning_Item_Id 
            AND jmlbase.Learning_Item_Type = @artifactsLearningType
        LEFT JOIN Artifact_Audiences aa ON aa.User_Id = ju.User_Id 
            AND a.Artifact_Id = aa.Artifact_Id
    WHERE 
        Journey_Type = 1
        AND JSON_VALUE(lj.Journey_MetaData, '$.assignmentFlow') = @assignmentSubmitted
        AND jmlbase.Order_No <= jml.Order_No
        AND ISJSON(lj.Journey_MetaData) = 1
        AND (
            (
                jmlbase.Learning_Item_Type = @moduleLearningType
                AND (ma.Is_Complete IS NULL OR ma.Is_Complete = 1)
            )
            OR (
                jmlbase.Learning_Item_Type = @artifactsLearningType
                AND (aa.Is_Complete IS NULL OR aa.Is_Complete = 1)
            )
            OR (
                jmlbase.Learning_Item_Type = @evaluationLearningType
                AND (ea.Evaluation_Status IS NULL OR ea.Evaluation_Status = 1)
            )
            OR (
                jmlbase.Learning_Item_Type = @ojtLearningType
                AND (ea.Evaluation_Status IS NULL OR ea.Evaluation_Status = 7)
            )
        )
    GROUP BY jmlbase.Journey_Id, jml.order_no
    
    UNION
    
    SELECT DISTINCT
        jml.Journey_Id as journeyId,
        CASE 
            WHEN JSON_VALUE(lj.Journey_MetaData, '$.assignmentFlow') = @assignmentSubmittedAndNotGraded
            THEN IIF(
                    DATEDIFF(DAY, ju.Launched_date + jml.Launch_day, GETUTCDATE()) < 0 , 
                    1, 
                    0
                )
            ELSE 0
        END AS isjourneyModuleLocked
    FROM 
        journey_mandatory_learning jml
        JOIN journey_users ju ON ju.journey_Id = jml.journey_Id 
            AND ju.user_Id = @userId
        JOIN Learner_Journeys lj ON lj.journey_Id = jml.journey_Id
    WHERE 
        Journey_Type = @standardJourney
        AND JSON_VALUE(lj.Journey_MetaData, '$.assignmentFlow') <> @assignmentSubmitted
        AND jml.Learning_Item_ID = @moduleId 
        AND jml.Learning_Item_Type = @moduleLearningType
END
