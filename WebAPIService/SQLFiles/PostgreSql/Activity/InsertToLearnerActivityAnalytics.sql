INSERT INTO Learner_Activity_Analytics (Activity_Id, Start_Time, End_Time, User_Id, Meta_Data, Updated_On, Is_Accessed_Online)
VALUES (@activityId, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP, @userId, '{}'::jsonb, CURRENT_TIMESTAMP, TRUE)
RETURNING Activity_Id;