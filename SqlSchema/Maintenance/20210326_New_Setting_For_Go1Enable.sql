-- Add new setting to enable/disable Go1
declare @isGo1Available bit = iif(exists (select top 1 1 from MOOC_Partners where ISJSON(Meta_Data) = 1 and JSON_VALUE(Meta_Data, '$.isGoOneModule') = 'true'), 1, 0);
Update Application_Settings set Setting_Value = JSON_MODIFY(Setting_Value,'$.webEntitlements.isGo1Enabled ',@isGO1Available) where Setting_Id = 33
GO