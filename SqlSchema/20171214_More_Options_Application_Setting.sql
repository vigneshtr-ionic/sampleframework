
INSERT INTO [dbo].[Application_Settings]
           ([Setting_Id]
           ,[Setting_Name]
           ,[Setting_Value]
           ,[Updated_On])
     VALUES
           (22
           ,'Display ''More'' option on Top Navigation bar'
           ,'false'
           ,GETUTCDATE())
GO


INSERT INTO [dbo].[Application_Settings]
           ([Setting_Id]
           ,[Setting_Name]
           ,[Setting_Value]
           ,[Updated_On])
     VALUES
           (23
           ,'Text to display in place of ''More'''
           ,''
           ,GETUTCDATE())
GO


INSERT INTO [dbo].[Application_Settings]
           ([Setting_Id]
           ,[Setting_Name]
           ,[Setting_Value]
           ,[Updated_On])
     VALUES
           (24
           ,'What menu options to display under ''More''?'
           ,''
           ,GETUTCDATE())
GO

