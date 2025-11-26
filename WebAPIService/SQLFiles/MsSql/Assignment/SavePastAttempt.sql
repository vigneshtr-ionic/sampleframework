DECLARE @rows int;

INSERT INTO Assignment_Participants_Past_Attempts (
    Assignment_Id,
    Participant_User_Id,
    Participant_Status,
    Submitted_On,
    Timespent,
    Attempt_Number,
    Updated_On
)
SELECT
    Assignment_Id,
    Participant_User_Id,
    Participant_Status,
    Submitted_On,
    Timespent,
    @attemptNumber as Attempt_Number,
    Updated_On
FROM
    Assignment_Participants
WHERE
    Assignment_Id = @assignmentId
    AND Participant_User_Id = @userId;

SET @rows = @@ROWCOUNT;

IF (@rows = 1)
BEGIN
    DELETE FROM Assignment_Participants
    WHERE Assignment_Id = @assignmentId
      AND Participant_User_Id = @userId;
END

DELETE FROM Learner_Activity_Completion
WHERE Activity_Id = @assignmentId
  AND User_Id = @userId;

INSERT INTO Question_User_Responses_Past_Attempts (
    Question_Id,
    User_Id,
    User_Response,
    User_Response_MetaData,
    Attempt_Number,
    Updated_On
)
SELECT
    qur.Question_Id,
    User_Id,
    User_Response,
    User_Response_MetaData,
    @attemptNumber as Attempt_Number,
    qur.Updated_On
FROM
    Question_User_Responses qur
    JOIN Question_Collection qc ON qur.Question_Id = qc.Question_Id
WHERE
    User_Id = @userId
    AND qc.Question_Context_Id = @assignmentId;

SET @rows = @@ROWCOUNT;

IF (@rows > 0)
BEGIN
    DELETE FROM Question_User_Responses
    WHERE User_Id = @userId
      AND Question_Id IN (
          SELECT Question_Id
          FROM Question_Collection
          WHERE Question_Context_Id = @assignmentId
      );
END
