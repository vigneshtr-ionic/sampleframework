IF (
    SELECT ISJSON(JSON_QUERY(Setting_Value, '$.lxpOnboardingConfiguration'))
    FROM Application_settings
    WHERE Setting_Id = 42
) = 1
BEGIN    
	UPDATE Application_settings
	SET Setting_Value = JSON_MODIFY(
		JSON_MODIFY(
			Setting_Value,
			'$.lxpOnboardingConfiguration.canPickInterestSkills',
			CAST(0 AS BIT)
		),
		'$.lxpOnboardingConfiguration.hidePrioritizationStep',
		CAST(0 AS BIT)
	)
WHERE Setting_Id = 42;
END
GO
