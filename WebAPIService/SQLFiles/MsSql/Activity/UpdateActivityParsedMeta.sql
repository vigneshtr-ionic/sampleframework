UPDATE
    Activities
SET
    Activity_Meta_Information = JSON_Modify(
        ISNULL(NULLIF(Activity_meta_information, ''), '{}'),
        '$.activityParsingStatus',
        @activityParsingStatus
    )
WHERE
    Activity_ID IN @activityIds