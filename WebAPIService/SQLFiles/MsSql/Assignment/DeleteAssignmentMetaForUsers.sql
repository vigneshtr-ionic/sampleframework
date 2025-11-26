
CREATE TABLE #AssignmentIds (
    Assignment_Id INT
);

-- Insert parsed IDs into temp table using OPENJSON
INSERT INTO #AssignmentIds (Assignment_Id)
SELECT value
FROM OPENJSON(@assignmentIds);

-- Delete using join
DELETE APM
FROM Assignment_Participants_Metadata APM
JOIN #AssignmentIds AIDs ON APM.Assignment_Id = AIDs.Assignment_Id
WHERE APM.Participant_User_Id = @userId;