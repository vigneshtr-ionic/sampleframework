UPDATE
    Modules
SET
    Module_Metadata = JSON_MODIFY(
        Module_Metadata,
        '$.meetingEndTime',
        @meetingEndTime
    )
WHERE
    Module_id = @moduleId
UPDATE
    Modules
SET
    Module_Metadata = JSON_MODIFY(
        Module_Metadata,
        '$.participantsCount',
        @participantsCount
    )
WHERE
    Module_id = @moduleId