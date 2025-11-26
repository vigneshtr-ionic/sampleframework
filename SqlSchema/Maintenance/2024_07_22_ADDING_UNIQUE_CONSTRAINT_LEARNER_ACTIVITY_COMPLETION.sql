GO

WITH CTE AS (
    SELECT 
        activity_Id,
        user_id,
        ROW_NUMBER() OVER (PARTITION BY activity_Id, user_id ORDER BY completed_on DESC) AS row_num
    FROM 
        learner_Activity_completion
)
DELETE FROM CTE
WHERE row_num > 1;

GO

ALTER TABLE Learner_Activity_Completion
ADD CONSTRAINT UK_ActivityUserCompleted UNIQUE (Activity_Id, User_Id);

GO