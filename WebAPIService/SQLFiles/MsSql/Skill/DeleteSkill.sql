DECLARE @specificContext INT = 3;

SELECT Skill_Name FROM Skills
WHERE Skill_ID = @skillId;

SELECT BuzzPost_Id FROM BuzzPosts
WHERE BuzzPost_Share_Type = @specificContext AND Buzz_Context_Id = @skillId;

SELECT TOP 1 Program_Type
FROM Programs
WHERE Program_Id = (SELECT Program_Id FROM Skills WHERE Skill_ID = @skillId);

BEGIN TRANSACTION
BEGIN TRY
	DELETE FROM Skill_Topics 
	WHERE Skill_ID = @skillId;

	DELETE FROM Learner_Skill_Analytics 
	WHERE Skill_ID = @skillId;

	DELETE FROM Skill_Users_Mapping 
	WHERE Skill_ID = @skillId;

	DELETE FROM UDFS_Mapping_Skill_Associations 
	WHERE Skill_ID = @skillId;

	IF OBJECT_ID('Business_Role_Skills_Mapping', 'U') IS NOT NULL
    BEGIN
        DELETE FROM Business_Role_Skills_Mapping 
        WHERE Skill_ID = @skillId;
    END

    IF OBJECT_ID('Coaching_Skill_Mapping', 'U') IS NOT NULL
    BEGIN
        DELETE FROM Coaching_Skill_Mapping 
        WHERE Skill_ID = @skillId;
    END

    IF OBJECT_ID('User_Skill_Progress', 'U') IS NOT NULL
    BEGIN
        DELETE FROM User_Skill_Progress 
        WHERE Skill_ID = @skillId;
    END

	DELETE FROM Skills 
	WHERE Skill_ID = @skillId;
COMMIT TRANSACTION
END TRY

BEGIN CATCH
ROLLBACK TRANSACTION
END CATCH