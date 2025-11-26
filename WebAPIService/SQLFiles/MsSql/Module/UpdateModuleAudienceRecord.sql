UPDATE
    ma
SET
    ma.Audience_Metadata = uma.Audience_Metadata,
    ma.Updated_On = CONVERT(datetime2(3), uma.Updated_On, 127),
    ma.Started_On = CONVERT(datetime2(3), uma.Started_On, 127),
    ma.Completed_On = CONVERT(datetime2(3), uma.Completed_On, 127),
    ma.Is_Complete = uma.Is_Complete,
    ma.Completion_Percentage = uma.Completion_Percentage,
    ma.Cumulative_Time_Spent = uma.Cumulative_Time_Spent,
    ma.Participation_Log = uma.Participation_Log
FROM
    module_audiences ma
    JOIN OPENJSON(@updateModuleAudience) WITH (
        Module_ID int,
        User_Id int,
        Audience_Metadata nvarchar(max),
        Updated_On nvarchar(max),
        Is_Complete bit,
        Completed_On nvarchar(max),
        Completion_Percentage float,
        Started_On nvarchar(max),
        Cumulative_Time_Spent int,
        Participation_Log nvarchar(max)
    ) uma ON uma.module_id = ma.module_Id
    AND ma.user_id = uma.user_id