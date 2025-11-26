update Application_Settings 
set Setting_Value = JSON_MODIFY(Setting_Value,'$."emailLinksSecured"', CAST(0 as BIT))  where Setting_Id =  41
Go