
SET IDENTITY_INSERT Constants_Role_Permissions ON

INSERT INTO [dbo].[Constants_Role_Permissions]
           ([User_Role_Permission_Id] 
		   ,[User_Role_Permission_Name]
           ,[User_Role_Permission_Segment]
           ,[User_Role_Permission_Level]
           ,[User_Role_Permission_Context_Id])
     VALUES
           (26
		   ,'Deliver {term_classroom_module_*}'
           ,'Corporate'
           ,'Skill'
           ,'1')
GO

SET IDENTITY_INSERT Constants_Role_Permissions OFF
