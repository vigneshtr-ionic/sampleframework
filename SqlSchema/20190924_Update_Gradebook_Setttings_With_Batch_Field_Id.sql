Update Application_Settings set Setting_Value = JSON_Modify(Setting_Value,'$.fieldIdForBatch',0) where Setting_Id = 28 AND
Setting_Value != ''
GO