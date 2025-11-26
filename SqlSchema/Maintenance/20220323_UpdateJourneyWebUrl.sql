Update Application_Settings set Setting_Value = JSON_MODIFY(Setting_Value,'$.journeyFeatureConfiguration.journeySequenceWebUrl ',N'https://standardjourneys-mfe.disprz.com/') where Setting_Id = 42
GO
