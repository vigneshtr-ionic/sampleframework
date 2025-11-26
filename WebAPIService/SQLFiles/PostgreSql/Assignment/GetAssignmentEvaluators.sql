SELECT
    DISTINCT evaluatorId::int
FROM
    Assignment_Participants AP
    CROSS JOIN LATERAL jsonb_array_elements_text(AP.Participant_Metadata :: jsonb) AS e(evaluatorId)
WHERE
    AP.Assignment_Id = @assignmentId;