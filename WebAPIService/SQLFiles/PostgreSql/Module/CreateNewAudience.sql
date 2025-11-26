INSERT INTO
    Module_Audiences (
        Module_ID,
        User_Id,
        Audience_Metadata,
        Updated_On,
        Published_On,
        Completion_Due_Date,
        Is_Replay_Accessible,
        Enrollment_Type,
        Participation_Log
    )
SELECT
    @moduleId,
    value,
    @metaData,
    @time,
    @publishedDate,
    @dueDate,
    @IsReplyAccessible,
    @enrollment,
    @participantlog
FROM
    (SELECT
    (jsonb_array_elements(@userIds::jsonb))::int as value) as value