
INSERT INTO [dbo].[Application_Settings]
           ([Setting_Id]
           ,[Setting_Name]
           ,[Setting_Value]
           ,[Updated_On])
     VALUES
           (4
           ,'Disallow Students changing their Profile information'
           ,'false'
           ,GETUTCDATE())
GO


INSERT INTO [dbo].[Application_Settings]
           ([Setting_Id]
           ,[Setting_Name]
           ,[Setting_Value]
           ,[Updated_On])
     VALUES
           (5
           ,'Disallow Teachers changing their password'
           ,'false'
           ,GETUTCDATE())
GO


INSERT INTO [dbo].[Application_Settings]
           ([Setting_Id]
           ,[Setting_Name]
           ,[Setting_Value]
           ,[Updated_On])
     VALUES
           (6
           ,'Disallow Teachers changing their Profile information'
           ,'false'
           ,GETUTCDATE())
GO

