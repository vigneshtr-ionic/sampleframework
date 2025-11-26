
SET IDENTITY_INSERT Constants_Role_Permissions ON

INSERT INTO [dbo].[Constants_Role_Permissions]
           ([User_Role_Permission_Id] 
		   ,[User_Role_Permission_Name]
           ,[User_Role_Permission_Segment]
           ,[User_Role_Permission_Level]
           ,[User_Role_Permission_Context_Id])
     VALUES
           (23
		   ,'Reply to a post in {term_buzz_*}'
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
           (24
		   ,'Reply to a post in {term_buzz_*}'
           ,'Corporate'
           ,'Skill'
           ,'2')
GO

INSERT INTO [dbo].[Constants_Role_Permissions]
           ([User_Role_Permission_Id] 
		   ,[User_Role_Permission_Name]
           ,[User_Role_Permission_Segment]
           ,[User_Role_Permission_Level]
           ,[User_Role_Permission_Context_Id])
     VALUES
           (128
		   ,'Reply to a post in {term_buzz_*}'
           ,'K12'
           ,'Course'
           ,'4')
GO

INSERT INTO [dbo].[Constants_Role_Permissions]
           ([User_Role_Permission_Id] 
		   ,[User_Role_Permission_Name]
           ,[User_Role_Permission_Segment]
           ,[User_Role_Permission_Level]
           ,[User_Role_Permission_Context_Id])
     VALUES
           (132
		   ,'Reply to a post in {term_buzz_*}'
           ,'K12'
           ,'Course'
           ,'5')
GO

SET IDENTITY_INSERT Constants_Role_Permissions OFF



