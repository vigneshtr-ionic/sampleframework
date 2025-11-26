SELECT
    DISTINCT APM.Evaluator_Id as evaluatorId
FROM
    Assignment_Participants_Metadata APM
WHERE
    APM.Assignment_Id = @assignmentId