WITH batchIds AS (
    SELECT jsonb_array_elements_text(@batchIds::jsonb)::int AS value
)
SELECT
    MBI.Batch_Id AS batchId,
    MBI.Instructor_User_Id AS userId,
    MBI.Instructor_User_Id AS instructorId,
    U.User_Name AS userName,
    U.Display_Name AS instructorName,
    U.Email AS email,
    U.First_Name AS firstName,
    U.Last_Name AS lastName
FROM
    Module_Batch_Instructors MBI
    JOIN batchIds InputBatch ON InputBatch.value = MBI.Batch_Id
    AND MBI.Module_Id = @moduleId
    JOIN Users U ON MBI.Instructor_User_Id = U.User_Id