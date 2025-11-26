update Application_Settings set Setting_Value = JSON_MODIFY(Setting_Value,'$."webEntitlements"."isAdaptiveVideoEnabled"','true')  where Setting_Id =  33
Go