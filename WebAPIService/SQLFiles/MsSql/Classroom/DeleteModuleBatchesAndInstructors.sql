INSERT INTO
    Module_Batch_Instructors_DELETED (
        Module_Id,
        Batch_Id,
        Instructor_User_Id,
        Updated_On,
        Instructor_Rating
    )
SELECT
    Module_Id,
    Batch_Id,
    Instructor_User_Id,
    Updated_On,
    Instructor_Rating
FROM
    Module_Batch_Instructors MBI
    JOIN (
        SELECT
            value AS BatchId
        FROM
            OPENJSON(@batchIds)
    ) ID ON ID.BatchId = Batch_id
WHERE
    MBI.Module_Id = @moduleId

DELETE MBI
FROM
    Module_Batch_Instructors MBI
    JOIN (
        SELECT
            value AS BatchId
        FROM
            OPENJSON(@batchIds)
    ) ID ON ID.BatchId = Batch_id
WHERE
    MBI.Module_Id = @moduleId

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
FROM
    Module_Batches MB
    JOIN (
        SELECT
            value AS BatchId
        FROM
            OPENJSON(@batchIds)
    ) ID ON ID.BatchId = Batch_id
WHERE
    MB.Module_Id = @moduleId

DELETE MB
FROM
    Module_Batches MB
    JOIN (
        SELECT
            value AS BatchId
        FROM
            OPENJSON(@batchIds)
    ) ID ON ID.BatchId = Batch_id
WHERE
    MB.Module_Id = @moduleId