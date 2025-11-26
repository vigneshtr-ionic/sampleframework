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
    JOIN (
        SELECT
            value
        FROM
            OPENJSON(@batchIds)
    ) AS InputBatch ON MBI.Module_Id = @moduleId
    AND InputBatch.value = MBI.Batch_Id
    JOIN Users U ON MBI.Instructor_User_Id = U.User_Id