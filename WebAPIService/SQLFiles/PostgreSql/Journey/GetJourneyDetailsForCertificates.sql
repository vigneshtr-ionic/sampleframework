DO $$
DECLARE
    userJson jsonb;
    launchDayKey varchar(100);
    evaluationKey varchar(100);
BEGIN
    SELECT Journey_User_Meta INTO userJson 
    FROM Journey_Users 
    WHERE user_id = @userId AND journey_id = @journeyId;

    DROP TABLE IF EXISTS tmpJourneyDetails;

    CREATE TEMP TABLE tmpJourneyDetails (
        evaluationRunId int,
        evaluationId int,
        launchDay int,
        launchDayKey varchar(100),
        evaluationKey varchar(100)
    );

    INSERT INTO tmpJourneyDetails (evaluationRunId, evaluationId, launchDay, launchDayKey, evaluationKey)
    SELECT
        null,
        Learning_Item_Id,
        Launch_Day,
        CONCAT('launchDay_', CAST(Launch_Day AS varchar(100))),
        CONCAT('evaluationId_', CAST(Learning_Item_Id AS varchar(100)))
    FROM
        Journey_Mandatory_Learning
    WHERE 
        Journey_Id = @journeyId AND Learning_Item_Type = 4;

    IF userJson IS NOT NULL AND jsonb_exists(userJson,'evaluationRunDetails') THEN
        UPDATE tmpJourneyDetails 
        SET evaluationRunId = (userJson->concat('evaluationRunDetails.', launchDayKey, '.', evaluationKey))::int;
    END IF;
END $$;

CREATE TEMP TABLE tmpTable (
    journeyName varchar,
    journeyMeta varchar,
    completedOn timestamp
);

INSERT INTO tmpTable (journeyName, completedOn, journeyMeta)
SELECT LJ.Journey_Name as journeyName, MA.Completed_On as completedOn, LJ.Journey_MetaData as journeyMeta
FROM Journey_Users JU
JOIN Learner_Journeys LJ on JU.Journey_Id = LJ.Journey_Id
JOIN Journey_Mandatory_Learning JML on JML.Journey_Id = LJ.Journey_Id
JOIN Module_Audiences MA on MA.Module_ID = JML.Learning_Item_Id and MA.User_Id = @userId and JML.Learning_Item_Type = 1
WHERE JML.Learning_Item_Type = 1 AND JU.User_Id = @userId AND LJ.Journey_Id = @journeyId
UNION
SELECT LJ.Journey_Name, AA.Completed_On as completedOn, LJ.Journey_MetaData as journeyMeta
FROM Journey_Users JU
JOIN Learner_Journeys LJ on JU.Journey_Id = LJ.Journey_Id
JOIN Journey_Mandatory_Learning JML on JML.Journey_Id = LJ.Journey_Id
JOIN Artifacts A on JML.Learning_Item_Id = A.Id and JML.Learning_Item_Type = 2
JOIN Artifact_Audiences AA on AA.Artifact_Id = A.Artifact_Id and AA.User_Id = @userId
WHERE JML.Learning_Item_Type = 2 AND JU.User_Id = @userId AND LJ.Journey_Id = @journeyId
UNION
SELECT LJ.Journey_Name, EA.Updated_On as completedOn, LJ.Journey_MetaData as journeyMeta
FROM Journey_Users JU
JOIN Learner_Journeys LJ on JU.Journey_Id = LJ.Journey_Id
JOIN Journey_Mandatory_Learning JML on JML.Journey_Id = LJ.Journey_Id and JML.Learning_Item_Type = 4
JOIN tmpJourneyDetails TJD on JML.Learning_Item_Id = TJD.evaluationId
JOIN Evaluation_Audiences EA on EA.Evaluation_Id = JML.Learning_Item_Id and EA.Evaluator_User_Id = @userId and EA.Evaluation_Run_Id = TJD.evaluationRunId and EA.Evaluation_Status = 1
WHERE JML.Learning_Item_Type = 4 AND JU.User_Id = @userId AND LJ.Journey_Id = @journeyId;

SELECT * FROM tmpTable ORDER BY completedOn DESC LIMIT 1;
