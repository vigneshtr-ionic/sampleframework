UPDATE
    Learning_Context_User_Mapping
SET
    Is_Processed = 1,
    Processed_On = @processedOn
WHERE
    Context_Id = @moduleId
    AND Context_Type = @contextType