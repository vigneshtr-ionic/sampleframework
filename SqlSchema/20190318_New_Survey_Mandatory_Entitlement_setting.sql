update Application_Settings 
set Setting_Value = JSON_MODIFY(Setting_Value,'$."webEntitlements"."isModuleSurveyMandatory"', CAST(0 as BIT))  where Setting_Id =  33
Go