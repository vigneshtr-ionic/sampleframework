DECLARE @isThemesAvailable BIT = (
	SELECT
	CASE
		WHEN
			JSON_QUERY(Setting_Value,'$.webEntitlements.selfpacedModuleThemes') is not null
			AND JSON_QUERY(Setting_Value,'$.webEntitlements.selfpacedModuleThemes') !='[]'
		THEN 1
		ELSE 0
	END
	FROM Application_Settings
	WHERE Setting_Id = 33
);

IF @isThemesAvailable = 1 
BEGIN
	DECLARE @settingValueJson NVARCHAR(max) = (
		SELECT setting_value 
		FROM Application_Settings 
		WHERE Setting_Id = 33
	);

	DECLARE @updatedThemes NVARCHAR(max) = (
		SELECT *, 
		(
			CASE
				WHEN themeName = 'Car Theme' THEN 'skillDetailedView.themes.carTheme'
				WHEN themeName = 'Space Theme' THEN 'skillDetailedView.themes.spaceTheme'
				WHEN themeName = 'Jungle Theme' THEN 'skillDetailedView.themes.jungleTheme'
				WHEN themeName = 'Monkey Theme' THEN 'skillDetailedView.themes.monkeyTheme'
			END
		) AS localeKey
		FROM OPENJSON(@settingValueJson, '$.webEntitlements.selfpacedModuleThemes') WITH (
			themeId INT, 
			themeName NVARCHAR(max),
			thumbnail NVARCHAR(max)
		)
		FOR JSON PATH
	);

	UPDATE Application_Settings
    SET Setting_Value = JSON_MODIFY(Setting_Value, '$.webEntitlements.selfpacedModuleThemes', JSON_QUERY(@updatedThemes))
    WHERE Setting_Id = 33;
END

GO