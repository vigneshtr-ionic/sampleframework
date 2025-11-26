UPDATE
    module_audiences
SET
    Is_Complete = @Is_Complete,
    Completion_Percentage = @Completion_Percentage,
    Updated_On = @Updated_On,
    Participation_Log = @Participation_Log,
    Participant_Duration = @Participant_Duration,
    Is_Replay_Accessible = @Is_Replay_Accessible,
    Audience_Metadata = @Audience_Metadata,
    Last_Accessed_On = @Last_Accessed_On,
    Cumulative_Time_Spent = @Cumulative_Time_Spent,
    Completed_On = @Completed_On,
    Enrollment_Type = @Enrollment_Type,
    Started_On = @Started_On,
    Published_On = @Published_On,
    Completion_Due_Date = @Completion_Due_Date,
    Average_Score = @Average_Score
WHERE
    module_id = @Module_ID
    AND user_id = @User_Id