DECLARE @SkillMasterId INT = 0;
SELECT TOP 1  @SkillMasterId = User_Id FROM Users where CHARINDEX('1', User_Contexts) > 4

IF @SkillMasterId > 0
BEGIN
	INSERT INTO [dbo].[Programs]
			   ([Program_Name]
			   ,[Program_Image_Url]
			   ,[Program_Skills_Count]
			   ,[Program_Created_By]
			   ,[Updated_On])
		 VALUES
			   ('Default Program'
			   ,NULL
			   ,0
			   ,(select TOP 1 User_Id FROM Users where CHARINDEX('1', User_Contexts) > 0)
			   ,GETUTCDATE())
	GO
END

UPDATE Skills SET Program_Id = 1
GO
UPDATE BuzzPosts SET Buzz_Context_Id = 1 WHERE BuzzPost_Share_Type IN (1,2)
GO

UPDATE Programs 
SET Program_Skills_Count = (select COUNT(*) FROM Skills where Program_Id = 1)
where Program_Id = 1
GO