
INSERT INTO [dbo].[Application_Settings]
           ([Setting_Id]
           ,[Setting_Name]
           ,[Setting_Value]
           ,[Updated_On])
     VALUES
           (13
           ,'Client Timezone'
           ,'India Standard Time'
           ,GETUTCDATE())
GO

INSERT INTO [dbo].[Application_Settings]
           ([Setting_Id]
           ,[Setting_Name]
           ,[Setting_Value]
           ,[Updated_On])
     VALUES
           (14
           ,'Socket Server'
           ,'wss://apirts.learntron.net:443' -- PROD value
           ,GETUTCDATE())
GO

INSERT INTO [dbo].[Application_Settings]
           ([Setting_Id]
           ,[Setting_Name]
           ,[Setting_Value]
           ,[Updated_On])
     VALUES
           (15
           ,'Allow Offline Access'
           ,'true'
           ,GETUTCDATE())
GO

UPDATE Constants_Role_Permissions
SET    User_Role_Permission_Name = 'View Child Analytics'
WHERE  User_Role_Permission_Id = 140
GO
