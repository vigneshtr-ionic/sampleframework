SELECT
    json_build_object(
        'module_id', ma.module_id,
        'User_Id', ma.User_Id,
        'Audience_Metadata', ma.Audience_Metadata,
        'Updated_On', ma.Updated_On,
        'Is_Complete', ma.Is_Complete,
        'Completed_On', ma.Completed_On,
        'Completion_Percentage', ma.Completion_Percentage,
        'Started_On', ma.Started_On,
        'Cumulative_Time_Spent', ma.Cumulative_Time_Spent,
        'Participation_Log', ma.Participation_Log
    ) AS audienceRecord,
    u.user_Id,
    u.email,
    u.first_name,
    u.last_name,
    m.module_name,
    m.Module_Description,
    s.Skill_name
FROM
    Module_Audiences ma
    JOIN Modules m ON m.module_Id = ma.module_id
    JOIN Skills s ON s.skill_id = m.skill_id
    JOIN users u ON u.user_id = ma.user_id
WHERE
    ma.module_id = @moduleId