

/****** Object:  StoredProcedure [dbo].[UTIL_SetWidgetTextForLanguage]    Script Date: 26/02/21 6:48:14 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

-- Utility PROCEDURE to set a widget's title / description against a language
CREATE OR ALTER PROCEDURE [dbo].[UTIL_SetWidgetTextForLanguage]
	@languageIdentifier AS NVARCHAR(20),
	@widgetIdentifier AS NVARCHAR(200),
	@widgetText AS NVARCHAR(4000),
	@widgetAttribute AS NVARCHAR(100) = 'title'
AS
BEGIN

	PRINT CONCAT('Setting ', @widgetAttribute, ' = "', @widgetText, '" for "', @widgetIdentifier , '" widget and "', @languageIdentifier, '" language...');
	DECLARE @WidgetsConfig NVARCHAR(MAX) = (
		SELECT JSON_Query(Setting_Value, '$.learnerLandingPage.default.widgets') 
		FROM Application_Settings where Setting_Id = 34
	);

	DROP TABLE IF EXISTS #WidgetsById

	SELECT componentId, componentConfig 
	INTO #WidgetsById
	FROM OPENJSON(@WidgetsConfig, '$') 
	WITH (
		componentId NVARCHAR(100),
		componentConfig NVARCHAR(MAX) N'$' AS JSON
    );


	DECLARE @widgetConfigForComponent NVARCHAR(MAX) = '';
	SELECT @widgetConfigForComponent = componentConfig FROM #WidgetsById
	WHERE componentId = @widgetIdentifier;
	IF JSON_QUERY(@widgetConfigForComponent, '$.localeSettings') IS NULL OR
		JSON_QUERY(@widgetConfigForComponent, '$.localeSettings') = ''
	BEGIN
		SET @widgetConfigForComponent = 
			JSON_MODIFY(@widgetConfigForComponent, '$.localeSettings', JSON_QUERY('{}'));
	END
	DECLARE @jsonObjPath NVARCHAR(1000) = CONCAT('$.localeSettings."', @widgetAttribute, '"');
	IF JSON_QUERY(@widgetConfigForComponent, @jsonObjPath) IS NULL OR
		JSON_QUERY(@widgetConfigForComponent, @jsonObjPath) = ''
	BEGIN
		SET @widgetConfigForComponent = 
			JSON_MODIFY(@widgetConfigForComponent, @jsonObjPath, JSON_QUERY('{}'));
	END
	DECLARE @jsonPath NVARCHAR(1000) = CONCAT('$.localeSettings."', @widgetAttribute, '"."', @languageIdentifier, '"');
	SET @widgetConfigForComponent = 
		JSON_MODIFY(@widgetConfigForComponent, @jsonPath, @widgetText);

	UPDATE #WidgetsById 
	SET componentConfig = @widgetConfigForComponent
	WHERE componentId = @widgetIdentifier;

	SET @WidgetsConfig = '';
	SELECT @WidgetsConfig = @WidgetsConfig + CONCAT(componentConfig, ',') 
	FROM #WidgetsById;

	SET @WidgetsConfig = '[' + SUBSTRING(@WidgetsConfig, 0, LEN(@WidgetsConfig)) + ']';

	UPDATE Application_Settings 
	SET Setting_Value = JSON_MODIFY(Setting_Value, '$.learnerLandingPage.default.widgets', JSON_QUERY(@WidgetsConfig))
	WHERE Setting_Id = 34;

	PRINT CONCAT('COMPLETED --- Setting ', @widgetAttribute, ' = ', @widgetText, ' for "', @widgetIdentifier , '" widget and "', @languageIdentifier, '" language');

END

GO
