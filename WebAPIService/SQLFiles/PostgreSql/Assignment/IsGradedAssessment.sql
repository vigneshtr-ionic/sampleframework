SELECT
    (Grading_Settings->> 'allowGrading')::boolean AS isGradedAssessment
FROM
    Assignments
WHERE
    Assignment_Id = @assignmentId
    AND Grading_Settings IS JSON