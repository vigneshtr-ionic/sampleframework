--DROP TABLE IF EXISTS tblJourneyModuleLockStatus;
--DROP TABLE IF EXISTS tblParams;
CREATE TEMP TABLE tblJourneyModuleLockStatus
(
    journeyId INT,
    isjourneyModuleLocked INT
);
CREATE TEMP TABLE tblQueryParams
AS SELECT 
@moduleId as moduleId,
@userId as userId;

DO $$
DECLARE 
    moduleLearningType INT := 1;
    artifactsLearningType INT := 2;
    coachingLearningType INT := 3;
    evaluationLearningType INT := 4;
    ojtLearningType INT := 5;
    standardJourney INT := 1;
    assignmentSubmitted INT := 2;
    assignmentSubmittedAndNotGraded INT := 3;
    moduleId INT := (SELECT moduleId FROM tblQueryParams);
    userId INT := (SELECT userId FROM tblQueryParams);
BEGIN
    IF NOT EXISTS (
        SELECT 1 
        FROM Module_audiences 
        WHERE module_Id = moduleId
        AND user_Id = userId
    ) THEN
        INSERT INTO tblJourneyModuleLockStatus (journeyId, isjourneyModuleLocked)
        SELECT DISTINCT
            jmlbase.Journey_Id AS journeyId,
            CASE 
                WHEN COUNT(CASE 
                    WHEN jmlbase.Learning_Item_Type = moduleLearningType THEN ma.Is_complete
                    WHEN jmlbase.Learning_Item_Type = artifactsLearningType THEN aa.Is_complete
                    WHEN jmlbase.Learning_Item_Type IN (evaluationLearningType, ojtLearningType) THEN ea.Evaluation_Status::BOOLEAN
                    ELSE NULL
                END) < jml.Order_No - 1 THEN 1
                ELSE 0
            END AS isjourneyModuleLocked
        FROM 
            Journey_Mandatory_Learning jmlbase 
        JOIN (
            SELECT journey_Id, order_no 
            FROM Journey_Mandatory_Learning 
            WHERE Learning_Item_ID = moduleId AND Learning_Item_Type = moduleLearningType
        ) jml ON jml.Journey_Id = jmlbase.Journey_Id
        CROSS JOIN LATERAL (
            SELECT COALESCE((meta_data->>'evaluationRunId')::INT, 0) AS EvaluationRunId
            FROM jsonb_array_elements_text(
                COALESCE(jmlbase.Meta_Data, '{"evaluationRunId": 0}')::jsonb
            ) AS meta_data
        ) AS meta_data
        JOIN Journey_Users ju ON ju.Journey_Id = jml.Journey_Id AND ju.User_Id = userId
        JOIN Learner_Journeys lj ON lj.Journey_Id = jmlbase.Journey_Id
        LEFT JOIN Module_Audiences ma ON ma.Module_ID = jmlbase.Learning_Item_Id AND ma.User_Id = userId AND jmlbase.Learning_Item_Type = moduleLearningType
        LEFT JOIN Evaluations e ON (jmlbase.Learning_Item_Type = evaluationLearningType AND e.evaluation_Id = jmlbase.Learning_Item_Id) OR (jmlbase.Learning_Item_Type = ojtLearningType AND e.evaluation_entity_Id = jmlbase.Learning_Item_Id)
        LEFT JOIN Evaluation_Audiences ea ON ea.Evaluatee_User_Id = userId AND ea.evaluation_Id = e.evaluation_Id AND ((jmlbase.Learning_Item_Type = evaluationLearningType AND ea.evaluation_Run_Id = meta_data.EvaluationRunId) OR (jmlbase.Learning_Item_Type = ojtLearningType))
        LEFT JOIN Artifacts a ON a.Id = jmlbase.Learning_Item_Id AND jmlbase.Learning_Item_Type = artifactsLearningType
        LEFT JOIN Artifact_Audiences aa ON aa.User_Id = ju.User_Id AND a.Artifact_Id = aa.Artifact_Id
        WHERE 
            Journey_Type = 1
            AND (lj.Journey_MetaData ->> 'assignmentFlow')::INT = assignmentSubmitted
            AND jmlbase.Order_No <= jml.Order_No
            AND lj.Journey_MetaData IS JSON
            AND (
                (jmlbase.Learning_Item_Type = moduleLearningType AND (ma.Is_Complete IS NULL OR ma.Is_Complete = TRUE))
                OR (jmlbase.Learning_Item_Type = artifactsLearningType AND (aa.Is_Complete IS NULL OR aa.Is_Complete = TRUE))
                OR (jmlbase.Learning_Item_Type = evaluationLearningType AND (ea.Evaluation_Status IS NULL OR ea.Evaluation_Status = 1))
                OR (jmlbase.Learning_Item_Type = ojtLearningType AND (ea.Evaluation_Status IS NULL OR ea.Evaluation_Status = 7))
            )
        GROUP BY jmlbase.Journey_Id, jml.order_no;

        INSERT INTO tblJourneyModuleLockStatus (journeyId, isjourneyModuleLocked)
        SELECT DISTINCT
            jml.Journey_Id AS journeyId,
            CASE 
                WHEN (lj.Journey_MetaData ->> 'assignmentFlow')::INT = assignmentSubmittedAndNotGraded THEN 
                    CASE 
                        WHEN (ju.Launched_date + (jml.Launch_day || ' days')::interval) > CURRENT_TIMESTAMP THEN 1
                        ELSE 0
                    END
                ELSE 0
            END AS isjourneyModuleLocked
        FROM 
            journey_mandatory_learning jml
        JOIN journey_users ju ON ju.journey_Id = jml.journey_Id AND ju.user_Id = userId
        JOIN Learner_Journeys lj ON lj.journey_Id = jml.journey_Id
        WHERE 
            Journey_Type = standardJourney
            AND (lj.Journey_MetaData ->> 'assignmentFlow')::INT <> assignmentSubmitted
            AND jml.Learning_Item_ID = moduleId AND jml.Learning_Item_Type = moduleLearningType;
    END IF;
END $$;
SELECT * FROM tblJourneyModuleLockStatus;
