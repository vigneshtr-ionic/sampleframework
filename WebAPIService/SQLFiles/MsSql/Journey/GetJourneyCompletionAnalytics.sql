CREATE TABLE #tblJourneyIds ( journeyId INT );
INSERT INTO
    #tblJourneyIds
SELECT
    value
FROM
    OPENJSON(@journeyIds);

CREATE TABLE #tblJourneyModuleIds ( journeyId INT,moduleCount INT );
INSERT INTO
    #tblJourneyModuleIds
SELECT
    journeyId,
    (
        SELECT
            count(Learning_Item_Type)
        FROM
            Journey_Mandatory_Learning
        WHERE
            Journey_Mandatory_Learning.Journey_Id = journeyId
            AND Order_No > 0
    )
FROM
    #tblJourneyIds

CREATE TABLE #tblJourneyUserAnalytics ( userId INT,journeyId INT,userPercentage INT, isJourneyCOmpleted INT);
INSERT INTO
    #tblJourneyUserAnalytics
SELECT
    td.User_Id AS userId,
    td.Journey_Id AS journeyId,
    CASE
        WHEN (moduleCount > 0) THEN (
            (
                ISNULL(sum(CAST(td.Is_Complete AS INT)), 0) * 100
            ) / moduleCount
        )
        ELSE 0
    END AS userPercentage,
    (
        CASE
            WHEN(
                ISNULL(sum(CAST(td.Is_Complete AS INT)), 0) = moduleCount
            ) THEN 1
            ELSE 0
        END
    ) AS isJourneyCOmpleted
FROM
    (
        SELECT
            ju.User_id,
            ju.Journey_Id,
            #tblJourneyModuleIds.moduleCount,
            jml.Learning_Item_Id AS Module_id,
            CASE
                WHEN (jml.Learning_Item_Type = 1) THEN ISNULL(me.Is_Complete, 0)
                WHEN (jml.Learning_Item_Type = 2) THEN ISNULL(aa.Is_Complete, 0)
                WHEN (jml.Learning_Item_Type = 4) THEN ISNULL(ea.Evaluation_Status, 0)
                ELSE 0
            END AS Is_complete
        FROM
            Journey_Users AS ju
            JOIN users AS u ON u.User_Id = ju.User_Id
            JOIN #tblJourneyModuleIds on #tblJourneyModuleIds.journeyId = ju.Journey_Id
            JOIN Journey_Mandatory_Learning AS jml ON jml.Journey_Id = ju.Journey_Id
            LEFT JOIN Module_Audiences AS me ON (
                jml.Learning_Item_Id = me.Module_ID
                AND ju.User_Id = me.User_Id
            )
            LEFT JOIN Artifacts AS a ON jml.Learning_Item_Id = a.Id
            LEFT JOIN Artifact_Audiences AS aa ON (
                a.Artifact_Id = aa.Artifact_Id
                AND aa.User_Id = ju.User_Id
            )
            LEFT JOIN Evaluation_Audiences AS ea ON (
                ea.Evaluatee_User_Id = ju.User_Id
                AND ea.Evaluation_Id = jml.Learning_Item_Type
                AND ea.Evaluation_Run_Id = cast(
                    JSON_VALUE(
                        ju.Journey_User_Meta,
                        '$.evaluationRuns[0].evaluations[0].evaluationRunId'
                    ) AS int
                )
            )
        WHERE
            u.User_Status <> 2
            AND ju.User_id = @userId
    ) AS td
GROUP BY
    td.User_Id,
    td.Journey_Id,
    td.moduleCount
SELECT
    journeyId,
    0 AS averageJourneyCompletion,
    userPercentage AS currUserCompletionPerc,
    0 AS completedUserCount
FROM
    #tblJourneyUserAnalytics as tjua group by journeyId,userPercentage