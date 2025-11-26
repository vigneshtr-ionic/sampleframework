
INSERT INTO [dbo].[Application_Settings]
           ([Setting_Id]
           ,[Setting_Name]
           ,[Setting_Value]
           ,[Updated_On])
     VALUES
           (21
           ,'Webhooks Configuration for Application Events'
           ,'' -- '{"activityPublishedForBatchEvent":"https://learntronwebhooks.azurewebsites.net/api/ActivityLaunchedForBatchCallback"}'
           ,GETUTCDATE())
GO
