
SET IDENTITY_INSERT Constants_Role_Permissions ON

INSERT INTO [dbo].[Constants_Role_Permissions]
           ([User_Role_Permission_Id] 
		   ,[User_Role_Permission_Name]
           ,[User_Role_Permission_Segment]
           ,[User_Role_Permission_Level]
           ,[User_Role_Permission_Context_Id])
     VALUES
           (127
		   ,'Add new {term_lesson_*}'
           ,'K12'
           ,'Course'
           ,4)

SET IDENTITY_INSERT Constants_Role_Permissions OFF

UPDATE Constants_Role_Permissions
SET User_Role_Permission_Name = 'Create Master {term_lesson_1} Plans'
where User_Role_Permission_Id = 120
