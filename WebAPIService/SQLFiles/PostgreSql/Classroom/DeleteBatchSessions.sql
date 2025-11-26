-- Insert into Batch_Sessions_DELETED
INSERT INTO
    Batch_Sessions_DELETED (
        Module_Id,
        Module_SessionRecord_Id,
        Session_Name,
        Session_Start_Date,
        Session_End_Date,
        Updated_On,
        Batch_id,
        Session_metadata
    )
SELECT
    BS.Module_Id,
    BS.Module_SessionRecord_Id,
    BS.Session_Name,
    BS.Session_Start_Date,
    BS.Session_End_Date,
    BS.Updated_On,
    BS.Batch_id,
    BS.Session_metadata
FROM
    Batch_Sessions BS
    JOIN (
        SELECT
            jsonb_array_elements_text(@sessionIds:: jsonb) AS SessionId
    ) ID ON ID.SessionId:: INT = BS.Module_SessionRecord_Id
WHERE
    BS.Module_Id = moduleId;

-- Delete from Batch_Sessions
DELETE FROM
    Batch_Sessions BS USING (
        SELECT
            jsonb_array_elements_text(@sessionIds:: jsonb) AS SessionId
    ) ID
WHERE
    ID.SessionId:: INT = BS.Module_SessionRecord_Id
    AND BS.Module_Id = @moduleId;