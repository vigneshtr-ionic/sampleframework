IF (SELECT JSON_VALUE(Setting_Value, '$.peopleEvaluationConfiguration.isFrontlineUsecase') FROM Application_settings WHERE Setting_Id = 42) IS NULL
BEGIN
    PRINT 'Adding isFrontlineUsecase property in peopleEvaluationConfiguration under Setting_Id = 42';
    UPDATE Application_Settings 
	SET Setting_Value = JSON_MODIFY(Setting_Value, '$.peopleEvaluationConfiguration.isFrontlineUsecase', CAST(0 AS BIT))
	where Setting_Id = 42
END
ELSE
    PRINT 'isFrontlineUsecase property is already exists in peopleEvaluationConfiguration under Setting_Id = 42';
GO