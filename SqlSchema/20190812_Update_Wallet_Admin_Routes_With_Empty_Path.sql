Update Application_Settings set Setting_Value = JSON_MODIFY(Setting_Value,'$.routeConfig',JSON_QUERY('{"baseUrl":"","budgetUrl":"","pricingUrl":"","analyticsUrl":""}')) where Setting_Id  = 46
GO