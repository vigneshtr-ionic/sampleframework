
INSERT INTO [dbo].[Application_Settings]
           ([Setting_Id]
           ,[Setting_Name]
           ,[Setting_Value]
           ,[Updated_On])
     VALUES
           (16
           ,'Include zero-participant sessions in Daily Classes Report'
           ,'false'
           ,GETUTCDATE())
GO

INSERT INTO [dbo].[Application_Settings]
           ([Setting_Id]
           ,[Setting_Name]
           ,[Setting_Value]
           ,[Updated_On])
     VALUES
           (17
           ,'Configuration for Live Class reminder emails'
           ,'' -- '[{"reminderDuration": 1}, {"reminderDuration": 0.5}]'
           ,GETUTCDATE())
GO
