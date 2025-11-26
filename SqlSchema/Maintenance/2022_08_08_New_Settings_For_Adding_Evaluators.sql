UPDATE Application_Settings
SET Setting_Value = JSON_MODIFY(Setting_Value,'$.clientDefaults.isAdditionalEvaluatorsAllowedOnAssignment', CAST(0 AS BIT)) 
WHERE Setting_Id = 42
GO