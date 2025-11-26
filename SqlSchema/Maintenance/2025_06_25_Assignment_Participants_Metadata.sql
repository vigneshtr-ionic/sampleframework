CREATE TABLE Assignment_Participants_Metadata (
    Assignment_Id INT NOT NULL,
    Participant_User_Id INT NOT NULL,
    Evaluator_Id INT NOT NULL,
    Is_Evaluated BIT NOT NULL,
    Updated_On DATETIME NOT NULL DEFAULT GETDATE()
);

CREATE CLUSTERED INDEX IX_AssignmentParticipantsMetadata_Assignment_Participant_Assignment_Id_Participant_User_Id_Evaluator_Id
ON Assignment_Participants_Metadata (Assignment_Id, Participant_User_Id,Evaluator_Id);

INSERT INTO Assignment_Participants_Metadata (
    Assignment_Id,
    Participant_User_Id,
    Evaluator_Id,
    Is_Evaluated,
    Updated_On
)
SELECT 
    ap.Assignment_Id,
    ap.Participant_User_Id,
    JSON_VALUE(m.value, '$.evaluatorId') AS Evaluator_Id,
    CAST(CASE WHEN JSON_VALUE(m.value, '$.isEvaluated') = 'true' THEN 1 ELSE 0 END AS BIT) AS Is_Evaluated,
    ap.Updated_On
FROM 
    Assignment_Participants ap
CROSS APPLY 
    OPENJSON(ap.Participant_Metadata) AS m
WHERE
    ap.Participant_Metadata IS NOT NULL
    AND ISJSON(ap.Participant_Metadata) = 1
    AND JSON_VALUE(m.value, '$.evaluatorId') IS NOT NULL;

GO