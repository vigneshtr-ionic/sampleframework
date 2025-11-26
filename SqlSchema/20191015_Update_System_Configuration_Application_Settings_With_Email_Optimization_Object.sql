Update Application_Settings SET Setting_Value = JSON_MODIFY(Setting_Value,'$.emailServiceConfiguration',JSON_QUERY(N'{}')) where Setting_Id = 42
GO

Update Application_Settings SET Setting_Value = JSON_MODIFY(Setting_Value,'$.emailServiceConfiguration.optimizeEmailsForOutlook',CAST(0 AS BIT)) where Setting_Id = 42
GO