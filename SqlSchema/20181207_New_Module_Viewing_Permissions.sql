
SET IDENTITY_INSERT Constants_Role_Permissions ON

INSERT INTO [dbo].[Constants_Role_Permissions]
           ([User_Role_Permission_Id] 
		   ,[User_Role_Permission_Name]
           ,[User_Role_Permission_Segment]
           ,[User_Role_Permission_Level]
           ,[User_Role_Permission_Context_Id])
     VALUES
           (27
		   ,'View {term_selfpaced_module_n}'
           ,'Corporate'
           ,'Skill'
           ,'1')
GO

INSERT INTO [dbo].[Constants_Role_Permissions]
           ([User_Role_Permission_Id] 
		   ,[User_Role_Permission_Name]
           ,[User_Role_Permission_Segment]
           ,[User_Role_Permission_Level]
           ,[User_Role_Permission_Context_Id])
     VALUES
           (28
		   ,'View {term_mooc_module_n}'
           ,'Corporate'
           ,'Skill'
           ,'1')
GO

SET IDENTITY_INSERT Constants_Role_Permissions OFF
