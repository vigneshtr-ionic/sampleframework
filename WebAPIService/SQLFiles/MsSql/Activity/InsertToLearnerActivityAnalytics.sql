INSERT INTO 
Learner_Activity_Analytics (Activity_Id,Start_Time,End_Time,User_Id,Meta_Data,Updated_On,Is_Accessed_Online)
VALUES (@activityId,getutcdate(),getutcdate(),@userId,'',getutcdate(), 1);

SELECT CAST(SCOPE_IDENTITY() AS INT);