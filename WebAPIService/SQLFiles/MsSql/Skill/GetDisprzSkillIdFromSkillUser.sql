DECLARE @learner INT = 2
 SELECT Disprz_Skill_Id 
    FROM Skills 
    WHERE Disprz_Skill_Id IS NOT NULL 
    AND Skill_ID IN (
        SELECT Skill_Id 
        FROM Skill_Users_mapping 
        WHERE User_ID = @userId
        AND User_Context_Id = @learner
    )