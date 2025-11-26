IF EXISTS (SELECT 1 FROM Application_Settings WHERE Setting_Id = 47 AND JSON_VALUE(Setting_Value, '$.personalisedJourneyMinimumLearningHours') IS NULL)
BEGIN 
    UPDATE Application_Settings
    SET Setting_Value = JSON_MODIFY(Setting_Value, '$.personalisedJourneyMinimumLearningHours', 0.00)
    WHERE Setting_Id = 47
END
GO
