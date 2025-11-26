
INSERT INTO [dbo].[Application_Settings]
           ([Setting_Id]
           ,[Setting_Name]
           ,[Setting_Value]
           ,[Updated_On])
     VALUES
           (10
           ,'Display ''Contact Us'' option under Help Menu'
           ,'false'
           ,GETUTCDATE())
GO


INSERT INTO [dbo].[Application_Settings]
           ([Setting_Id]
           ,[Setting_Name]
           ,[Setting_Value]
           ,[Updated_On])
     VALUES
           (11
           ,'Text to display in place of ''Contact Us'''
           ,''
           ,GETUTCDATE())
GO


INSERT INTO [dbo].[Application_Settings]
           ([Setting_Id]
           ,[Setting_Name]
           ,[Setting_Value]
           ,[Updated_On])
     VALUES
           (12
           ,'What to display inside ''Contact Us''?'
           ,''
           ,GETUTCDATE())
GO

