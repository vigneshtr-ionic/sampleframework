Update Application_Settings set Setting_Value = JSON_MODIFY(Setting_Value,'$.peopleEvaluationConfiguration.evaluationsApiUrl','https://disprzevaluations.azurewebsites.net/') where Setting_Id = 42
GO