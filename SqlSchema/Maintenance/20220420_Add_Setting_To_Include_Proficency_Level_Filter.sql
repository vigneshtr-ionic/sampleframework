IF (SELECT CAST(JSON_QUERY(Setting_Value, '$.webEntitlements.nlpFilterConfig') AS NVARCHAR(MAX))
FROM Application_settings
WHERE Setting_Id = 33) IS NULL
BEGIN
    PRINT 'Adding new setting for nlp Filter Config under Setting_Id = 33';
    UPDATE Application_settings
    SET Setting_Value = JSON_MODIFY(Setting_Value, '$.webEntitlements.nlpFilterConfig', 
        JSON_QUERY(N'{"proficiencyLevelFilter": {"showForTrainer": false, "showForLearner": false, "showForJourney": false}}')
    )
    WHERE Setting_Id = 33;
END
ELSE 
    PRINT 'Setting for nlp Filter Config already present under Setting_Id = 33';
GO

/*

Enable proficienceyLevelFilter for Trainer

UPDATE Application_Settings
SET Setting_Value = JSON_MODIFY(Setting_Value,'$.webEntitlements.nlpFilterConfig.proficiencyLevelFilter.showForTrainer', CAST(1 AS BIT)) 
WHERE Setting_Id = 33
GO

Enable proficienceyLevelFilter for Learner

UPDATE Application_Settings
SET Setting_Value = JSON_MODIFY(Setting_Value,'$.webEntitlements.nlpFilterConfig.proficiencyLevelFilter.showForLearner', CAST(1 AS BIT)) 
WHERE Setting_Id = 33
GO

Enable proficienceyLevelFilter for Journey

UPDATE Application_Settings
SET Setting_Value = JSON_MODIFY(Setting_Value,'$.webEntitlements.nlpFilterConfig.proficiencyLevelFilter.showForJourney', CAST(1 AS BIT)) 
WHERE Setting_Id = 33
GO

*/
