INSERT INTO [dbo].[Application_Settings]
           ([Setting_Id]
           ,[Setting_Name]
           ,[Setting_Value]
           ,[Updated_On])
     VALUES
           (2
           ,'Learntron v1 Join Session URL'
           ,'https://apac.learntron.net/joinsession.html?'
           ,GETUTCDATE())
GO

INSERT INTO [dbo].[Application_Settings]
           ([Setting_Id]
           ,[Setting_Name]
           ,[Setting_Value]
           ,[Updated_On])
     VALUES
           (3
           ,'Disallow Students changing their password'
           ,'false'
           ,GETUTCDATE())
GO