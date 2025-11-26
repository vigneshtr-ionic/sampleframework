DECLARE @userJson NVARCHAR(MAX) = (
    SELECT Journey_User_Meta 
    FROM Journey_Users 
    WHERE user_id = @userId 
    AND journey_id = @journeyId
);

DROP TABLE IF EXISTS #tmpJourneyDetails;
CREATE TABLE #tmpJourneyDetails (
    evaluationRunId INT,
    evaluationId INT,
    launchDay INT,
    launchDayKey NVARCHAR(MAX),
    evaluationKey NVARCHAR(MAX)
);

INSERT INTO #tmpJourneyDetails
SELECT
    NULL,
    Learning_Item_Id,
    Launch_Day,
    CONCAT('launchDay_', CAST(Launch_Day AS NVARCHAR(100))),
    CONCAT('evaluationId_', CAST(Learning_Item_Id AS NVARCHAR(100)))
FROM
    Journey_Mandatory_Learning 
WHERE 
    Journey_Id = @journeyId 
    AND Learning_Item_Type = 4;

IF @userJson IS NOT NULL 
    AND (
        SELECT CAST(JSON_QUERY(@userJson, '$.evaluationRunDetails') AS NVARCHAR(MAX))
    ) IS NOT NULL
BEGIN
    UPDATE #tmpJourneyDetails 
    SET evaluationRunId = (
        SELECT JSON_VALUE(
            @userJson, 
            CONCAT('$.evaluationRunDetails.', launchDayKey, '.', evaluationKey)
        )
    );
END

DROP TABLE IF EXISTS #tmpTable;
CREATE TABLE #tmpTable (
    journeyName NVARCHAR(MAX),
    journeyMeta NVARCHAR(MAX),
    completedOn DATETIME
);

INSERT INTO #tmpTable(journeyName, completedOn, journeyMeta)
SELECT 
    LJ.Journey_Name AS journeyName, 
    MA.Completed_On AS completedOn, 
    LJ.Journey_MetaData AS journeyMeta
FROM 
    Journey_Users JU
JOIN 
    Learner_Journeys LJ ON JU.Journey_Id = LJ.Journey_Id
JOIN 
    Journey_Mandatory_Learning JML ON JML.Journey_Id = LJ.Journey_Id
JOIN 
    Module_Audiences MA ON MA.Module_ID = JML.Learning_Item_Id 
    AND MA.User_Id = @userId 
    AND JML.Learning_Item_Type = 1
WHERE 
    JML.Learning_Item_Type = 1 
    AND JU.User_Id = @userId 
    AND LJ.Journey_Id = @journeyId
UNION
SELECT 
    LJ.Journey_Name, 
    AA.Completed_On AS completedOn, 
    LJ.Journey_MetaData AS journeyMeta
FROM 
    Journey_Users JU
JOIN 
    Learner_Journeys LJ ON JU.Journey_Id = LJ.Journey_Id
JOIN 
    Journey_Mandatory_Learning JML ON JML.Journey_Id = LJ.Journey_Id
JOIN 
    Artifacts A ON JML.Learning_Item_Id = A.Id 
    AND JML.Learning_Item_Type = 2
JOIN 
    Artifact_Audiences AA ON AA.Artifact_Id = A.Artifact_Id 
    AND AA.User_Id = @userId
WHERE 
    JML.Learning_Item_Type = 2 
    AND JU.User_Id = @userId 
    AND LJ.Journey_Id = @journeyId
UNION
SELECT 
    LJ.Journey_Name, 
    EA.Updated_On AS completedOn, 
    LJ.Journey_MetaData AS journeyMeta
FROM 
    Journey_Users JU
JOIN 
    Learner_Journeys LJ ON JU.Journey_Id = LJ.Journey_Id
JOIN 
    Journey_Mandatory_Learning JML ON JML.Journey_Id = LJ.Journey_Id 
    AND JML.Learning_Item_Type = 4
JOIN 
    #tmpJourneyDetails TJD ON JML.Learning_Item_Id = TJD.evaluationId
JOIN 
    Evaluation_Audiences EA ON EA.Evaluation_Id = JML.Learning_Item_Id 
    AND EA.Evaluator_User_Id = @userId 
    AND EA.Evaluation_Run_Id = TJD.evaluationRunId 
    AND EA.Evaluation_Status = 1
WHERE 
    JML.Learning_Item_Type = 4 
    AND JU.User_Id = @userId 
    AND LJ.Journey_Id = @journeyId;

SELECT TOP 1 * 
FROM #tmpTable 
ORDER BY completedOn DESC;