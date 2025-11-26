update Application_Settings set setting_value = JSON_MODIFY(setting_value,'$."webEntitlements"."isBuzzEnabled"',Cast(1 as bit)) where Setting_Id = 33
GO
