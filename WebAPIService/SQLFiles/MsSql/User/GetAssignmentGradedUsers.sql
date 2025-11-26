CREATE TABLE #tblUserIds
(
    userId INT
)

INSERT INTO #tblUserIds
SELECT value FROM OPENJSON(@userIds)

SELECT DISTINCT
       gradedByUserId AS UserId,
       First_Name AS FirstName,
       Last_Name AS LastName
FROM
(
    SELECT grades.gradedByUserId
    FROM Question_User_Responses qr
    CROSS APPLY
    (
        SELECT JSON_VALUE(qr.User_Response_MetaData, '$.gradedByUserId') AS gradedByUserId
        UNION
        SELECT gradedByUserId
        FROM OPENJSON(qr.User_Response_MetaData, '$.additionalEvaluations')
        WITH
        (
            gradedByUserId INT '$.gradedByUserId'
        )
    ) AS grades
    JOIN Question_Collection qc ON qr.Question_Id = qc.Question_Id
    WHERE qc.Question_Context_Type = 2
    AND (qr.User_Response_MetaData <> '' AND ISJSON(ISNULL(qr.User_Response_MetaData, '{}')) = 1)
) a
JOIN #tblUserIds ON a.gradedByUserId = #tblUserIds.userId
JOIN Users ON a.gradedByUserId = Users.User_Id
