
SET IDENTITY_INSERT Constants_Role_Permissions ON

INSERT INTO [dbo].[Constants_Role_Permissions]
           ([User_Role_Permission_Id] 
		   ,[User_Role_Permission_Name]
           ,[User_Role_Permission_Segment]
           ,[User_Role_Permission_Level]
           ,[User_Role_Permission_Context_Id])
     VALUES
           (133
		   ,'Attend a Live Class'
           ,'K12'
           ,'Course'
           ,5)
GO

SET IDENTITY_INSERT Constants_Role_Permissions OFF

