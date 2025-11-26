WITH tblUserIds AS (
    SELECT json_array_elements_text(@userIds::json)::int AS userId
)
SELECT DISTINCT
       gradedByUserId AS UserId,
       First_Name AS FirstName,
       Last_Name AS LastName
FROM
(
    SELECT grades.gradedByUserId
    FROM Question_User_Responses qr
    CROSS JOIN LATERAL (
        SELECT json_data->>'gradedByUserId' AS gradedByUserId
        FROM jsonb_array_elements(qr.User_Response_MetaData::jsonb->'additionalEvaluations') AS json_data
        WHERE qr.User_Response_MetaData IS JSON
    ) AS grades
    JOIN Question_Collection qc ON qr.Question_Id = qc.Question_Id
    WHERE qc.Question_Context_Type = 2 AND qr.User_Response_MetaData IS JSON
) a
JOIN tblUserIds ON a.gradedByUserId::int = tblUserIds.userId
JOIN Users ON a.gradedByUserId::int = Users.User_Id;