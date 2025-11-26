update Application_Settings set setting_value = JSON_MODIFY(setting_value, '$.journeyFeatureConfiguration.isJourneyScoreCardEnabled', CAST(0 as bit)) where setting_Id = 42
GO

DELETE FROM SCORECARD_TEMPLATES
GO

INSERT INTO SCORECARD_TEMPLATES (TEMPLATE_NAME, TEMPLATE_URL_PATH) 
VALUES('Template 1','https://disprzcdn.disprz.com/skilltronassetspublic/appassets/disprzproductassets/ScoreCardTemplates/ScoreCardTemplate_1/ScoreCardTemplate_1.mustache')
GO