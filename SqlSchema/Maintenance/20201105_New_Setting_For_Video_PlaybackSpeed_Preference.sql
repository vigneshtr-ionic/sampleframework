Update Application_Settings set Setting_Value = JSON_MODIFY(Setting_Value,'$.clientDefaults.allowFasterVideoPlaybackSpeedsAfterCompletion',CAST(1 AS BIT)) Where Setting_Id = 42
GO


