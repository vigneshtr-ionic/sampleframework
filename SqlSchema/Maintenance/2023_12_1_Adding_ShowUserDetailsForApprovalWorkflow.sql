UPDATE Application_Settings
SET Setting_Value = JSON_MODIFY(Setting_Value,'$.webEntitlements.toShowUserDetailsForApprovalWorkflow', CAST(0 AS BIT)) 
WHERE Setting_Id = 33
GO
