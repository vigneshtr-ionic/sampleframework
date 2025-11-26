-- Insert into Module_Batch_Instructors_DELETED
INSERT INTO
    Module_Batch_Instructors_DELETED (
        Module_Id,
        Batch_Id,
        Instructor_User_Id,
        Updated_On,
        Instructor_Rating
    )
SELECT
    MBI.Module_Id,
    MBI.Batch_Id,
    MBI.Instructor_User_Id,
    MBI.Updated_On,
    MBI.Instructor_Rating
FROM
    Module_Batch_Instructors MBI
    JOIN (
        SELECT
            jsonb_array_elements_text(@batchIds:: jsonb) AS BatchId
    ) ID ON ID.BatchId:: INT = MBI.Batch_Id
WHERE
    MBI.Module_Id = @moduleId;

-- Delete from Module_Batch_Instructors
DELETE FROM
    Module_Batch_Instructors MBI USING (
        SELECT
            jsonb_array_elements_text(@batchIds:: jsonb) AS BatchId
    ) ID
WHERE
    ID.BatchId:: INT = MBI.Batch_Id
    AND MBI.Module_Id = @moduleId;

-- Insert into Module_Batches_DELETED
INSERT INTO
    Module_Batches_DELETED (
        Module_Id,
        Batch_Id,
        Batch_Name,
        Batch_Start_Date,
        Batch_End_Date,
        Batch_MetaData,
        Batch_Status,
        Updated_On,
        Created_By,
        Created_On
    )
SELECT
    MB.Module_Id,
    MB.Batch_Id,
    MB.Batch_Name,
    MB.Batch_Start_Date,
    MB.Batch_End_Date,
    MB.Batch_MetaData,
    MB.Batch_Status,
    MB.Updated_On,
    MB.Created_By,
    MB.Created_On
FROM
    Module_Batches MB
    JOIN (
        SELECT
            jsonb_array_elements_text(@batchIds:: jsonb) AS BatchId
    ) ID ON ID.BatchId:: INT = MB.Batch_Id
WHERE
    MB.Module_Id = @moduleId;

-- Delete from Module_Batches
DELETE FROM
    Module_Batches MB USING (
        SELECT
            jsonb_array_elements_text(@batchIds:: jsonb) AS BatchId
    ) ID
WHERE
    ID.BatchId:: INT = MB.Batch_Id
    AND MB.Module_Id = @moduleId;