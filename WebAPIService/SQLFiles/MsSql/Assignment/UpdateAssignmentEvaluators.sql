DECLARE @submittedAndGraded INT = 2; 
DROP TABLE IF EXISTS #tblAssignmentParticipants, #tblNewEvaluators

CREATE TABLE #tblAssignmentParticipants
(
    userId INT
);

CREATE TABLE #tblNewEvaluators
(
    evaluatorId INT,
    userId INT
);

-- Get all participants who have submitted and been graded
INSERT INTO #tblAssignmentParticipants
SELECT
    Participant_User_Id
FROM
    Assignment_Participants
WHERE
    Assignment_Id = @assignmentId
    AND Participant_Status = @submittedAndGraded;

-- Parse the new evaluators JSON into a temp table
INSERT INTO #tblNewEvaluators 
SELECT
    CAST(value AS INT) AS evaluatorId,
    userId
FROM
    #tblAssignmentParticipants
    CROSS APPLY OPENJSON(@newEvaluators);

-- Delete evaluators that are not in the new list
DELETE FROM Assignment_Participants_Metadata
WHERE Assignment_Id = @assignmentId
AND Evaluator_Id NOT IN (SELECT evaluatorId FROM #tblNewEvaluators);

-- Insert new evaluators that don't already exist
INSERT INTO Assignment_Participants_Metadata
    (Assignment_Id, Participant_User_Id, Evaluator_Id, Is_Evaluated, Updated_On)
SELECT 
    @assignmentId,
    ne.userId,
    ne.evaluatorId,
    0, -- Set Is_Evaluated to false for new evaluators
    GETDATE()
FROM 
    #tblNewEvaluators ne
LEFT JOIN 
    Assignment_Participants_Metadata apm 
    ON apm.Assignment_Id = @assignmentId 
    AND apm.Participant_User_Id = ne.userId 
    AND apm.Evaluator_Id = ne.evaluatorId
WHERE 
    apm.Participant_User_Id IS NULL;
