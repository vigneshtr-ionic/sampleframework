DROP TABLE IF EXISTS #tempUserIdTbl
DROP TABLE IF EXISTS #tmpItemComplete
DROP TABLE IF EXISTS #tmprunId

CREATE TABLE #tempUserIdTbl(userId INT)
CREATE TABLE #tmprunId
(
    Journey_Id INT,
    Evaluation_Id INT,
    Evaluation_Run_Id INT,
    User_Id INT
) CREATE TABLE #tmpItemComplete
(
    userId INT,
    itemId int,
    itemType int,
    completePercentage int
)
INSERT INTO
    #tempUserIdTbl 
SELECT VALUE FROM OPENJSON(@userIds)

INSERT INTO
    #tmprunId
SELECT
    jm.Journey_Id,
    Evaluation_Id,
    Evaluation_Run_Id,
    ju.User_Id
FROM
    Journey_Mandatory_Learning jm
    INNER JOIN Journey_Users ju ON jm.Journey_Id = ju.Journey_Id
    CROSS APPLY OPENJSON(ju.Journey_User_Meta) WITH(
        EvaluationRuns nvarchar(MAX) '$.evaluationRuns' AS JSON
    )
    CROSS APPLY OPENJSON(EvaluationRuns) WITH (
        LaunchDay INT '$.launchDay',
        Evaluation nvarchar(max) '$.evaluations' AS JSON
    )
    CROSS APPLY OPENJSON(Evaluation) WITH (
        Evaluation_Id INT '$.evaluationId',
        Evaluation_Run_Id INT '$.evaluationRunId'
    )
WHERE
    jm.Journey_Id = @journeyId
GROUP BY
    jm.Journey_Id,
    Evaluation_Id,
    Evaluation_Run_Id,
    ju.User_Id
INSERT INTO
    #tmpItemComplete (userId,itemId,itemtype,completePercentage)
    (
        SELECT
            ju.user_Id,
            jml.Learning_Item_Id,
            jml.Learning_Item_Type,
            cast(ma.Completion_Percentage AS int)
        FROM
            Journey_Mandatory_Learning jml
            JOIN journey_users ju ON jml.Journey_Id = ju.Journey_Id
            JOIN #tempUserIdTbl tmpUsers on ju.User_Id = tmpUsers.userId
            JOIN Module_Audiences AS ma ON jml.Learning_Item_Id = ma.Module_Id
            AND ma.User_Id = ju.User_Id
            AND jml.Learning_Item_Type = 1
        WHERE
            jml.Journey_Id = @journeyId
        UNION
        SELECT
            ju.user_Id,
            jml.Learning_Item_Id,
            jml.Learning_Item_Type,
            CASE
                WHEN aa.Is_Complete = 1 THEN 100
                ELSE 0
            END
        FROM
            Journey_Mandatory_Learning jml
            JOIN journey_users ju ON jml.Journey_Id = ju.Journey_Id
            JOIN #tempUserIdTbl tmpUsers on ju.User_Id = tmpUsers.userId
            JOIN Artifacts AS a ON jml.Learning_Item_Id = a.id
            AND jml.Learning_Item_Type = 2
            JOIN Artifact_Audiences aa ON a.Artifact_Id = aa.Artifact_Id
            AND tmpUsers.userId = aa.User_Id
        WHERE
            jml.Journey_Id = @journeyId
        UNION
        SELECT
            ju.user_Id,
            jml.Learning_Item_Id,
            jml.Learning_Item_Type,
            CASE
                WHEN Avg(ea.Evaluation_Status) = 1 THEN 100
                ELSE 0
            END
        FROM
            Journey_Mandatory_Learning jml
            JOIN journey_users ju ON jml.Journey_Id = ju.Journey_Id
            JOIN #tempUserIdTbl tmpUsers on ju.User_Id = tmpUsers.userId
            JOIN #tmprunId  on ju.User_Id = #tmprunId.User_Id and #tmprunId.Evaluation_Id = jml.Learning_Item_Id and jml.Learning_Item_Type = 4
            JOIN Evaluations AS e ON jml.Learning_Item_Id = e.Evaluation_Id
            JOIN Evaluation_Audiences ea ON ea.Evaluation_Id = e.Evaluation_Id
            AND tmpUsers.userId = ea.Evaluatee_User_Id
            AND #tmprunId.Evaluation_Run_Id = ea.Evaluation_Run_Id
        WHERE
            jml.Journey_Id = @journeyId
            AND e.Evaluation_Type <> 5
        GROUP BY
            ju.User_Id,
            jml.Learning_Item_Id,
            jml.Learning_Item_Type
        UNION
        SELECT
            ju.user_Id,
            jml.Learning_Item_Id,
            jml.Learning_Item_Type,
            CASE
                WHEN ISNULL(ea.Evaluation_Status, 0) = 7 THEN 100
                ELSE 0
            END
        FROM
            Journey_Mandatory_Learning jml
            JOIN journey_users ju ON jml.Journey_Id = ju.Journey_Id
            JOIN #tempUserIdTbl tmpUsers on ju.User_Id = tmpUsers.userId
            JOIN OJT O ON O.OJT_Id = jml.Learning_Item_Id
            JOIN Evaluations E ON E.Evaluation_Entity_Id = O.OJT_Id
            JOIN Evaluation_Runs ER ON ER.Evaluation_Id = E.Evaluation_Id
            LEFT JOIN Evaluation_Audiences ea ON ea.Evaluation_Id = E.Evaluation_Id
            AND ER.Evaluation_Run_Id = ea.Evaluation_Run_Id
            AND tmpUsers.userId = ea.Evaluatee_User_Id
        WHERE
            jml.Journey_Id = @journeyId
            AND E.Evaluation_Type = 5
            AND jml.Learning_Item_Type = 5
    )
SELECT
    userId,
    itemId,
    itemType,
    completePercentage AS completionPercentage
FROM
    #tmpItemComplete 
ORDER BY 
    userId